import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from config import ASSETS_DIR, find_caption_font
from stills import crop_9_16, parse_cam
from studio_client import StudioClient

LOOKS = [
    ("bright_game", "1. Sáng kiểu Game (Bright Game)"),
    ("natural", "2. Tự nhiên (Natural)"),
    ("film_mood", "3. Điện ảnh (Film Mood)"),
]


def render_colour_looks(out_path: Path) -> Path:
    sample_plan = {
        "places": [{"kind": "sample_corner", "mood": "natural"}],
        "cast": [
            {
                "id": "hero",
                "skin": [244, 204, 166],
                "shirtColor": [224, 58, 52],
                "pantsColor": [42, 54, 78],
                "sleeves": True,
                "capColor": [224, 58, 52],
                "defaultFace": "smile",
            },
            {
                "id": "local1",
                "skin": [230, 184, 145],
                "shirtColor": [74, 128, 102],
                "pantsColor": [55, 58, 66],
                "sleeves": True,
                "hairColor": [46, 34, 26],
                "hairStyle": "long",
                "female": True,
                "defaultFace": "neutral",
            },
            {
                "id": "local2",
                "skin": [210, 162, 124],
                "shirtColor": [82, 108, 146],
                "pantsColor": [48, 50, 56],
                "sleeves": True,
                "hairColor": [35, 32, 30],
                "defaultFace": "smug",
            },
        ],
        "beats": {
            "hero": [{"t": 0.0, "anchor": "cafe_front", "face": "smile"}],
            "local1": [{"t": 0.0, "anchor": "cafe_left", "face": "neutral"}],
            "local2": [{"t": 0.0, "anchor": "cafe_right", "face": "smug"}],
        },
        "shots": [
            {
                "from": 0.0,
                "to": 5.0,
                "why": "Colour look comparison",
                "stations": [
                    {"t": 0.0, "subject": "hero", "size": "player", "angleDeg": 16, "height": 7.2, "dist": 14.5, "fov": 58}
                ],
            }
        ],
    }

    tiles = []
    with StudioClient() as studio:
        studio.load_all_modules()
        studio.luau(f"_G.ITT.Scene.loadPlan([===[{json.dumps(sample_plan)}]===])")
        try:
            studio.luau("settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level21")
            for preset, label in LOOKS:
                studio.luau(f"_G.ITT.Light.apply('{preset}')")
                cam = parse_cam(studio.luau("return _G.ITT.Scene.frame(0.5)"))
                # Warm-up capture then real capture
                studio.capture(cam[0], cam[1])
                im = crop_9_16(studio.capture(cam[0], cam[1]))
                tiles.append((label, im))
        finally:
            studio.luau(
                "workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed; "
                "settings().Rendering.EditQualityLevel = Enum.QualityLevel.Automatic"
            )

    tw = 420
    th = int(round(tw * 16 / 9))
    lh = 48
    sheet = Image.new("RGB", (tw * len(tiles), th + lh), (22, 22, 26))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(find_caption_font(), 24)
    for idx, (label, im) in enumerate(tiles):
        x0 = idx * tw
        sheet.paste(im.resize((tw, th), Image.Resampling.LANCZOS), (x0, 0))
        draw.text((x0 + 14, th + 10), label, fill=(245, 245, 250), font=font)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)
    print(f"Saved colour looks sheet -> {out_path}")
    return out_path


if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ASSETS_DIR / "colour_looks_sheet.png"
    render_colour_looks(out)
