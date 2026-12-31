#!/usr/bin/env python3
"""RESCUE-01 menu BACK, TPS walkthrough, and return. Does not save the place."""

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
FRAMES = EVIDENCE / "walk_frames"
LOG = EVIDENCE / "studio-verify.log"

PROBE = r"""
local player = game.Players.LocalPlayer
local uis = game:GetService("UserInputService")
local cam = workspace.CurrentCamera
local gui = player.PlayerGui:FindFirstChild("VF_Menu")
local pause = player.PlayerGui:FindFirstChild("VF_Pause")
local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
local lighting = game:GetService("Lighting")
return string.format(
	"viewport=%s menu=%s pause=%s deployed=%s mouse=%s/%s cam=%s mode=%s fov=%.1f pos=%s speed=%.2f clock=%.2f bright=%.2f fogEnd=%.1f",
	tostring(cam.ViewportSize),
	tostring(gui ~= nil and gui.Enabled),
	tostring(pause ~= nil),
	tostring(player:GetAttribute("VFDeployed")),
	tostring(uis.MouseBehavior),
	tostring(uis.MouseIconEnabled),
	tostring(cam.CameraType),
	tostring(player.CameraMode),
	cam.FieldOfView,
	hrp and tostring(hrp.Position) or "none",
	hum and hum.WalkSpeed or -1,
	lighting.ClockTime,
	lighting.Brightness,
	lighting.FogEnd
)
"""

LEAVE_PATH = r"""
local pause = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Pause")
if not pause then
	return "NO_PAUSE"
end
local leave = pause:FindFirstChild("Leave", true)
if not (leave and leave:IsA("GuiObject")) then
	return "NO_LEAVE"
end
local p, s = leave.AbsolutePosition, leave.AbsoluteSize
return string.format("%.0f,%.0f", p.X + s.X * 0.5, p.Y + s.Y * 0.5)
"""

DEPLOY_XY = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
local deploy = gui and gui:FindFirstChild("Btn_DEPLOY", true)
if not (deploy and deploy:IsA("GuiObject")) then
	return "NO_DEPLOY"
end
local p, s = deploy.AbsolutePosition, deploy.AbsoluteSize
return string.format("%.0f,%.0f", p.X + s.X * 0.5, p.Y + s.Y * 0.5)
"""

FRAME = r"""
local stats = game:GetService("Stats")
local ok, value = pcall(function()
	return stats.FrameTime
end)
return if ok then string.format("%.2f", value * 1000) else "na"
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
    dest.parent.mkdir(parents=True, exist_ok=True)
    for item in result.get("content") or []:
        if isinstance(item, dict) and item.get("type") == "image" and item.get("data"):
            dest.write_bytes(base64.b64decode(item["data"]))
            return f"saved {dest.name} ({dest.stat().st_size} bytes)"
    return f"no image for {dest.name}"


def resize(width: int, height: int) -> None:
    ps = rf"""
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WinSize {{
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
}}
"@
$p = Get-Process RobloxStudioBeta | Select-Object -First 1
[WinSize]::MoveWindow($p.MainWindowHandle, 0, 20, {width}, {height}, $true) | Out-Null
"""
    subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True)


def click_path(mcp: ReviewMcp, studio_id: str, path: str) -> str:
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "instance_path": path, "mouse_button": "left"}],
        },
    )


def click_xy(mcp: ReviewMcp, studio_id: str, xy: str) -> str:
    x_str, y_str = xy.split(",")
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [
                {
                    "action": "mouseButtonClick",
                    "x": float(x_str),
                    "y": float(y_str),
                    "mouse_button": "left",
                }
            ],
        },
    )


def key(mcp: ReviewMcp, studio_id: str, code: str, action: str = "keyPress") -> str:
    return mcp.call(
        "user_keyboard_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": action, "key_code": code}],
        },
    )


def shot(mcp: ReviewMcp, studio_id: str, capture_id: str, dest: Path) -> str:
    raw = mcp.call_raw(
        "screen_capture",
        {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": capture_id},
    )
    return save_capture(raw, dest)


def main() -> int:
    lines: list[str] = []
    frame_i = 0

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    def grab(mcp: ReviewMcp, studio_id: str) -> None:
        nonlocal frame_i
        dest = FRAMES / f"f{frame_i:03d}.png"
        shot(mcp, studio_id, f"r01_walk_{frame_i:03d}", dest)
        frame_i += 1

    mcp = ReviewMcp(MCP_BAT)
    started = False
    sid = ""
    try:
        if FRAMES.exists():
            for old in FRAMES.glob("*.png"):
                old.unlink()
        FRAMES.mkdir(parents=True, exist_ok=True)
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "RESCUE-01-work" in json.dumps(e))
        if local.get("placeId") == LIVE_PLACE:
            raise McpError("live place is open")
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        resize(1280, 752)
        time.sleep(1.0)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(14)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 900, "y": 280, "mouse_button": "left"}],
            },
        )
        time.sleep(0.4)
        log("DESKTOP=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(shot(mcp, sid, "r01_v_lobby", EVIDENCE / "05_lobby.png"))
        log("SETTINGS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(1.0)
        log(shot(mcp, sid, "r01_v_settings", EVIDENCE / "06_settings.png"))
        log("BACK=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.7)
        log("OPERATORS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators"))
        time.sleep(1.0)
        log(shot(mcp, sid, "r01_v_ops", EVIDENCE / "07_operators.png"))
        log("PLAY=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play"))
        time.sleep(0.8)
        log(shot(mcp, sid, "r01_v_play_return", EVIDENCE / "08_play_return.png"))

        log("RESIZE_NARROW")
        resize(980, 640)
        time.sleep(2.0)
        log("NARROW=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(shot(mcp, sid, "r01_v_narrow", EVIDENCE / "09_narrow_play.png"))
        log("NARROW_SETTINGS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(1.0)
        log(shot(mcp, sid, "r01_v_narrow_settings", EVIDENCE / "10_narrow_settings.png"))
        log("NARROW_BACK=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.7)
        log("NARROW_OPS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators"))
        time.sleep(1.0)
        log(shot(mcp, sid, "r01_v_narrow_ops", EVIDENCE / "11_narrow_operators.png"))
        log("NARROW_PLAY=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play"))
        time.sleep(0.8)
        log(shot(mcp, sid, "r01_v_narrow_return", EVIDENCE / "12_narrow_return.png"))

        resize(1280, 752)
        time.sleep(1.5)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 900, "y": 280, "mouse_button": "left"}],
            },
        )
        time.sleep(0.3)
        log("WALK_START")
        grab(mcp, sid)
        xy = mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": DEPLOY_XY})
        log("DEPLOY_XY=" + xy)
        log("DEPLOY=" + click_xy(mcp, sid, xy))
        time.sleep(2.0)
        grab(mcp, sid)
        time.sleep(4.0)
        grab(mcp, sid)
        log("DEPLOYED=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(shot(mcp, sid, "r01_v_harbor_fps", EVIDENCE / "13_harbor_fps.png"))
        log("VIEW=" + key(mcp, sid, "V"))
        time.sleep(0.8)
        grab(mcp, sid)
        log("TPS=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(shot(mcp, sid, "r01_v_harbor_tps", EVIDENCE / "14_harbor_tps.png"))
        log("W_DOWN=" + key(mcp, sid, "W", "keyDown"))
        for _ in range(4):
            time.sleep(0.28)
            grab(mcp, sid)
        log("W_UP=" + key(mcp, sid, "W", "keyUp"))
        time.sleep(0.4)
        grab(mcp, sid)
        log("WALKED=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log("FRAME_MS=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": FRAME}))
        log(shot(mcp, sid, "r01_v_harbor_walk", EVIDENCE / "15_harbor_walk.png"))
        log("F2=" + key(mcp, sid, "F2"))
        time.sleep(0.9)
        grab(mcp, sid)
        log(shot(mcp, sid, "r01_v_pause", EVIDENCE / "16_pause.png"))
        leave = mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": LEAVE_PATH})
        log("LEAVE_XY=" + leave)
        if "," in leave:
            log("LEAVE=" + click_xy(mcp, sid, leave))
            time.sleep(0.7)
            grab(mcp, sid)
            log(shot(mcp, sid, "r01_v_leave_confirm", EVIDENCE / "17_leave_confirm.png"))
            leave2 = mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": LEAVE_PATH})
            log("RETURN_XY=" + leave2)
            if "," in leave2:
                log("RETURN=" + click_xy(mcp, sid, leave2))
        time.sleep(4.0)
        grab(mcp, sid)
        time.sleep(1.0)
        grab(mcp, sid)
        log("RETURNED=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(shot(mcp, sid, "r01_v_return", EVIDENCE / "18_return_lobby.png"))
        log(f"FRAMES={frame_i}")
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        log("STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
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
