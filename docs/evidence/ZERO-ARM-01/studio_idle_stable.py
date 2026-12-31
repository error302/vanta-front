#!/usr/bin/env python3
"""Capture two idle frames two seconds apart. Does not save."""

from __future__ import annotations

import base64
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
EVIDENCE = Path(__file__).resolve().parent

READY = r"""
local pg = game.Players.LocalPlayer.PlayerGui
return string.format("startup=%s menu=%s", tostring(pg:FindFirstChild("VF_Startup") ~= nil), tostring(pg:FindFirstChild("VF_Menu") ~= nil))
"""

PROBE = r"""
local zero = workspace.VF_LobbyStage:FindFirstChild("HumanZeroPreview")
local hl = zero:FindFirstChild("Hand.L", true)
local hr = zero:FindFirstChild("Hand.R", true)
return string.format("span=%.3f playback=%s pivot=%s", (hl.WorldPosition-hr.WorldPosition).Magnitude, tostring(zero:GetAttribute("IdlePlayback")), tostring(zero:GetPivot().Position))
"""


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
            return f"saved {dest.name}"
    return "no image"


def main() -> int:
    mcp = ReviewMcp(MCP_BAT)
    started = False
    sid = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "ZERO-ARM-01-work" in json.dumps(e))
        if local.get("placeId") == LIVE_PLACE:
            raise McpError("live")
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        deadline = time.time() + 20
        while time.time() < deadline:
            try:
                probe = mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": READY})
                if "startup=false" in probe and "menu=true" in probe:
                    break
            except Exception:
                pass
            time.sleep(0.3)
        time.sleep(1.0)
        mcp.call("user_mouse_input", {"studio_id": sid, "datamodel_type": "Client", "actions": [{"action": "mouseButtonClick", "x": 900, "y": 280, "mouse_button": "left"}]})
        print("A=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        print(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "idle_a"}), EVIDENCE / "08_idle_a.png"))
        time.sleep(2.0)
        print("B=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        print(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "idle_b"}), EVIDENCE / "09_idle_b.png"))
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        return 0
    except Exception as error:
        print("ERROR=" + str(error))
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            except Exception:
                pass
        mcp.close()
        return 1
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
