import asyncio
import difflib
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np
from faster_whisper import WhisperModel

from config import find_ffmpeg


def normalize_word(w: str) -> str:
    return re.sub(r"[^\w\u00C0-\u1EF9]+", "", w.lower())


def tokenize_script(script_text: str) -> list[str]:
    tokens = []
    for line in script_text.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        for tok in line.split():
            if normalize_word(tok):
                tokens.append(tok)
    return tokens


def synth_tts_vi(text: str, out_raw: Path, engine: str = "auto", voice: str = "vi-VN-NamMinhNeural", speed: float = 1.22) -> str:
    """Synthesize Vietnamese narration. Tries edge-tts first (when auto), falls back to gTTS + lively speed."""
    used = None
    if engine in ("auto", "edge"):
        try:
            import edge_tts

            rate_pct = int(round((speed - 1.0) * 100))
            rate_str = f"{rate_pct:+d}%"

            async def _run():
                comm = edge_tts.Communicate(text, voice, rate=rate_str)
                await comm.save(str(out_raw))

            asyncio.run(_run())
            if out_raw.exists() and out_raw.stat().st_size > 1000:
                used = f"edge-tts ({voice}, {rate_str})"
        except Exception as e:
            if engine == "edge":
                raise
            print(f"[voice] edge-tts unavailable ({type(e).__name__}), falling back to gTTS...", file=sys.stderr)

    if used is None:
        from gtts import gTTS

        tmp_mp3 = out_raw.with_suffix(".gtts.mp3")
        gTTS(text=text, lang="vi", slow=False).save(str(tmp_mp3))
        ff = find_ffmpeg()
        # Speed up slightly for lively Shorts pacing (3.5-4.7 words/s) and trim trailing silence
        subprocess.run(
            [
                ff,
                "-y",
                "-i",
                str(tmp_mp3),
                "-af",
                f"atempo={speed:.2f},silenceremove=start_periods=1:start_silence=0.05:start_threshold=-45dB",
                "-ar",
                "48000",
                "-ac",
                "1",
                str(out_raw),
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        tmp_mp3.unlink(missing_ok=True)
        used = f"gTTS (vi, atempo={speed:.2f})"
    else:
        # Convert edge-tts mp3 -> clean 48kHz mono wav
        tmp_src = out_raw.with_suffix(".edge.mp3")
        out_raw.replace(tmp_src)
        ff = find_ffmpeg()
        subprocess.run(
            [ff, "-y", "-i", str(tmp_src), "-ar", "48000", "-ac", "1", str(out_raw)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        tmp_src.unlink(missing_ok=True)

    return used


def decode_16k_float32(audio_path: Path) -> np.ndarray:
    ff = find_ffmpeg()
    proc = subprocess.run(
        [ff, "-i", str(audio_path), "-f", "f32le", "-acodec", "pcm_f32le", "-ac", "1", "-ar", "16000", "-"],
        check=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    )
    return np.frombuffer(proc.stdout, dtype=np.float32)


def align_words(script_tokens: list[str], rec_words: list[dict], total_dur: float) -> list[dict]:
    if not script_tokens:
        return []
    if not rec_words:
        step = total_dur / len(script_tokens)
        return [{"w": w, "s": round(i * step, 3), "e": round((i + 1) * step, 3)} for i, w in enumerate(script_tokens)]

    s_norm = [normalize_word(w) for w in script_tokens]
    r_norm = [normalize_word(w["w"]) for w in rec_words]
    sm = difflib.SequenceMatcher(None, s_norm, r_norm)

    aligned: list[dict | None] = [None] * len(script_tokens)
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == "equal":
            for k in range(i2 - i1):
                rw = rec_words[j1 + k]
                aligned[i1 + k] = {"w": script_tokens[i1 + k], "s": rw["s"], "e": rw["e"]}
        elif tag == "replace":
            t0 = rec_words[j1]["s"]
            t1 = rec_words[j2 - 1]["e"]
            n = i2 - i1
            step = max(0.05, (t1 - t0) / n)
            for k in range(n):
                aligned[i1 + k] = {
                    "w": script_tokens[i1 + k],
                    "s": round(t0 + k * step, 3),
                    "e": round(t0 + (k + 1) * step, 3),
                }

    # Fill any deleted/unmatched script tokens by interpolating between neighbors
    i = 0
    while i < len(aligned):
        if aligned[i] is not None:
            i += 1
            continue
        j = i
        while j < len(aligned) and aligned[j] is None:
            j += 1
        t0 = aligned[i - 1]["e"] if i > 0 and aligned[i - 1] else 0.0
        t1 = aligned[j]["s"] if j < len(aligned) and aligned[j] else total_dur
        if t1 <= t0:
            t1 = t0 + 0.15 * (j - i)
        step = (t1 - t0) / (j - i)
        for k in range(j - i):
            aligned[i + k] = {
                "w": script_tokens[i + k],
                "s": round(t0 + k * step, 3),
                "e": round(t0 + (k + 1) * step, 3),
            }
        i = j

    # Ensure strictly non-decreasing timestamps
    out = []
    prev_s = 0.0
    for item in aligned:
        assert item is not None
        s = max(prev_s, round(float(item["s"]), 3))
        e = max(s + 0.04, round(float(item["e"]), 3))
        out.append({"w": item["w"], "s": s, "e": e})
        prev_s = s
    return out


def generate_voice(story_dir: Path, engine: str = "auto", speed: float = 1.22, whisper_size: str = "base") -> dict:
    script_path = story_dir / "script.txt"
    if not script_path.exists():
        raise FileNotFoundError(f"Missing {script_path}")
    script_text = script_path.read_text(encoding="utf-8")
    lines = [l.strip() for l in script_text.splitlines() if l.strip() and not l.strip().startswith("#")]
    clean_text = " ".join(lines)
    script_tokens = tokenize_script(script_text)

    wav_path = story_dir / "voice.wav"
    used_engine = synth_tts_vi(clean_text, wav_path, engine=engine, speed=speed)

    samples = decode_16k_float32(wav_path)
    total_dur = len(samples) / 16000.0

    model = WhisperModel(whisper_size, device="cpu", compute_type="int8")
    segments, _ = model.transcribe(samples, language="vi", word_timestamps=True)
    rec_words = []
    for seg in segments:
        if seg.words:
            for w in seg.words:
                rec_words.append({"w": w.word.strip(), "s": round(w.start, 3), "e": round(w.end, 3)})

    aligned = align_words(script_tokens, rec_words, total_dur)
    words_path = story_dir / "words.json"
    words_path.write_text(json.dumps(aligned, ensure_ascii=False, indent=2), encoding="utf-8")

    # Stats
    wps = len(aligned) / max(total_dur, 0.1)
    pauses = [aligned[i]["s"] - aligned[i - 1]["e"] for i in range(1, len(aligned))]
    max_pause = max(pauses) if pauses else 0.0

    # Match ratio
    sm = difflib.SequenceMatcher(None, [normalize_word(x) for x in script_tokens], [normalize_word(x["w"]) for x in rec_words])
    report = {
        "engine": used_engine,
        "duration_s": round(total_dur, 2),
        "word_count": len(aligned),
        "words_per_sec": round(wps, 2),
        "max_pause_s": round(max_pause, 2),
        "whisper_match_ratio": round(sm.ratio(), 3),
    }
    print(json.dumps(report, ensure_ascii=False, indent=2))
    return report


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python tools/voice.py <story_dir> [auto|edge|gtts] [speed=1.22]")
        sys.exit(1)
    sdir = Path(sys.argv[1])
    eng = sys.argv[2] if len(sys.argv) > 2 else "auto"
    spd = float(sys.argv[3]) if len(sys.argv) > 3 else 1.22
    generate_voice(sdir, engine=eng, speed=spd)
