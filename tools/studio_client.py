import base64
import io
import json
import subprocess
import sys
import time
from pathlib import Path
from typing import Any, Optional

from PIL import Image, ImageStat

from config import DEFAULT_PLACE_MATCH, LUAU_DIR, find_studio_mcp

LUAU_LOAD_ORDER = [
    "core.lua",
    "light.lua",
    "faces_cast.lua",
    "anim.lua",
    "camera.lua",
    "places.lua",
    "pro_world.lua",
    "scene.lua",
    "ep01_hook.lua",
    "ep01_en_hook.lua",
]


class StudioClient:
    """Direct JSON-RPC 2.0 client for Roblox Studio's built-in StudioMCP.exe."""

    def __init__(self, place_match: str = DEFAULT_PLACE_MATCH):
        self.place_match = place_match
        self.mcp_path = find_studio_mcp()
        self.proc = subprocess.Popen(
            [self.mcp_path],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            encoding="utf-8",
            bufsize=1,
        )
        self._req_id = 0
        self._cap_id = 0
        self.studio_id: Optional[str] = None
        self.studio_name: Optional[str] = None
        self._initialize()

    def _send(self, payload: dict) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.write(json.dumps(payload, ensure_ascii=False) + "\n")
        self.proc.stdin.flush()

    def _rpc(self, method: str, params: dict) -> dict:
        self._req_id += 1
        rid = self._req_id
        self._send({"jsonrpc": "2.0", "id": rid, "method": method, "params": params})
        assert self.proc.stdout is not None
        while True:
            line = self.proc.stdout.readline()
            if not line:
                raise RuntimeError("StudioMCP closed stdout unexpectedly")
            line = line.strip()
            if not line:
                continue
            try:
                msg = json.loads(line)
            except json.JSONDecodeError:
                continue
            if msg.get("id") == rid:
                if "error" in msg:
                    raise RuntimeError(f"MCP error: {msg['error']}")
                return msg.get("result", {})

    def _initialize(self) -> None:
        self._rpc(
            "initialize",
            {
                "protocolVersion": "2025-03-26",
                "capabilities": {},
                "clientInfo": {"name": "itt-pipeline", "version": "1.0"},
            },
        )
        self._send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        self.select_studio(self.place_match)

    def call_tool(self, name: str, arguments: dict) -> dict:
        res = self._rpc("tools/call", {"name": name, "arguments": arguments})
        if res.get("isError"):
            texts = [c.get("text", "") for c in res.get("content", []) if c.get("type") == "text"]
            raise RuntimeError(f"Tool {name} failed: {' '.join(texts)}")
        return res

    def select_studio(self, place_match: str = "") -> str:
        res = self.call_tool("list_roblox_studios", {})
        text = "".join(c.get("text", "") for c in res.get("content", []) if c.get("type") == "text")
        data = json.loads(text)
        studios = data.get("studios", [])
        if not studios:
            raise RuntimeError("No Roblox Studio instances connected to StudioMCP")
        chosen = None
        if place_match:
            for s in studios:
                if place_match.lower() in s.get("name", "").lower():
                    chosen = s
                    break
        if chosen is None:
            if len(studios) == 1:
                chosen = studios[0]
            else:
                names = [s.get("name") for s in studios]
                raise RuntimeError(f"Place '{place_match}' not found among open Studios: {names}")
        self.studio_id = chosen["id"]
        self.studio_name = chosen["name"]
        return self.studio_id

    def luau(self, code: str, timeout: int = 120) -> str:
        assert self.studio_id is not None
        res = self.call_tool(
            "execute_luau",
            {
                "code": code,
                "datamodel_type": "Edit",
                "studio_id": self.studio_id,
                "timeout": timeout,
            },
        )
        texts = [c.get("text", "") for c in res.get("content", []) if c.get("type") == "text"]
        return "\n".join(texts).strip()

    def capture(
        self,
        cam_pos: Optional[list[float]] = None,
        look_at: Optional[list[float]] = None,
        retries: int = 5,
    ) -> Image.Image:
        assert self.studio_id is not None
        self._cap_id += 1
        args: dict[str, Any] = {
            "studio_id": self.studio_id,
            "datamodel_type": "Edit",
            "capture_id": f"ITT_Cap_{self._cap_id}",
        }
        if cam_pos is not None and look_at is not None:
            args["camera_position"] = cam_pos
            args["look_at_position"] = look_at
        last_err: Optional[Exception] = None
        for attempt in range(retries):
            try:
                res = self.call_tool("screen_capture", args)
                for item in res.get("content", []):
                    if item.get("type") == "image" and item.get("data"):
                        raw = base64.b64decode(item["data"])
                        im = Image.open(io.BytesIO(raw)).convert("RGB")
                        # Guard against blank white captures when Studio is minimized/covered
                        means = ImageStat.Stat(im).mean
                        if sum(means) / 3.0 >= 250.0:
                            raise RuntimeError(
                                "Studio viewport captured pure white — please unminimize/bring Roblox Studio to the front!"
                            )
                        return im
                raise RuntimeError("No image payload in screen_capture response")
            except Exception as e:
                last_err = e
                time.sleep(0.35 * (attempt + 1))
        raise RuntimeError(f"screen_capture failed after {retries} tries: {last_err}")

    def load_all_modules(self) -> list[str]:
        loaded = []
        for fname in LUAU_LOAD_ORDER:
            path = LUAU_DIR / fname
            if not path.exists():
                continue
            code = path.read_text(encoding="utf-8")
            self.luau(code)
            loaded.append(fname)
        return loaded

    def close(self) -> None:
        if self.proc.poll() is None:
            try:
                if self.proc.stdin:
                    self.proc.stdin.close()
                self.proc.terminate()
                self.proc.wait(timeout=3)
            except Exception:
                self.proc.kill()

    def __enter__(self) -> "StudioClient":
        return self

    def __exit__(self, *args) -> None:
        self.close()


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "ping"
    with StudioClient() as client:
        if cmd == "ping":
            print(f"Connected: {client.studio_name} ({client.studio_id})")
            print("Luau 1+1 =", client.luau("return 1+1"))
        elif cmd == "load":
            mods = client.load_all_modules()
            print("Loaded modules:", ", ".join(mods))
        elif cmd == "eval":
            snippet = " ".join(sys.argv[2:])
            print(client.luau(snippet))
        else:
            print("Usage: python tools/studio_client.py [ping|load|eval <code>]")
