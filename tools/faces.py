import math
import shutil
from pathlib import Path

from PIL import Image, ImageDraw

from config import FACES_DIR, find_studio_textures_dir

SIZE = 1024
DARK = (18, 18, 22, 255)
WHITE = (255, 255, 255, 255)
RED = (210, 48, 58, 255)
PINK = (255, 130, 155, 215)
TEAR = (95, 195, 255, 235)
SWEAT = (110, 205, 255, 240)
TONGUE = (225, 85, 105, 255)


def thick_polyline(draw: ImageDraw.ImageDraw, pts: list[tuple[float, float]], width: float, color=DARK):
    """Draw smooth thick strokes using filled quad segments + round caps (no jagged Pillow line corners)."""
    r = width / 2.0
    for x, y in pts:
        draw.ellipse((x - r, y - r, x + r, y + r), fill=color)
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        dx, dy = x2 - x1, y2 - y1
        dist = math.hypot(dx, dy)
        if dist < 1e-4:
            continue
        nx, ny = -dy / dist * r, dx / dist * r
        poly = [(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)]
        draw.polygon(poly, fill=color)


def quad_curve(p0, p1, p2, steps=20):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1 - t
        x = mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0]
        y = mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1]
        pts.append((x, y))
    return pts


def draw_eye(draw, cx, cy, style="dot", side=1, female=False, gaze=(0, 0)):
    gx, gy = gaze
    if style == "dot":
        rx, ry = 42, 54
        draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=DARK)
        draw.ellipse((cx - 14 + gx * 0.2, cy - 26 + gy * 0.2, cx + 10 + gx * 0.2, cy - 2 + gy * 0.2), fill=WHITE)
    elif style == "wide":
        rx, ry = 70, 78
        draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=WHITE, outline=DARK, width=16)
        pr = 20
        draw.ellipse((cx - pr + gx, cy - pr + gy, cx + pr + gx, cy + pr + gy), fill=DARK)
        draw.ellipse((cx - 8 + gx, cy - 12 + gy, cx + 4 + gx, cy + gy), fill=WHITE)
    elif style == "tiny_pupil":
        rx, ry = 76, 86
        draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=WHITE, outline=DARK, width=18)
        pr = 12
        draw.ellipse((cx - pr + gx, cy - pr + gy, cx + pr + gx, cy + pr + gy), fill=DARK)
    elif style == "blink":
        pts = quad_curve((cx - 56, cy + 6), (cx, cy + 28), (cx + 56, cy + 6))
        thick_polyline(draw, pts, 24, DARK)
    elif style == "happy_arc":
        pts = quad_curve((cx - 54, cy + 22), (cx, cy - 42), (cx + 54, cy + 22))
        thick_polyline(draw, pts, 24, DARK)
    elif style == "half_lid":
        rx, ry = 46, 52
        draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=DARK)
        draw.ellipse((cx - 12, cy - 8, cx + 8, cy + 12), fill=WHITE)
        draw.rectangle((cx - 64, cy - 70, cx + 64, cy - 12), fill=(0, 0, 0, 0))
        thick_polyline(draw, [(cx - 58, cy - 12), (cx + 58, cy - 12)], 20, DARK)
    elif style == "side":
        rx, ry = 58, 62
        draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=WHITE, outline=DARK, width=14)
        pr = 26
        draw.ellipse((cx + 16 - pr, cy - pr, cx + 16 + pr, cy + pr), fill=DARK)
        draw.ellipse((cx + 8, cy - 16, cx + 22, cy - 2), fill=WHITE)
    elif style == "x_dead":
        thick_polyline(draw, [(cx - 42, cy - 42), (cx + 42, cy + 42)], 24, DARK)
        thick_polyline(draw, [(cx + 42, cy - 42), (cx - 42, cy + 42)], 24, DARK)
    elif style == "love":
        r = 44
        draw.ellipse((cx - r, cy - r * 0.7, cx, cy + r * 0.3), fill=RED)
        draw.ellipse((cx, cy - r * 0.7, cx + r, cy + r * 0.3), fill=RED)
        draw.polygon([(cx - r + 4, cy), (cx + r - 4, cy), (cx, cy + r * 1.15)], fill=RED)

    if female and style in ("dot", "wide", "half_lid", "side"):
        lx = cx + side * 46
        thick_polyline(draw, [(lx, cy - 26), (lx + side * 26, cy - 46)], 14, DARK)
        thick_polyline(draw, [(lx + side * 6, cy - 6), (lx + side * 30, cy - 18)], 12, DARK)


def draw_brow(draw, cx, cy, style="flat", side=1, female=False):
    w = 18 if female else 26
    y = cy - 92
    if style == "flat":
        thick_polyline(draw, [(cx - 56, y), (cx + 56, y)], w, DARK)
    elif style == "raise":
        pts = quad_curve((cx - 56, y - 6), (cx, y - 42), (cx + 56, y - 6))
        thick_polyline(draw, pts, w, DARK)
    elif style == "angry":
        if side < 0:
            thick_polyline(draw, [(cx - 60, y - 24), (cx + 54, y + 26)], w, DARK)
        else:
            thick_polyline(draw, [(cx - 54, y + 26), (cx + 60, y - 24)], w, DARK)
    elif style == "worried":
        if side < 0:
            thick_polyline(draw, [(cx - 58, y + 20), (cx + 54, y - 24)], w, DARK)
        else:
            thick_polyline(draw, [(cx - 54, y - 24), (cx + 58, y + 20)], w, DARK)
    elif style == "smug":
        if side < 0:
            thick_polyline(draw, [(cx - 56, y + 8), (cx + 54, y - 8)], w, DARK)
        else:
            pts = quad_curve((cx - 54, y - 6), (cx, y - 44), (cx + 56, y - 2))
            thick_polyline(draw, pts, w, DARK)
    elif style == "low":
        thick_polyline(draw, [(cx - 58, y + 28), (cx + 58, y + 28)], w, DARK)


def draw_mouth(draw, cx, cy, style="neutral"):
    if style == "neutral":
        thick_polyline(draw, [(cx - 58, cy), (cx + 58, cy)], 22, DARK)
    elif style == "smile":
        pts = quad_curve((cx - 72, cy - 12), (cx, cy + 54), (cx + 72, cy - 12))
        thick_polyline(draw, pts, 24, DARK)
    elif style == "smug":
        pts = quad_curve((cx - 64, cy + 10), (cx + 12, cy + 36), (cx + 78, cy - 28))
        thick_polyline(draw, pts, 24, DARK)
    elif style == "grin":
        pts = quad_curve((cx - 95, cy - 22), (cx, cy + 95), (cx + 95, cy - 22))
        poly = pts + [(cx - 95, cy - 22)]
        draw.polygon(poly, fill=WHITE)
        thick_polyline(draw, pts + [(cx - 95, cy - 22)], 18, DARK)
    elif style == "laugh":
        draw.chord((cx - 96, cy - 52, cx + 96, cy + 90), 0, 180, fill=DARK)
        draw.chord((cx - 64, cy + 16, cx + 64, cy + 84), 0, 180, fill=TONGUE)
        thick_polyline(draw, [(cx - 96, cy + 18), (cx + 96, cy + 18)], 18, DARK)
    elif style == "talk_a":
        draw.ellipse((cx - 46, cy - 30, cx + 46, cy + 44), fill=DARK)
        draw.ellipse((cx - 26, cy + 10, cx + 26, cy + 38), fill=TONGUE)
    elif style == "talk_b":
        draw.rounded_rectangle((cx - 66, cy - 22, cx + 66, cy + 28), radius=24, fill=DARK)
        draw.rounded_rectangle((cx - 50, cy - 14, cx + 50, cy - 2), radius=6, fill=WHITE)
    elif style == "talk_c":
        draw.ellipse((cx - 28, cy - 24, cx + 28, cy + 32), fill=DARK)
    elif style == "frown":
        pts = quad_curve((cx - 72, cy + 34), (cx, cy - 36), (cx + 72, cy + 34))
        thick_polyline(draw, pts, 24, DARK)
    elif style == "wavy":
        pts = [
            (cx - 72, cy + 6),
            (cx - 36, cy - 16),
            (cx, cy + 14),
            (cx + 36, cy - 16),
            (cx + 72, cy + 6),
        ]
        thick_polyline(draw, pts, 22, DARK)
    elif style == "shock":
        draw.ellipse((cx - 64, cy - 60, cx + 64, cy + 90), fill=DARK)
        draw.ellipse((cx - 42, cy + 26, cx + 42, cy + 78), fill=TONGUE)
    elif style == "grit":
        draw.rounded_rectangle((cx - 84, cy - 32, cx + 84, cy + 38), radius=20, fill=WHITE, outline=DARK, width=16)
        thick_polyline(draw, [(cx - 80, cy + 4), (cx + 80, cy + 4)], 10, DARK)
        for tx in (-42, 0, 42):
            thick_polyline(draw, [(cx + tx, cy - 28), (cx + tx, cy + 34)], 10, DARK)
    elif style == "evil":
        pts = quad_curve((cx - 98, cy - 32), (cx, cy + 92), (cx + 98, cy - 32))
        poly = pts + [(cx - 98, cy - 32)]
        draw.polygon(poly, fill=WHITE)
        thick_polyline(draw, poly, 18, DARK)
        for tx in (-45, 0, 45):
            thick_polyline(draw, [(cx + tx, cy - 24), (cx + tx, cy + 32)], 10, DARK)
    elif style == "small_o":
        draw.ellipse((cx - 26, cy - 26, cx + 26, cy + 26), fill=DARK)


EXPRESSIONS = {
    "neutral": ("dot", "flat", "neutral", []),
    "talk_a": ("dot", "flat", "talk_a", []),
    "talk_b": ("dot", "flat", "talk_b", []),
    "talk_c": ("dot", "flat", "talk_c", []),
    "blink": ("blink", "flat", "neutral", []),
    "smile": ("dot", "raise", "smile", []),
    "grin": ("dot", "raise", "grin", []),
    "laugh": ("happy_arc", "raise", "laugh", []),
    "happy": ("happy_arc", "raise", "smile", ["blush"]),
    "smug": ("half_lid", "smug", "smug", []),
    "side_eye": ("side", "flat", "neutral", []),
    "bored": ("half_lid", "low", "neutral", []),
    "worried": ("dot", "worried", "frown", ["sweat"]),
    "sad": ("dot", "worried", "frown", []),
    "cry": ("wide", "worried", "wavy", ["tears"]),
    "angry": ("dot", "angry", "frown", []),
    "furious": ("wide", "angry", "grit", []),
    "shocked": ("tiny_pupil", "raise", "shock", []),
    "scared": ("tiny_pupil", "worried", "wavy", ["sweat"]),
    "surprised": ("wide", "raise", "small_o", []),
    "suspicious": ("half_lid", "angry", "neutral", []),
    "determined": ("dot", "angry", "grit", []),
    "nervous": ("wide", "worried", "wavy", ["sweat"]),
    "sleepy": ("blink", "low", "small_o", []),
    "evil": ("dot", "angry", "evil", []),
    "confused": ("dot", "smug", "wavy", []),
    "embarrassed": ("dot", "worried", "smile", ["blush", "sweat"]),
    "love": ("love", "raise", "smile", ["blush"]),
    "dead": ("x_dead", "low", "wavy", []),
}


def render_face(name: str, female: bool = False) -> Image.Image:
    eye_s, brow_s, mouth_s, extras = EXPRESSIONS[name]
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    ex_l, ex_r = 355, 669
    ey = 430
    my = 660

    if "blush" in extras:
        draw.ellipse((220, 505, 345, 575), fill=PINK)
        draw.ellipse((679, 505, 804, 575), fill=PINK)

    if "tears" in extras:
        draw.rounded_rectangle((ex_l - 22, ey + 40, ex_l + 22, ey + 230), radius=20, fill=TEAR)
        draw.rounded_rectangle((ex_r - 22, ey + 40, ex_r + 22, ey + 230), radius=20, fill=TEAR)

    draw_eye(draw, ex_l, ey, eye_s, side=-1, female=female)
    draw_eye(draw, ex_r, ey, eye_s, side=1, female=female)
    draw_brow(draw, ex_l, ey, brow_s, side=-1, female=female)
    draw_brow(draw, ex_r, ey, brow_s, side=1, female=female)
    draw_mouth(draw, 512, my, mouth_s)

    if "sweat" in extras:
        sx, sy = 775, 290
        draw.polygon([(sx, sy - 62), (sx - 38, sy + 20), (sx + 38, sy + 20)], fill=SWEAT)
        draw.ellipse((sx - 38, sy - 10, sx + 38, sy + 64), fill=SWEAT)

    return img


def build_all_faces() -> tuple[Path, Path]:
    FACES_DIR.mkdir(parents=True, exist_ok=True)
    studio_tex = find_studio_textures_dir()

    preview_tiles = []
    for name in EXPRESSIONS:
        for suffix, is_female in (("", False), ("_f", True)):
            fname = f"{name}{suffix}.png"
            im = render_face(name, female=is_female)
            out = FACES_DIR / fname
            im.save(out)
            shutil.copy2(out, studio_tex / fname)
            if not is_female:
                preview_tiles.append((name, im))

    # Build a phone-size preview sheet (96px faces on warm skin background)
    cols = 6
    rows = math.ceil(len(preview_tiles) / cols)
    cell = 136
    sheet = Image.new("RGB", (cols * cell, rows * cell), (32, 32, 38))
    sdraw = ImageDraw.Draw(sheet)
    for idx, (name, im) in enumerate(preview_tiles):
        r, c = divmod(idx, cols)
        x0, y0 = c * cell + 20, r * cell + 12
        sdraw.rounded_rectangle((x0, y0, x0 + 96, y0 + 96), radius=14, fill=(245, 205, 165))
        small = im.resize((96, 96), Image.Resampling.LANCZOS)
        sheet.paste(small, (x0, y0), small)
        sdraw.text((x0, y0 + 100), name, fill=(235, 235, 240))
    sheet_path = FACES_DIR / "_face_sheet.png"
    sheet.save(sheet_path)
    return FACES_DIR, studio_tex


if __name__ == "__main__":
    local_dir, tex_dir = build_all_faces()
    print(f"Generated {len(EXPRESSIONS) * 2} faces in {local_dir}")
    print(f"Copied to Studio textures: {tex_dir}")
