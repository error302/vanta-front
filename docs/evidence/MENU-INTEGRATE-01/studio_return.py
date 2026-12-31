#!/usr/bin/env python3
"""Deploy then return to lobby on the local after-review place. PlaceId 0 only."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio_review import EVIDENCE, IDENTITY, ReviewMcp, click_named, save_capture, wait_for_local
from sync_studio_mcp import MCP_BAT, McpError

STATE = """
local player = game:GetService("Players").LocalPlayer
local menu = player.PlayerGui:FindFirstChild("VF_Menu")
local leave = player.PlayerGui:FindFirstChild("VF_LeaveMatch") or player.PlayerGui:FindFirstChildWhichIsA("ScreenGui")
return string.format(
  "menuEnabled=%s deployed=%s viewport=%s",
  tostring(menu and menu.Enabled),
  tostring(player:GetAttribute("VFDeployReady") ~= nil),
  tostring(workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize)
)
"""


def main() -> int:
    mcp = ReviewMcp(MCP_BAT)
    log: list[str] = []

    def say(msg: str) -> None:
        print(msg, flush=True)
        log.append(msg)

    try:
        local = wait_for_local(mcp, "MENU-INTEGRATE-01-after-review", 20)
        studio_id = local["id"]
        identity = mcp.call(
            "execute_luau",
            {"code": IDENTITY, "datamodel_type": "Edit", "studio_id": studio_id},
        )
        say("IDENTITY=" + identity)
        if "placeId=0" not in identity:
            raise McpError("PlaceId is not 0")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        say("LOBBY=" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        say(click_named(mcp, studio_id, "DEPLOY"))
        time.sleep(8)
        say("DEPLOYED=" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "after_deployed"},
        )
        say(save_capture(cap, EVIDENCE / "after_deployed.png"))
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "keyPress", "key_code": "F2"},
                    {"action": "wait", "wait_time_ms": 800},
                ],
            },
        )
        time.sleep(1)
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "after_match_menu"},
        )
        say(save_capture(cap, EVIDENCE / "after_match_menu.png"))
        say(click_named(mcp, studio_id, "LEAVE MATCH"))
        time.sleep(0.6)
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "after_leave_confirm"},
        )
        say(save_capture(cap, EVIDENCE / "after_leave_confirm.png"))
        say(click_named(mcp, studio_id, "RETURN TO LOBBY"))
        time.sleep(4)
        say("RETURNED=" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "after_return_lobby"},
        )
        say(save_capture(cap, EVIDENCE / "after_return_lobby.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        say("PLAY_STOPPED")
    except Exception as error:
        say("ERROR=" + str(error))
        (EVIDENCE / "studio-return.log").write_text("\n".join(log) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    (EVIDENCE / "studio-return.log").write_text("\n".join(log) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
