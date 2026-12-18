import glob
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = ROOT / "tools"
LUAU_DIR = ROOT / "luau"
ASSETS_DIR = ROOT / "assets"
FACES_DIR = ASSETS_DIR / "faces"
STORIES_DIR = ROOT / "stories"

# Default place name filter so multi-window Studio setups never hit the wrong window.
DEFAULT_PLACE_MATCH = os.environ.get("ITT_PLACE_NAME", "12182026_1")

FACE_TEXTURE_FOLDER = "itt_faces"


def find_ffmpeg() -> str:
    env = os.environ.get("FFMPEG_PATH")
    if env and os.path.isfile(env):
        return env
    local_app = os.environ.get("LOCALAPPDATA", "")
    candidates = glob.glob(
        os.path.join(local_app, "Microsoft", "WinGet", "Packages", "Gyan.FFmpeg*", "**", "ffmpeg.exe"),
        recursive=True,
    )
    if candidates:
        candidates.sort(key=os.path.getmtime, reverse=True)
        return candidates[0]
    return "ffmpeg"


def find_ffprobe() -> str:
    ff = find_ffmpeg()
    if os.path.isfile(ff):
        probe = os.path.join(os.path.dirname(ff), "ffprobe.exe")
        if os.path.isfile(probe):
            return probe
    return "ffprobe"


def find_studio_mcp() -> str:
    local_app = os.environ.get("LOCALAPPDATA", "")
    candidates = glob.glob(os.path.join(local_app, "Roblox", "Versions", "*", "StudioMCP.exe"))
    if not candidates:
        raise FileNotFoundError("StudioMCP.exe not found under %LOCALAPPDATA%\\Roblox\\Versions")
    candidates.sort(key=os.path.getmtime, reverse=True)
    return candidates[0]


def find_studio_textures_dir() -> Path:
    mcp_path = Path(find_studio_mcp())
    tex_dir = mcp_path.parent / "content" / "textures" / FACE_TEXTURE_FOLDER
    tex_dir.mkdir(parents=True, exist_ok=True)
    return tex_dir


def find_caption_font() -> str:
    # Bold system fonts with full Vietnamese diacritics support
    for name in ("segoeuib.ttf", "arialbd.ttf", "tahomabd.ttf", "verdanab.ttf"):
        p = Path("C:/Windows/Fonts") / name
        if p.exists():
            return str(p)
    raise FileNotFoundError("No bold Vietnamese-capable font found in C:/Windows/Fonts")
