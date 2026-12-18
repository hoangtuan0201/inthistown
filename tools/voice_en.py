import difflib
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from faster_whisper import WhisperModel
from kokoro_onnx import Kokoro

from config import ASSETS_DIR, find_ffmpeg
from voice import align_words, decode_16k_float32, normalize_word, tokenize_script


def generate_english_voice(
    story_dir: Path,
    voice_name: str = "am_michael",
    speed: float = 1.18,
    whisper_size: str = "base",
) -> dict:
    script_path = story_dir / "script.txt"
    script_text = script_path.read_text(encoding="utf-8")
    lines = [l.strip() for l in script_text.splitlines() if l.strip() and not l.strip().startswith("#")]
    script_tokens = tokenize_script(script_text)

    kokoro_dir = ASSETS_DIR / "kokoro"
    kokoro = Kokoro(str(kokoro_dir / "kokoro-v1.0.onnx"), str(kokoro_dir / "voices-v1.0.bin"))

    # Synthesize line by line with short snappy pauses (0.16s) for viral Shorts pacing
    chunks = []
    sr = 24000
    pause_samples = np.zeros(int(sr * 0.16), dtype=np.float32)
    for line in lines:
        audio, sr = kokoro.create(line, voice=voice_name, speed=speed, lang="en-us")
        # Trim leading/trailing near-silence per line
        nz = np.where(np.abs(audio) > 0.008)[0]
        if len(nz) > 0:
            audio = audio[max(0, nz[0] - 800) : min(len(audio), nz[-1] + 1200)]
        chunks.append(audio.astype(np.float32))
        chunks.append(pause_samples)

    full_audio = np.concatenate(chunks)
    tmp_wav = story_dir / "_kokoro_raw.wav"
    wav_path = story_dir / "voice.wav"
    sf.write(str(tmp_wav), full_audio, sr)

    # Resample cleanly to 48kHz mono WAV
    ff = find_ffmpeg()
    subprocess.run(
        [ff, "-y", "-i", str(tmp_wav), "-ar", "48000", "-ac", "1", str(wav_path)],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    tmp_wav.unlink(missing_ok=True)

    # Align exact word timings via faster-whisper
    samples = decode_16k_float32(wav_path)
    total_dur = len(samples) / 16000.0
    model = WhisperModel(whisper_size, device="cpu", compute_type="int8")
    segments, _ = model.transcribe(samples, language="en", word_timestamps=True)
    rec_words = []
    for seg in segments:
        if seg.words:
            for w in seg.words:
                rec_words.append({"w": w.word.strip(), "s": round(w.start, 3), "e": round(w.end, 3)})

    aligned = align_words(script_tokens, rec_words, total_dur)
    (story_dir / "words.json").write_text(json.dumps(aligned, ensure_ascii=False, indent=2), encoding="utf-8")

    wps = len(aligned) / max(total_dur, 0.1)
    pauses = [aligned[i]["s"] - aligned[i - 1]["e"] for i in range(1, len(aligned))]
    max_pause = max(pauses) if pauses else 0.0
    sm = difflib.SequenceMatcher(None, [normalize_word(x) for x in script_tokens], [normalize_word(x["w"]) for x in rec_words])

    report = {
        "engine": f"kokoro-onnx ({voice_name}, speed={speed})",
        "duration_s": round(total_dur, 2),
        "word_count": len(aligned),
        "words_per_sec": round(wps, 2),
        "max_pause_s": round(max_pause, 2),
        "whisper_match_ratio": round(sm.ratio(), 3),
    }
    print(json.dumps(report, indent=2))

    # Print exact sentence start/end times for planning
    idx = 0
    print("\nSentence timeline:")
    for i, l in enumerate(lines, 1):
        toks = [t for t in l.split() if normalize_word(t)]
        s = aligned[idx]["s"]
        e = aligned[min(len(aligned) - 1, idx + len(toks) - 1)]["e"]
        print(f"  S{i:02d} [{s:6.2f}s - {e:6.2f}s] {l}")
        idx += len(toks)
    return report


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python tools/voice_en.py <story_dir> [voice=am_michael] [speed=1.18]")
        sys.exit(1)
    sdir = Path(sys.argv[1])
    vname = sys.argv[2] if len(sys.argv) > 2 else "am_michael"
    spd = float(sys.argv[3]) if len(sys.argv) > 3 else 1.18
    generate_english_voice(sdir, voice_name=vname, speed=spd)
