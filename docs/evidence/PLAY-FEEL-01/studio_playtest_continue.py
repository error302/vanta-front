#!/usr/bin/env python3
"""Continue the local PlaceId 0 playtest: ADS, fire, death/respawn, console."""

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
LOG = EVIDENCE / "studio-playtest-continue.log"


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request(
            "tools/call", {"name": name, "arguments": arguments}, timeout=timeout
        )
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:1500]}")
        return result


def save_capture(result: dict, dest: Path) -> str:
    dest.parent.mkdir(parents=True, exist_ok=True)
    for item in result.get("content") or []:
        if isinstance(item, dict) and item.get("type") == "image" and item.get("data"):
            dest.write_bytes(base64.b64decode(item["data"]))
            return f"saved {dest.name} ({dest.stat().st_size} bytes)"
        text = (item.get("text") or "") if isinstance(item, dict) else ""
        if text.startswith("{") and "data" in text:
            try:
                payload = json.loads(text)
            except json.JSONDecodeError:
                payload = None
            if isinstance(payload, dict) and payload.get("data"):
                dest.write_bytes(base64.b64decode(payload["data"]))
                return f"saved {dest.name} ({dest.stat().st_size} bytes)"
    dest.with_suffix(".json").write_text(json.dumps(result)[:4000], encoding="utf-8")
    return f"no image for {dest.name}"


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    if isinstance(data, list):
        return data
    return data.get("studios", [])


STATE = r"""
local player = game:GetService("Players").LocalPlayer
local char = player.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
local root = char and char:FindFirstChild("HumanoidRootPart")
local cam = workspace.CurrentCamera
local menu = player.PlayerGui:FindFirstChild("VF_Menu")
return table.concat({
  "placeId=" .. tostring(game.PlaceId),
  "viewport=" .. tostring(cam and cam.ViewportSize),
  "menuEnabled=" .. tostring(menu and menu.Enabled),
  "health=" .. tostring(hum and hum.Health),
  "walk=" .. tostring(hum and hum.WalkSpeed),
  "mode=" .. tostring(hum and hum:GetAttribute("VFMode")),
  "weapon=" .. tostring(hum and hum:GetAttribute("VFWeapon")),
  "charge=" .. tostring(hum and hum:GetAttribute("VFCharge")),
  "capacity=" .. tostring(hum and hum:GetAttribute("VFCapacity")),
  "reserve=" .. tostring(hum and hum:GetAttribute("VFReserve")),
  "aim=" .. tostring(hum and hum:GetAttribute("VFAim")),
  "move=" .. tostring(hum and hum.MoveDirection.Magnitude),
  "speed=" .. tostring(root and Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude),
  "pos=" .. tostring(root and root.Position),
  "camType=" .. tostring(cam and cam.CameraType),
  "fov=" .. tostring(cam and cam.FieldOfView),
  "sprintHeld=" .. tostring(game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.LeftShift)),
  "wHeld=" .. tostring(game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.W)),
}, "\n")
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        listed = studios(mcp)
        log("STUDIOS=" + json.dumps(listed))
        if not listed:
            raise McpError("no studio listed")
        local = listed[0]
        if local.get("placeId") == LIVE_PLACE:
            raise McpError("live place is open; aborting")
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
                "datamodel_type": "Client",
                "studio_id": studio_id,
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")
        log("NOW=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "continue_now"})
        log(save_capture(cap, EVIDENCE / "08_continue_now.png"))

        viewport = mcp.call(
            "execute_luau",
            {
                "code": "local cam = workspace.CurrentCamera; return string.format('%.1f,%.1f', cam.ViewportSize.X/2, cam.ViewportSize.Y/2)",
                "datamodel_type": "Client",
                "studio_id": studio_id,
            },
        )
        cx, cy = [float(part) for part in viewport.split(",")]
        log(f"CENTER={cx},{cy}")
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "moveTo", "x": cx, "y": cy},
                    {"action": "mouseButtonDown", "mouse_button": "right"},
                    {"action": "wait", "wait_time_ms": 600},
                ],
            },
        )
        log("ADS=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "ads"})
        log(save_capture(cap, EVIDENCE / "05_ads.png"))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "moveTo", "x": cx, "y": cy},
                    {"action": "mouseButtonClick", "mouse_button": "left"},
                    {"action": "wait", "wait_time_ms": 250},
                    {"action": "mouseButtonUp", "mouse_button": "right"},
                ],
            },
        )
        time.sleep(0.3)
        log("AFTER_FIRE=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "fire"})
        log(save_capture(cap, EVIDENCE / "06_after_fire.png"))

        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "keyPress", "key_code": "V"},
                    {"action": "wait", "wait_time_ms": 500},
                ],
            },
        )
        log("AFTER_V=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "tps"})
        log(save_capture(cap, EVIDENCE / "07_after_v.png"))

        # Stand still and record whether the fight continues to death/respawn.
        for i in range(8):
            time.sleep(1.0)
            log(f"WAIT_{i+1}=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "late"})
        log(save_capture(cap, EVIDENCE / "09_late_fight.png"))

        console = mcp.call("get_console_output", {"studio_id": studio_id})
        (EVIDENCE / "console.txt").write_text(console, encoding="utf-8")
        log("CONSOLE_SAVED")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        log("PLAY_STOPPED")
    except Exception as error:
        log(f"ERROR={error}")
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
