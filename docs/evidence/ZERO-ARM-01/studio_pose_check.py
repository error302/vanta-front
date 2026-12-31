#!/usr/bin/env python3
"""Play ZERO-ARM-01 work after pose fix and capture lobby plus full-body views. Does not save."""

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
LOG = EVIDENCE / "studio-pose-check.log"

PROBE = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local cam = workspace.CurrentCamera
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if not zero then
	return "NO_ZERO"
end
local hl = zero:FindFirstChild("Hand.L", true)
local hr = zero:FindFirstChild("Hand.R", true)
local pelvis = zero:FindFirstChild("Pelvis", true)
local head = zero:FindFirstChild("Head", true)
local footL = zero:FindFirstChild("Foot.L", true)
local footR = zero:FindFirstChild("Foot.R", true)
local left, right, pel = hl.WorldPosition, hr.WorldPosition, pelvis.WorldPosition
local src = game.StarterPlayer.StarterPlayerScripts.client.menu.HumanZeroPreview.Source
return string.format(
	"placeId=%s hangArms=%s span=%.3f HandL=%.3f,%.3f,%.3f HandR=%.3f,%.3f,%.3f pelvisY=%.3f headY=%.3f footL=%.3f footR=%.3f deck=%s cam=%s fov=%s viewport=%s gui=%s",
	tostring(game.PlaceId),
	tostring(string.find(src, "hangArms", 1, true) ~= nil),
	(left - right).Magnitude,
	left.X, left.Y, left.Z,
	right.X, right.Y, right.Z,
	pel.Y,
	head.WorldPosition.Y,
	footL.WorldPosition.Y,
	footR.WorldPosition.Y,
	tostring(stage:GetAttribute("DeckY")),
	tostring(cam.CFrame),
	tostring(cam.FieldOfView),
	tostring(cam.ViewportSize),
	tostring(gui and gui.Enabled)
)
"""

ART = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if gui then
	gui.Enabled = false
end
return "art"
"""

UI = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if gui then
	gui.Enabled = true
end
return "ui"
"""

TURN = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local cam = workspace.CurrentCamera
if not zero then
	return "NO_ZERO"
end
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if gui then
	gui.Enabled = false
end
local view = "%VIEW%"
local pivot = zero:GetPivot()
	local look = pivot.Position + Vector3.new(0, 2.55, 0)
	local offset
	if view == "front" then
		offset = pivot.LookVector * 11.6
	elseif view == "rear" then
		offset = -pivot.LookVector * 11.6
	else
		offset = pivot.RightVector * 11.6
	end
if _G.ZERO_ARM_01_CAM then
	_G.ZERO_ARM_01_CAM:Disconnect()
end
cam.CameraType = Enum.CameraType.Scriptable
_G.ZERO_ARM_01_CAM = game:GetService("RunService").RenderStepped:Connect(function()
	local p = zero:GetPivot()
	local target = p.Position + Vector3.new(0, 2.55, 0)
	local off
	if view == "front" then
		off = p.LookVector * 11.6
	elseif view == "rear" then
		off = -p.LookVector * 11.6
	else
		off = p.RightVector * 11.6
	end
	cam.CFrame = CFrame.lookAt(target + off, target)
end)
return "view=" .. view
"""

RESTORE_CAM = r"""
if _G.ZERO_ARM_01_CAM then
	_G.ZERO_ARM_01_CAM:Disconnect()
	_G.ZERO_ARM_01_CAM = nil
end
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if gui then
	gui.Enabled = true
end
return "restored"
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
        log("STUDIOS=" + json.dumps(found))
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "ZERO-ARM-01-work" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("ZERO-ARM-01-work missing: " + raw)
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": sid,
                "datamodel_type": "Edit",
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")
        resize(1280, 752)
        time.sleep(1.0)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 900, "y": 280, "mouse_button": "left"}],
            },
        )
        time.sleep(0.4)
        log("DESKTOP=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "za_desk"}), EVIDENCE / "01_lobby.png"))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": ART})
        time.sleep(0.3)
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "za_art"}), EVIDENCE / "02_art_only.png"))
        for view, name in (("front", "03_front.png"), ("side", "04_side.png"), ("rear", "05_rear.png")):
            mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": TURN.replace("%VIEW%", view)})
            time.sleep(0.35)
            log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "za_" + view}), EVIDENCE / name))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": RESTORE_CAM})
        time.sleep(0.6)
        resize(980, 640)
        time.sleep(2.0)
        log("NARROW=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "za_narrow"}), EVIDENCE / "06_narrow_play.png"))
        resize(1280, 752)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        log("STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        if started and sid:
            try:
                mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": RESTORE_CAM})
            except Exception:
                pass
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
