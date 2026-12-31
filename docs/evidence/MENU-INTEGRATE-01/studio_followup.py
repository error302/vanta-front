#!/usr/bin/env python3
"""Follow-up: LOADOUT/OPERATORS clip, scroll, deploy/return. Local PlaceId 0 only."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio_review import (  # noqa: E402
    EVIDENCE,
    IDENTITY,
    ReviewMcp,
    click_named,
    save_capture,
    studios,
    wait_for_local,
)
from sync_studio_mcp import MCP_BAT, McpError  # noqa: E402

MEASURE = """
local player = game:GetService("Players").LocalPlayer
local gui = player.PlayerGui.VF_Menu
local cam = workspace.CurrentCamera
local lines = { "viewport=" .. tostring(cam.ViewportSize) }
local function add(inst)
  if not inst then
    return
  end
  local p, s = inst.AbsolutePosition, inst.AbsoluteSize
  table.insert(lines, string.format("%s vis=%s y=%.1f h=%.1f bottom=%.1f", inst:GetFullName(), tostring(inst.Visible), p.Y, s.Y, p.Y + s.Y))
end
add(gui.Root.Content)
local loadout = gui.Root.Content:FindFirstChild("LoadoutFrame", true)
local operators = gui.Root.Content:FindFirstChild("OperatorsFrame", true)
add(loadout)
add(operators)
if loadout then
  add(loadout:FindFirstChild("LoadoutBodyScroll", true))
  add(loadout:FindFirstChild("Equipment", true))
  add(loadout:FindFirstChild("Customize", true))
end
if operators then
  add(operators:FindFirstChild("OperatorsBodyScroll", true))
  add(operators:FindFirstChild("Equip", true))
  add(operators:FindFirstChild("Bio", true))
end
local deploy = gui:FindFirstChild("Btn_DEPLOY", true)
add(deploy)
local strip = gui:FindFirstChild("SessionStrip", true)
add(strip)
return table.concat(lines, "\\n")
"""

DEPLOY_STATE = """
local player = game:GetService("Players").LocalPlayer
local menu = player.PlayerGui:FindFirstChild("VF_Menu")
local training = workspace:FindFirstChild("VF_Training")
return string.format(
  "menu=%s menuEnabled=%s training=%s deployedAttr=%s pos=%s",
  tostring(menu ~= nil),
  tostring(menu and menu.Enabled),
  tostring(training ~= nil),
  tostring(player:GetAttribute("VFDeployed") or player:GetAttribute("VFMenuOpen")),
  tostring(player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player.Character.HumanoidRootPart.Position)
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
        say("STUDIO=" + json.dumps(local))
        identity = mcp.call(
            "execute_luau",
            {"code": IDENTITY, "datamodel_type": "Edit", "studio_id": studio_id},
        )
        say("IDENTITY=" + identity)
        if "placeId=0" not in identity:
            raise McpError("PlaceId is not 0")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        say(click_named(mcp, studio_id, "LOADOUT"))
        time.sleep(0.5)
        say("LOADOUT_MEASURE=\n" + mcp.call("execute_luau", {"code": MEASURE, "datamodel_type": "Client", "studio_id": studio_id}))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "moveTo", "x": 430, "y": 280},
                    {"action": "scrollDown"},
                    {"action": "scrollDown"},
                    {"action": "scrollDown"},
                    {"action": "wait", "wait_time_ms": 300},
                ],
            },
        )
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "after_loadout_scrolled"},
        )
        say(save_capture(cap, EVIDENCE / "after_loadout_scrolled.png"))
        say("LOADOUT_AFTER_SCROLL=\n" + mcp.call("execute_luau", {"code": MEASURE, "datamodel_type": "Client", "studio_id": studio_id}))
        say(click_named(mcp, studio_id, "OPERATORS"))
        time.sleep(0.5)
        say("OPERATORS_MEASURE=\n" + mcp.call("execute_luau", {"code": MEASURE, "datamodel_type": "Client", "studio_id": studio_id}))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "moveTo", "x": 430, "y": 280},
                    {"action": "scrollDown"},
                    {"action": "scrollDown"},
                    {"action": "scrollDown"},
                    {"action": "wait", "wait_time_ms": 300},
                ],
            },
        )
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "after_operators_scrolled"},
        )
        say(save_capture(cap, EVIDENCE / "after_operators_scrolled.png"))
        say(click_named(mcp, studio_id, "PLAY"))
        time.sleep(0.4)
        say("PRE_DEPLOY=" + mcp.call("execute_luau", {"code": DEPLOY_STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        say(click_named(mcp, studio_id, "DEPLOY"))
        time.sleep(8)
        say("POST_DEPLOY=" + mcp.call("execute_luau", {"code": DEPLOY_STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "after_deployed"},
        )
        say(save_capture(cap, EVIDENCE / "after_deployed.png"))
    except Exception as error:
        say("PARTIAL_ERROR=" + str(error))

    # Return path: F2 opens lobby. Use keyboard tool if present.
    try:
        local = wait_for_local(mcp, "MENU-INTEGRATE-01-after-review", 10)
        studio_id = local["id"]
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "keyDown", "key_code": "F2"},
                    {"action": "keyUp", "key_code": "F2"},
                    {"action": "wait", "wait_time_ms": 800},
                ],
            },
        )
        time.sleep(1.5)
        say("AFTER_F2=" + mcp.call("execute_luau", {"code": DEPLOY_STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "after_return_lobby"},
        )
        say(save_capture(cap, EVIDENCE / "after_return_lobby.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        say("PLAY_STOPPED")
    except Exception as error:
        say("RETURN_ERROR=" + str(error))

    (EVIDENCE / "studio-after-followup.log").write_text("\n".join(log) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
