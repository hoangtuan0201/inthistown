import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from config import find_caption_font
from studio_client import StudioClient


def crop_9_16(im: Image.Image) -> Image.Image:
    w, h = im.size
    target_w = int(round(h * 9 / 16))
    if target_w > w:
        target_h = int(round(w * 16 / 9))
        y0 = (h - target_h) // 2
        return im.crop((0, y0, w, y0 + target_h))
    x0 = (w - target_w) // 2
    return im.crop((x0, 0, x0 + target_w, h))


def parse_cam(cam_str: str):
    vals = [float(x) for x in cam_str.strip().split(",")]
    return vals[:3], vals[3:6]


def capture_stills(story_dir: Path, times: list[float], out_path: Path, cols: int = 4, load_plan: bool = True) -> Path:
    resolved_path = story_dir / "plan_resolved.json"
    with StudioClient() as studio:
        studio.load_all_modules()
        if load_plan and resolved_path.exists():
            plan_json = resolved_path.read_text(encoding="utf-8")
            studio.luau(f"_G.ITT.Scene.loadPlan([===[{plan_json}]===])")
        try:
            studio.luau("settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level21")
            # Warm-up frame so swapped face textures are visible on the first real capture
            cam0 = parse_cam(studio.luau(f"return _G.ITT.Scene.frame({times[0]:.4f})"))
            studio.capture(cam0[0], cam0[1])

            tiles = []
            for t in times:
                cam_str = studio.luau(f"return _G.ITT.Scene.frame({t:.4f})")
                pos, look = parse_cam(cam_str)
                im = crop_9_16(studio.capture(pos, look))
                tiles.append((t, im))
        finally:
            studio.luau(
                "workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed; "
                "settings().Rendering.EditQualityLevel = Enum.QualityLevel.Automatic"
            )

    tile_w = 340
    tile_h = int(round(tile_w * 16 / 9))
    label_h = 34
    cols = min(cols, max(1, len(tiles)))
    rows = math.ceil(len(tiles) / cols)
    sheet = Image.new("RGB", (cols * tile_w, rows * (tile_h + label_h)), (24, 24, 28))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(find_caption_font(), 22)

    for idx, (t, im) in enumerate(tiles):
        r, c = divmod(idx, cols)
        x0, y0 = c * tile_w, r * (tile_h + label_h)
        sheet.paste(im.resize((tile_w, tile_h), Image.Resampling.LANCZOS), (x0, y0))
        draw.text((x0 + 10, y0 + tile_h + 4), f"t = {t:.2f}s", fill=(240, 240, 245), font=font)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)
    print(f"Saved stills sheet ({len(tiles)} frames) -> {out_path}")
    return out_path


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python tools/stills.py <story_dir> [t1,t2,t3...]")
        sys.exit(1)
    sdir = Path(sys.argv[1])
    if len(sys.argv) > 2:
        ts = [float(x) for x in sys.argv[2].split(",")]
    else:
        plan = json.loads((sdir / "plan_resolved.json").read_text(encoding="utf-8"))
        ts = sorted({round(sh["from"] + 0.15, 2) for sh in plan.get("shots", [])})
    capture_stills(sdir, ts, sdir / "stills_sheet.png")
