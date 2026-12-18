import json
import math
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from config import find_caption_font, find_ffmpeg

OUT_W, OUT_H = 1080, 1920


def crop_scale_9_16(im: Image.Image) -> Image.Image:
    w, h = im.size
    target_w = int(round(h * 9 / 16))
    if target_w <= w:
        x0 = (w - target_w) // 2
        cropped = im.crop((x0, 0, x0 + target_w, h))
    else:
        target_h = int(round(w * 16 / 9))
        y0 = (h - target_h) // 2
        cropped = im.crop((0, y0, w, y0 + target_h))
    return cropped.resize((OUT_W, OUT_H), Image.Resampling.LANCZOS)


def chunk_captions(words: list[dict], max_words: int = 3) -> list[list[dict]]:
    chunks = []
    cur = []
    for w in words:
        cur.append(w)
        ends_punct = w["w"][-1] in ".,!?;:…"
        if len(cur) >= max_words or ends_punct:
            chunks.append(cur)
            cur = []
    if cur:
        chunks.append(cur)
    # Assert every spoken word appears exactly once
    flat = [x["w"] for ch in chunks for x in ch]
    orig = [x["w"] for x in words]
    assert flat == orig, "Caption chunks do not match words.json 1:1!"
    return chunks


def draw_captions(im: Image.Image, t: float, chunks: list[list[dict]], font_path: str, base_size: int = 72) -> None:
    active_chunk = None
    for ch in chunks:
        if ch[0]["s"] - 0.03 <= t <= ch[-1]["e"] + 0.10:
            active_chunk = ch
            break
    if not active_chunk:
        return

    # Subtle TeamDeam-style pop-in scale on chunk onset
    age = max(0.0, t - active_chunk[0]["s"])
    pop = 1.0 + 0.10 * max(0.0, 1.0 - age / 0.12)
    font = ImageFont.truetype(font_path, int(round(base_size * pop)))

    draw = ImageDraw.Draw(im)
    tokens = [w["w"] for w in active_chunk]
    widths = [draw.textbbox((0, 0), tok + " ", font=font)[2] for tok in tokens]
    total_w = sum(widths) - draw.textbbox((0, 0), " ", font=font)[2]
    x = (OUT_W - total_w) / 2.0
    y = int(OUT_H * 0.69)

    for tok, w_item, tw in zip(tokens, active_chunk, widths):
        is_active = w_item["s"] - 0.02 <= t <= w_item["e"] + 0.05
        fill = (255, 232, 48) if is_active else (255, 255, 255)
        draw.text(
            (x, y),
            tok,
            font=font,
            fill=fill,
            stroke_width=10,
            stroke_fill=(10, 10, 14),
        )
        x += tw


def apply_post(im: Image.Image, t: float, post_events: list[dict]) -> Image.Image:
    for ev in post_events:
        if ev.get("from", 0) <= t <= ev.get("to", -1):
            kind = ev.get("kind", "")
            if kind == "black":
                return Image.new("RGB", (OUT_W, OUT_H), (0, 0, 0))
            if kind == "flash":
                alpha = max(0.0, 1.0 - (t - ev["from"]) / max(0.05, ev["to"] - ev["from"]))
                white = Image.new("RGB", (OUT_W, OUT_H), (255, 255, 255))
                return Image.blend(im, white, alpha * 0.85)
            if kind == "red_tint":
                red = Image.new("RGB", (OUT_W, OUT_H), (200, 20, 20))
                return Image.blend(im, red, float(ev.get("strength", 0.25)))
            if kind == "shake":
                amp = float(ev.get("amp", 14))
                dx = int(round(math.sin(t * 95.0) * amp))
                dy = int(round(math.cos(t * 113.0) * amp))
                out = Image.new("RGB", (OUT_W, OUT_H), (0, 0, 0))
                out.paste(im, (dx, dy))
                return out
    return im


def assemble_video(story_dir: Path, fps: int = 30, out_name: str = "final.mp4") -> Path:
    ff = find_ffmpeg()
    frames_dir = story_dir / "frames"
    frame_files = sorted(frames_dir.glob("frame_*.png"))
    if not frame_files:
        raise FileNotFoundError(f"No frames in {frames_dir}")

    words = json.loads((story_dir / "words.json").read_text(encoding="utf-8"))
    plan = json.loads((story_dir / "plan_resolved.json").read_text(encoding="utf-8"))
    max_words = int(plan.get("caption_max_words", 2))
    chunks = chunk_captions(words, max_words=max_words)
    post_events = plan.get("post", [])
    font_path = find_caption_font()

    raw_mp4 = story_dir / "_raw_video.mp4"
    voice_wav = story_dir / "voice.wav"
    final_mp4 = story_dir / out_name
    phone_mp4 = story_dir / out_name.replace(".mp4", "_phone.mp4")

    cmd = [
        ff,
        "-y",
        "-f",
        "rawvideo",
        "-vcodec",
        "rawvideo",
        "-s",
        f"{OUT_W}x{OUT_H}",
        "-pix_fmt",
        "rgb24",
        "-r",
        str(fps),
        "-i",
        "-",
        "-i",
        str(voice_wav),
        "-c:v",
        "libx264",
        "-crf",
        "16",
        "-pix_fmt",
        "yuv420p",
        "-c:a",
        "aac",
        "-b:a",
        "192k",
        "-shortest",
        str(raw_mp4),
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    assert proc.stdin is not None

    for idx, fpath in enumerate(frame_files):
        t = idx / fps
        im = crop_scale_9_16(Image.open(fpath).convert("RGB"))
        im = apply_post(im, t, post_events)
        draw_captions(im, t, chunks, font_path)
        proc.stdin.write(im.tobytes())

    proc.stdin.close()
    ret = proc.wait()
    if ret != 0:
        raise RuntimeError(f"ffmpeg encode failed with code {ret}")

    # Loudness normalization (-15 LUFS)
    subprocess.run(
        [
            ff,
            "-y",
            "-i",
            str(raw_mp4),
            "-c:v",
            "copy",
            "-af",
            "loudnorm=I=-15:TP=-1.5:LRA=11",
            "-ar",
            "48000",
            "-c:a",
            "aac",
            "-b:a",
            "192k",
            str(final_mp4),
        ],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    raw_mp4.unlink(missing_ok=True)

    # Compact phone copy (crf 24)
    subprocess.run(
        [
            ff,
            "-y",
            "-i",
            str(final_mp4),
            "-c:v",
            "libx264",
            "-crf",
            "24",
            "-pix_fmt",
            "yuv420p",
            "-c:a",
            "copy",
            str(phone_mp4),
        ],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    print(f"Assembled: {final_mp4} ({final_mp4.stat().st_size / 1e6:.2f} MB)")
    print(f"Phone copy: {phone_mp4} ({phone_mp4.stat().st_size / 1e6:.2f} MB)")
    return final_mp4


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python tools/assemble.py <story_dir> [fps=30] [out_name=final.mp4]")
        sys.exit(1)
    assemble_video(
        Path(sys.argv[1]),
        fps=int(sys.argv[2]) if len(sys.argv) > 2 else 30,
        out_name=sys.argv[3] if len(sys.argv) > 3 else "final.mp4",
    )
