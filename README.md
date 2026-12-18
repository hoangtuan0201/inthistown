# In This Town — Automated Roblox Story Shorts Pipeline

Automated production pipeline for creating vertical **9:16 (1080×1920, 30 fps)** narrated Roblox storytelling shorts (*"In this town, ..."* style) by driving **Roblox Studio over MCP** (`StudioMCP.exe`) with Python + Luau.

## Features
- **Roblox Studio MCP Client (`tools/studio_client.py`):** Direct JSON-RPC 2.0 bridge with multi-window place selection, Luau module loader, and white-frame capture protection.
- **Creator Store 3D World & R6 Cast (`luau/pro_world.lua`, `luau/faces_cast.lua`):** Ground-aligned Creator Store buildings, stylized trees/lamps/benches, classroom/park/bank/bedroom/clock-tower sets, real Roblox R6 outfits & 3D hair/hat accessories, and crisp 400-PPS `SurfaceGui` face cards (`tools/faces.py`).
- **Deterministic Frame Engine (`luau/scene.lua`, `luau/anim.lua`, `luau/camera.lua`):** Pure `frame(t)` posing with angle-blended camera trajectories, dynamic mood lighting + 3D clouds, and story-specific hooks (`luau/ep01_hook.lua`, `luau/ep01_en_hook.lua`).
- **AI Narration & Word-Level Sync:**
  - English: local **Kokoro ONNX** (`tools/voice_en.py`, e.g., `am_adam` / `am_michael`) + `faster-whisper` word alignment.
  - Vietnamese: `gTTS` / `edge-tts` (`tools/voice.py`) + `faster-whisper` alignment.
- **Video Assembly & QA (`tools/assemble.py`, `tools/qa_report.py`):** 9:16 crop & scale, word-synced pop-in captions, post-FX (flash/shake/tint), `-15 LUFS` loudness normalization, compact phone copy, and automated QA metrics + first-3s hook strip.

## Quick Setup
1. **Prerequisites:** Windows + Roblox Studio (with built-in MCP enabled), Python 3.10+, and FFmpeg.
2. In your Roblox Studio place, set **`StarterPlayer.AvatarJointUpgrade = Disabled`** by hand (required for classic R6 `Motor6D` code poses).
3. Install Python dependencies:
   ```powershell
   python -m venv .venv
   .\.venv\Scripts\pip install -r requirements.txt
   ```
4. *(For English Kokoro TTS)* Download `kokoro-v1.0.onnx` and `voices-v1.0.bin` from [kokoro-onnx releases](https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0) into `assets/kokoro/`.
5. Generate crisp face textures into Roblox Studio:
   ```powershell
   .\.venv\Scripts\python tools\faces.py
   ```

## Production Workflow
See [`TOOLS.md`](TOOLS.md) for the full one-page command reference.
```powershell
# 1. Generate voice + word timings
.\.venv\Scripts\python tools\voice_en.py stories\ep01_en_long am_adam 1.18

# 2. Resolve word anchors & check composition
.\.venv\Scripts\python tools\plan_resolver.py stories\ep01_en_long
.\.venv\Scripts\python tools\check_comp.py stories\ep01_en_long

# 3. Inspect stills sheet before rendering
.\.venv\Scripts\python tools\stills.py stories\ep01_en_long 0.5,14.5,27.75,51.5,83.0,105.5,137.25

# 4. Render frames (keep Roblox Studio visible; auto-cleans Roblox capture cache)
.\.venv\Scripts\python tools\render.py stories\ep01_en_long

# 5. Assemble 1080x1920 MP4 + phone copy & run QA report
.\.venv\Scripts\python tools\assemble.py stories\ep01_en_long 30
.\.venv\Scripts\python tools\qa_report.py stories\ep01_en_long
```
