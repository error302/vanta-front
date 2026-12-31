#!/usr/bin/env python3
"""Confirm LOBBY-03 Play lobby, then stop. Does not save."""

from __future__ import annotations

import base64
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-confirm-lobby03.log"


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request("tools/call", {"name": name, "arguments": arguments}, timeout=timeout)
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:1500]}")
        return result


def save_capture(result: dict, dest: Path) -> str:
    for item in result.get("content") or []:
        if isinstance(item, dict) and item.get("type") == "image" and item.get("data"):
            dest.write_bytes(base64.b64decode(item["data"]))
            return f"saved {dest.name} ({dest.stat().st_size} bytes)"
    return f"no image for {dest.name}"


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    started = False
    studio_id = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "LOBBY-03" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("LOBBY-03 studio missing: " + raw)
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": studio_id,
                "datamodel_type": "Edit",
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
            },
        )
        log("IDENTITY=" + ident)
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 436, "y": 203, "mouse_button": "left"}],
            },
        )
        time.sleep(0.4)
        probe = mcp.call(
            "execute_luau",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "code": """
local user = game:GetService("UserInputService")
local cam = workspace.CurrentCamera
return string.format("viewport=%s menu=%s mouse=%s/%s", tostring(cam and cam.ViewportSize), tostring(game.Players.LocalPlayer:GetAttribute("VFMenuOpen")), tostring(user.MouseIconEnabled), tostring(user.MouseBehavior))
""",
            },
        )
        log("PROBE=" + probe)
        shot = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "lobby03_place_confirm"},
        )
        log(save_capture(shot, EVIDENCE / "15_lobby03_place_play.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        started = False
        log("STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        if started and studio_id:
            try:
                mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
            except Exception:
                pass
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
