import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from config import find_caption_font, find_ffmpeg, find_ffprobe


def measure_video(story_dir: Path, video_name: str = "final.mp4") -> dict:
    vpath = story_dir / video_name
    ff = find_ffmpeg()
    fp = find_ffprobe()

    # Probe resolution & fps
    probe = subprocess.run(
        [fp, "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height,r_frame_rate,duration", "-of", "json", str(vpath)],
        capture_output=True,
        text=True,
        check=True,
    )
    sinfo = json.loads(probe.stdout)["streams"][0]

    # Measure loudness via ebur128
    loud = subprocess.run(
        [ff, "-i", str(vpath), "-af", "ebur128=peak=true", "-f", "null", "-"],
        capture_output=True,
        text=True,
    )
    summary = loud.stderr[loud.stderr.rfind("Summary:"):] if "Summary:" in loud.stderr else loud.stderr
    lufs_m = re.search(r"I:\s+(-?\d+\.\d+)\s+LUFS", summary)
    peak_m = re.search(r"Peak:\s+(-?\d+\.\d+)\s+dBFS", summary)

    # Sample frames at 4 fps (0.25s) to measure brightness, saturation, black frames, and build first-3s strip
    tmp_dir = story_dir / "_qa_frames"
    tmp_dir.mkdir(exist_ok=True)
    for old in tmp_dir.glob("*.png"):
        old.unlink()
    subprocess.run(
        [ff, "-y", "-i", str(vpath), "-vf", "fps=4", str(tmp_dir / "q_%04d.png")],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    qfiles = sorted(tmp_dir.glob("q_*.png"))
    sats, bris, blacks = [], [], 0
    for qf in qfiles:
        im = Image.open(qf).convert("RGB").resize((108, 192))
        arr = np.asarray(im, dtype=np.float32) / 255.0
        mx = arr.max(axis=2)
        mn = arr.min(axis=2)
        sat = np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-4), 0.0)
        sats.append(float(sat.mean()))
        b = float(arr.mean())
        bris.append(b)
        if b < 0.03:
            blacks += 1

    # First 3 seconds strip (12 frames at 0.25s)
    strip_frames = qfiles[:12]
    if strip_frames:
        tw, th = 220, int(round(220 * 16 / 9))
        cols = 6
        rows = (len(strip_frames) + cols - 1) // cols
        strip = Image.new("RGB", (cols * tw, rows * (th + 26)), (20, 20, 24))
        draw = ImageDraw.Draw(strip)
        font = ImageFont.truetype(find_caption_font(), 18)
        for idx, qf in enumerate(strip_frames):
            r, c = divmod(idx, cols)
            im = Image.open(qf).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
            strip.paste(im, (c * tw, r * (th + 26)))
            draw.text((c * tw + 8, r * (th + 26) + th + 3), f"{idx * 0.25:.2f}s", fill=(240, 240, 245), font=font)
        strip.save(story_dir / "qa_first3s_strip.png")

    report = {
        "video": str(vpath),
        "width": sinfo.get("width"),
        "height": sinfo.get("height"),
        "fps": sinfo.get("r_frame_rate"),
        "duration_s": round(float(sinfo.get("duration", 0)), 2),
        "median_saturation": round(float(np.median(sats)) if sats else 0.0, 3),
        "mean_brightness": round(float(np.mean(bris)) if bris else 0.0, 3),
        "black_samples": blacks,
        "loudness_lufs": float(lufs_m.group(1)) if lufs_m else None,
        "true_peak_dbfs": float(peak_m.group(1)) if peak_m else None,
        "first3s_strip": str(story_dir / "qa_first3s_strip.png"),
    }
    (story_dir / "qa_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))
    return report


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python tools/qa_report.py <story_dir> [video_name]")
        sys.exit(1)
    measure_video(Path(sys.argv[1]), sys.argv[2] if len(sys.argv) > 2 else "final.mp4")
