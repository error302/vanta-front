#!/usr/bin/env python3
"""Deploy from RESCUE-01-work lobby and capture harbor exploration. Does not save."""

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
LOG = EVIDENCE / "studio-before-harbor.log"

WAIT = r"""
local player = game.Players.LocalPlayer
local gui = player.PlayerGui:FindFirstChild("VF_Menu")
local stage = workspace:FindFirstChild("VF_LobbyStage")
return string.format(
	"menu=%s stage=%s deployed=%s",
	tostring(gui ~= nil and gui.Enabled),
	tostring(stage ~= nil),
	tostring(player:GetAttribute("VFDeployed"))
)
"""

FIND_DEPLOY = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
local deploy = gui and gui:FindFirstChild("Btn_DEPLOY", true)
if not (deploy and deploy:IsA("GuiObject")) then
	return "NO_DEPLOY"
end
local p, s = deploy.AbsolutePosition, deploy.AbsoluteSize
return string.format("%.0f,%.0f", p.X + s.X * 0.5, p.Y + s.Y * 0.5)
"""

PROBE = r"""
local player = game.Players.LocalPlayer
local cam = workspace.CurrentCamera
local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
return string.format(
	"deployed=%s menu=%s fov=%.1f cam=%s pos=%s speed=%.2f viewport=%s",
	tostring(player:GetAttribute("VFDeployed")),
	tostring(player.PlayerGui:FindFirstChild("VF_Menu") and player.PlayerGui.VF_Menu.Enabled),
	cam.FieldOfView,
	tostring(cam.CameraType),
	hrp and tostring(hrp.Position) or "none",
	hum and hum.WalkSpeed or -1,
	tostring(cam.ViewportSize)
)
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


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    started = False
    sid = ""
    try:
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
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(14)
        for _ in range(8):
            wait = mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": WAIT})
            log("WAIT=" + wait)
            if "menu=true" in wait:
                break
            time.sleep(1)
        xy = mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": FIND_DEPLOY})
        log("DEPLOY_XY=" + xy)
        x_str, y_str = xy.split(",")
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": sid,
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
        time.sleep(6)
        log("HARBOR=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "r01_before_harbor"}), EVIDENCE / "00_before_harbor.png"))
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "actions": [{"action": "keyDown", "key_code": "W"}],
            },
        )
        time.sleep(1.2)
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "actions": [{"action": "keyUp", "key_code": "W"}],
            },
        )
        time.sleep(0.3)
        log("WALK=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "r01_before_walk"}), EVIDENCE / "00_before_harbor_walk.png"))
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
