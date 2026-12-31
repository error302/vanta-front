#!/usr/bin/env python3
"""Probe 573-wide PLAY chrome after the compact layout fix. Does not save."""

from __future__ import annotations

import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-narrow-probe.log"

PROBE = r"""
local player = game.Players.LocalPlayer
local gui = player.PlayerGui:FindFirstChild("VF_Menu")
local root = gui and gui:FindFirstChild("Root")
local content = root and root:FindFirstChild("Content")
local cam = workspace.CurrentCamera
local inset = game:GetService("GuiService"):GetGuiInset()
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local function box(inst)
	if inst and inst:IsA("GuiObject") then
		return string.format("abs=%.0f,%.0f size=%.0fx%.0f vis=%s", inst.AbsolutePosition.X, inst.AbsolutePosition.Y, inst.AbsoluteSize.X, inst.AbsoluteSize.Y, tostring(inst.Visible))
	end
	return "nil"
end
local briefing = content and content:FindFirstChild("Briefing")
local kit = content and content:FindFirstChild("EquippedKit")
local deploy = content and content:FindFirstChild("Btn_DEPLOY")
local squad = briefing and briefing:FindFirstChild("Squad")
local rows = {
	"viewport=" .. tostring(cam and cam.ViewportSize),
	"inset=" .. tostring(inset),
	"content=" .. box(content),
	"briefing=" .. box(briefing),
	"squad=" .. box(squad),
	"kit=" .. box(kit),
	"deploy=" .. box(deploy),
	"squadExpanded=" .. tostring(squad and squad:FindFirstChildWhichIsA("TextLabel") and ""),
}
if cam and zero then
	local highest, lowest = -math.huge, math.huge
	local hy, ly = 0, 0
	for _, item in zero:GetDescendants() do
		if item:IsA("MeshPart") and item.Transparency < 0.95 then
			local sx, sy, sz = item.Size.X * 0.5, item.Size.Y * 0.5, item.Size.Z * 0.5
			for _, ox in { -sx, sx } do
				for _, oy in { -sy, sy } do
					for _, oz in { -sz, sz } do
						local world = item.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz))
						local screen = cam:WorldToViewportPoint(world)
						if world.Y > highest then
							highest = world.Y
							hy = screen.Y
						end
						if world.Y < lowest then
							lowest = world.Y
							ly = screen.Y
						end
					end
				end
			end
		end
	end
	table.insert(rows, string.format("helmY=%.1f soleY=%.1f heightPx=%.1f", hy, ly, ly - hy))
end
return table.concat(rows, "\n")
"""


class ReviewMcp(StudioMcp):
    pass


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


def resize_studio(width: int, height: int) -> str:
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
Write-Output ("resized {width}x{height}")
"""
    result = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True)
    return (result.stdout + result.stderr).strip()


def main() -> int:
    mcp = ReviewMcp(MCP_BAT)
    lines = []
    try:
        found = studios(mcp)
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "RECOVERY-02" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("studio missing")
        studio_id = local["id"]
        resize_studio(980, 640)
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        lines.append(mcp.call("execute_luau", {"studio_id": studio_id, "datamodel_type": "Client", "code": PROBE}))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        resize_studio(1280, 752)
        lines.append("STOPPED_NO_SAVE")
    except Exception as error:
        lines.append("ERROR=" + str(error))
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        print("\n".join(lines))
        return 1
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    print("\n".join(lines))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
