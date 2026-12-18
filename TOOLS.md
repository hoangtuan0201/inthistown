# In This Town — Toolkit Reference (`TOOLS.md`)

## Environment
- **Python venv:** `.\.venv\Scripts\python.exe` (Python 3.12, `pillow`, `numpy`, `gtts`, `edge-tts`, `faster-whisper`)
- **FFmpeg:** auto-detected in `tools/config.py` (Winget Gyan.FFmpeg 9.1)
- **Roblox Studio Place:** `12182026_1` (`StarterPlayer.AvatarJointUpgrade = Disabled`)
- **Language:** Vietnamese voice + Vietnamese captions (`segoeuib.ttf`, lower third, 1–3 words, active word yellow)
- **Colour look:** `natural` (Tông 2 — Tự nhiên, saturation target 0.40–0.50)

## Commands (run from project root)
- **Ping Studio:** `.\.venv\Scripts\python.exe tools\studio_client.py ping`
- **Reload all Luau modules (after Studio restart):** `.\.venv\Scripts\python.exe tools\studio_client.py load`
- **Eval Luau snippet:** `.\.venv\Scripts\python.exe tools\studio_client.py eval "return 1+1"`
- **Regenerate & copy 58 faces to Studio:** `.\.venv\Scripts\python.exe tools\faces.py`
- **Render 3 colour looks sheet:** `.\.venv\Scripts\python.exe tools\style_looks.py assets\colour_looks_sheet.png`
- **Voice + word timing (Vietnamese gTTS):** `.\.venv\Scripts\python.exe tools\voice.py stories\<name> gtts 1.24`
- **Voice + word timing (English Kokoro ONNX `am_michael`):** `.\.venv\Scripts\python.exe tools\voice_en.py stories\<name> am_michael 1.18`
- **Resolve word anchors (`plan.json` -> `plan_resolved.json`):** `.\.venv\Scripts\python.exe tools\plan_resolver.py stories\<name>`
- **Capture stills contact sheet:** `.\.venv\Scripts\python.exe tools\stills.py stories\<name> 0.2,3.1,4.2`
- **Render frames (background, resumable; measured ~0.76 s/frame):** `.\.venv\Scripts\python.exe tools\render.py stories\<name> [start_s] [end_s] [fps=30]`
- **Assemble 1080x1920 MP4 + phone copy (-15 LUFS):** `.\.venv\Scripts\python.exe tools\assemble.py stories\<name> 30`
- **Quality report + first-3s strip:** `.\.venv\Scripts\python.exe tools\qa_report.py stories\<name>`

## Places & Layout Facts
### `sample_corner` (`luau/places.lua`)
- Street runs along **X axis**; buildings face **+Z** on North sidewalk (`Z = -22`, front facades at `Z = -14`).
- North sidewalk: `Y = 0.5` top, `Z = -14 .. +2`. Asphalt road: `Y = 0.0` top, `Z = +2 .. +24`.
- Lamps at `(-11, 0.5, 1.2)` and `(11, 0.5, 1.2)`.
- Anchors: `cafe_front (0, 0.5, -4.5)`, `cafe_left (-5.5, 0.5, -5.5)`, `cafe_right (5.5, 0.5, -5.0)`, `walk_start (-14, 0.5, -2.5)`, `walk_end (14, 0.5, -2.5)`, `bakery_front (-20, 0.5, -5.0)`, `shop_front (20, 0.5, -5.0)`.

## Plan Defaults
- Camera default: `player` (`fov=62, dist=12.5, height=8.2`), accents: `wide`, `full`, `medium`, `mcu`, `cu`, `drone`.
- **Important:** Keep Roblox Studio visible (not minimized/covered) during `style_looks.py`, `stills.py`, and `render.py`.
