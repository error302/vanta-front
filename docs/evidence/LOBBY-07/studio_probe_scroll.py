#!/usr/bin/env python3
"""Play LOBBY-07-work and report whether SETTINGS/CHALLENGES/CAREER/STORE scroll. Does not save."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

PROBE = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
local root = gui and gui.Root
local content = root and root:FindFirstChild("Content")
local scroll = content and content:FindFirstChild("ScreenScroll")
local cam = workspace.CurrentCamera
if not (scroll and scroll:IsA("ScrollingFrame")) then
	return string.format("viewport=%s scroll=missing", tostring(cam.ViewportSize))
end
return string.format(
	"viewport=%s abs=%s canvas=%s window=%s enabled=%s y=%s",
	tostring(cam.ViewportSize),
	tostring(scroll.AbsoluteSize),
	tostring(scroll.AbsoluteCanvasSize),
	tostring(scroll.AbsoluteWindowSize),
	tostring(scroll.ScrollingEnabled),
	tostring(scroll.CanvasPosition)
)
"""


def click(mcp: StudioMcp, sid: str, path: str) -> str:
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": sid,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "instance_path": path, "mouse_button": "left"}],
        },
    )


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    started = False
    sid = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "LOBBY-07" in json.dumps(e))
        if local.get("placeId") == 85291622942077:
            raise McpError("live place is open")
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(14)
        career = mcp.call(
            "execute_luau",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "code": r"""
local badge = game.Players.LocalPlayer.PlayerGui.VF_Menu.Root.TopBar:FindFirstChild("RankBadge", true)
return badge and badge:GetFullName() or "missing"
""",
            },
        )
        pages = (
            ("SETTINGS", "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"),
            ("CHALLENGES", "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_challenges"),
            ("STORE", "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_store"),
        )
        for name, path in pages:
            print(name + "_CLICK=" + click(mcp, sid, path))
            time.sleep(0.8)
            print(name + "=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        if "missing" not in career:
            path = career.split("PlayerGui.", 1)[-1] if "PlayerGui." in career else career
            print("CAREER_CLICK=" + click(mcp, sid, "LocalPlayer.PlayerGui." + path))
            time.sleep(0.8)
            print("CAREER=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        print("STOPPED_NO_SAVE")
    finally:
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            except Exception:
                pass
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
