#!/usr/bin/env python3
"""Probe LOBBY-06 layout boxes on desktop and narrow Play. Does not save."""

from __future__ import annotations

import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

PROBE = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
local root = gui and gui.Root
local content = root and root.Content
local cam = workspace.CurrentCamera
local function box(inst)
	if not inst then
		return "nil"
	end
	return string.format("%s@%s", tostring(inst.AbsoluteSize), tostring(inst.AbsolutePosition))
end
local briefing = content and content:FindFirstChild("Briefing")
local squad = briefing and briefing:FindFirstChild("Squad")
local objective
if briefing then
	for _, child in briefing:GetChildren() do
		if child:IsA("TextLabel") and string.find(child.Text, "OBJECTIVE", 1, true) then
			objective = child
			break
		end
	end
end
local credit = root and root:FindFirstChild("StudioCredit")
local ops = content and content:FindFirstChild("OperatorsFrame", true)
local roster = content and content:FindFirstChild("Roster", true)
local grid = content and content:FindFirstChild("OperatorGrid", true)
return table.concat({
	"viewport=" .. tostring(cam.ViewportSize),
	"root=" .. box(root),
	"content=" .. box(content),
	"briefing=" .. box(briefing),
	"squad=" .. box(squad),
	"objective=" .. box(objective),
	"credit=" .. box(credit),
	"ops=" .. box(ops),
	"roster=" .. box(roster),
	"grid=" .. box(grid),
}, " | ")
"""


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


def click_path(mcp: StudioMcp, studio_id: str, path: str) -> str:
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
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
        local = next(e for e in found if "LOBBY-06-work" in json.dumps(e))
        if local.get("placeId") == 85291622942077:
            raise McpError("live place is open")
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        resize(1280, 752)
        time.sleep(1.0)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        print("DESKTOP_PLAY=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators")
        time.sleep(0.8)
        print("DESKTOP_OPS=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play")
        time.sleep(0.6)
        resize(980, 640)
        time.sleep(2.0)
        print("NARROW_PLAY=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators")
        time.sleep(0.8)
        print("NARROW_OPS=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        resize(1280, 752)
    except Exception as error:
        print("ERROR=" + str(error))
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            except Exception:
                pass
        mcp.close()
        return 1
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
