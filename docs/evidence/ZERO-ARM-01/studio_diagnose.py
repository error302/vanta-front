#!/usr/bin/env python3
"""Diagnose ZERO rest vs idle vs hangArms from front/profile/rear. Does not save."""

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
LOG = EVIDENCE / "studio-diagnose.log"

SETUP = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local player = game.Players.LocalPlayer
local gui = player and player.PlayerGui:FindFirstChild("VF_Menu")
if gui then
	gui.Enabled = false
end
if not zero then
	return "NO_ZERO"
end
local existing = workspace:FindFirstChild("ZERO_ARM_01_DIAG")
if existing then
	existing:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "ZERO_ARM_01_DIAG"
folder.Parent = workspace
local clone = zero:Clone()
clone.Name = "DiagZero"
clone.Parent = folder
zero.Parent = nil
for _, item in clone:GetDescendants() do
	if item:IsA("BasePart") then
		item.Anchored = true
		item.CanCollide = false
	end
end
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 35
local RunService = game:GetService("RunService")
if _G.ZERO_ARM_01_CAM then
	_G.ZERO_ARM_01_CAM:Disconnect()
end
_G.ZERO_ARM_01_POSE = clone:GetPivot()
_G.ZERO_ARM_01_VIEW = "front"
_G.ZERO_ARM_01_CAM = RunService.RenderStepped:Connect(function()
	local pivot = clone:GetPivot()
	local look = pivot.Position + Vector3.new(0, 2.8, 0)
	local view = _G.ZERO_ARM_01_VIEW
	local offset
	if view == "front" then
		offset = pivot.LookVector * 9.2 + Vector3.new(0, 0.15, 0)
	elseif view == "rear" then
		offset = -pivot.LookVector * 9.2 + Vector3.new(0, 0.15, 0)
	elseif view == "left" then
		offset = -pivot.RightVector * 9.2 + Vector3.new(0, 0.15, 0)
	else
		offset = pivot.RightVector * 9.2 + Vector3.new(0, 0.15, 0)
	end
	cam.CFrame = CFrame.lookAt(look + offset, look)
end)
return "setup ok bones=" .. tostring(#clone:GetDescendants())
"""

POSE = r"""
local folder = workspace:FindFirstChild("ZERO_ARM_01_DIAG")
local clone = folder and folder:FindFirstChild("DiagZero")
if not clone then
	return "NO_CLONE"
end
local mode = "%MODE%"
local idle = require(game.Players.LocalPlayer.PlayerScripts.client.menu.ZeroMenuIdle)
if mode == "rest" then
	for _, item in clone:GetDescendants() do
		if item:IsA("Bone") then
			item.Transform = CFrame.identity
		end
	end
elseif mode == "idle" then
	idle.apply(clone, 0, false)
elseif mode == "hang" then
	idle.apply(clone, 0, false)
	local leftArm = clone:FindFirstChild("UpperArm.L", true)
	local rightArm = clone:FindFirstChild("UpperArm.R", true)
	if leftArm and leftArm:IsA("Bone") then
		leftArm.Transform = leftArm.Transform * CFrame.Angles(0, 0, math.rad(-28))
	end
	if rightArm and rightArm:IsA("Bone") then
		rightArm.Transform = rightArm.Transform * CFrame.Angles(0, 0, math.rad(28))
	end
end
_G.ZERO_ARM_01_VIEW = "%VIEW%"
local hl = clone:FindFirstChild("Hand.L", true)
local hr = clone:FindFirstChild("Hand.R", true)
local pelvis = clone:FindFirstChild("Pelvis", true)
local ual = clone:FindFirstChild("UpperArm.L", true)
local uar = clone:FindFirstChild("UpperArm.R", true)
local function wp(b)
	return b and b.WorldPosition or Vector3.zero
end
local left, right, pel = wp(hl), wp(hr), wp(pelvis)
local span = (left - right).Magnitude
local torsoGapL = math.abs(left.X - pel.X)
local torsoGapR = math.abs(right.X - pel.X)
return string.format(
	"mode=%s view=%s span=%.3f HandL=%.3f,%.3f,%.3f HandR=%.3f,%.3f,%.3f pelvis=%.3f,%.3f,%.3f gapL=%.3f gapR=%.3f UAL=%s UAR=%s",
	mode,
	"%VIEW%",
	span,
	left.X, left.Y, left.Z,
	right.X, right.Y, right.Z,
	pel.X, pel.Y, pel.Z,
	torsoGapL, torsoGapR,
	tostring(ual and ual.Transform),
	tostring(uar and uar.Transform)
)
"""

LIVE_PROBE = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not zero then
	return "NO_ZERO"
end
local hl = zero:FindFirstChild("Hand.L", true)
local hr = zero:FindFirstChild("Hand.R", true)
local pelvis = zero:FindFirstChild("Pelvis", true)
local ual = zero:FindFirstChild("UpperArm.L", true)
local uar = zero:FindFirstChild("UpperArm.R", true)
local left, right, pel = hl.WorldPosition, hr.WorldPosition, pelvis.WorldPosition
return string.format(
	"live span=%.3f HandL=%.3f,%.3f,%.3f HandR=%.3f,%.3f,%.3f pelvis=%.3f,%.3f,%.3f UAL=%s UAR=%s cam=%s fov=%s viewport=%s",
	(left - right).Magnitude,
	left.X, left.Y, left.Z,
	right.X, right.Y, right.Z,
	pel.X, pel.Y, pel.Z,
	tostring(ual.Transform),
	tostring(uar.Transform),
	tostring(workspace.CurrentCamera.CFrame),
	tostring(workspace.CurrentCamera.FieldOfView),
	tostring(workspace.CurrentCamera.ViewportSize)
)
"""

CLEANUP = r"""
if _G.ZERO_ARM_01_CAM then
	_G.ZERO_ARM_01_CAM:Disconnect()
	_G.ZERO_ARM_01_CAM = nil
end
local folder = workspace:FindFirstChild("ZERO_ARM_01_DIAG")
if folder then
	folder:Destroy()
end
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if gui then
	gui.Enabled = true
end
return "cleaned"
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
        resize(1280, 752)
        time.sleep(1.0)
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
        log("LIVE=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": LIVE_PROBE}))
        shot = mcp.call_raw(
            "screen_capture",
            {"studio_id": sid, "datamodel_type": "Client", "capture_id": "za_live_lobby"},
        )
        log(save_capture(shot, EVIDENCE / "00_live_lobby.png"))
        log("SETUP=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": SETUP}))
        time.sleep(0.4)
        for mode in ("rest", "idle", "hang"):
            for view in ("front", "left", "rear"):
                code = POSE.replace("%MODE%", mode).replace("%VIEW%", view)
                log(mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": code}))
                time.sleep(0.35)
                dest = EVIDENCE / f"diag_{mode}_{view}.png"
                shot = mcp.call_raw(
                    "screen_capture",
                    {"studio_id": sid, "datamodel_type": "Client", "capture_id": f"za_{mode}_{view}"},
                )
                log(save_capture(shot, dest))
        log("CLEANUP=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": CLEANUP}))
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        log("STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        if started and sid:
            try:
                mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": CLEANUP})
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
