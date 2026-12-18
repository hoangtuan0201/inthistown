import json
import os
import shutil
import sys
import time
from pathlib import Path

from studio_client import StudioClient


def clean_roblox_capture_cache():
    cache_dir = Path(os.environ.get("LOCALAPPDATA", "")) / "Roblox" / "tmp-capture-storage"
    if cache_dir.exists():
        for item in cache_dir.iterdir():
            try:
                if item.is_dir():
                    shutil.rmtree(item, ignore_errors=True)
                else:
                    item.unlink(missing_ok=True)
            except Exception:
                pass


def parse_cam(cam_str: str):
    vals = [float(x) for x in cam_str.strip().split(",")]
    return vals[:3], vals[3:6]


def render_frames(story_dir: Path, fps: int = 30, start_s: float = 0.0, end_s: float | None = None, force: bool = False):
    resolved_path = story_dir / "plan_resolved.json"
    plan = json.loads(resolved_path.read_text(encoding="utf-8"))
    duration = float(plan.get("duration", 5.0))
    if end_s is None or end_s > duration:
        end_s = duration

    frames_dir = story_dir / "frames"
    frames_dir.mkdir(parents=True, exist_ok=True)

    i0 = int(round(start_s * fps))
    i1 = int(round(end_s * fps))
    total = max(0, i1 - i0)
    print(f"Rendering frames {i0}..{i1 - 1} ({total} frames @ {fps} fps, {start_s:.2f}s-{end_s:.2f}s)")

    t_start = time.time()
    rendered = 0
    with StudioClient() as studio:
        studio.load_all_modules()
        studio.luau(f"_G.ITT.Scene.loadPlan([===[{resolved_path.read_text(encoding='utf-8')}]===])")
        try:
            studio.luau("settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level21")
            # Warm-up capture so textures and lighting settle
            cam0 = parse_cam(studio.luau(f"return _G.ITT.Scene.frame({i0 / fps:.4f})"))
            studio.capture(cam0[0], cam0[1])

            for idx in range(i0, i1):
                out_file = frames_dir / f"frame_{idx:05d}.png"
                if out_file.exists() and not force:
                    continue
                t = idx / fps
                cam_str = studio.luau(f"return _G.ITT.Scene.frame({t:.4f})")
                pos, look = parse_cam(cam_str)
                img = studio.capture(pos, look, retries=5)
                img.save(out_file)
                rendered += 1
                if rendered % 15 == 0 or idx == i1 - 1:
                    elapsed = time.time() - t_start
                    spf = elapsed / max(1, rendered)
                    print(f"  [{idx + 1}/{i1}] rendered {rendered} frames ({spf:.2f} s/frame)", flush=True)
        finally:
            studio.luau(
                "workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed; "
                "settings().Rendering.EditQualityLevel = Enum.QualityLevel.Automatic"
            )
            clean_roblox_capture_cache()

    elapsed = time.time() - t_start
    print(f"Done: {rendered} new frames in {elapsed:.1f}s ({elapsed / max(1, rendered):.2f} s/frame)")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python tools/render.py <story_dir> [start_s] [end_s] [fps=30]")
        sys.exit(1)
    sdir = Path(sys.argv[1])
    s0 = float(sys.argv[2]) if len(sys.argv) > 2 else 0.0
    s1 = float(sys.argv[3]) if len(sys.argv) > 3 else None
    fps_arg = int(sys.argv[4]) if len(sys.argv) > 4 else 30
    render_frames(sdir, fps=fps_arg, start_s=s0, end_s=s1)
