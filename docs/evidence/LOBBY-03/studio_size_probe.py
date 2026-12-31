#!/usr/bin/env python3
"""Probe PLAY/OPERATORS sizes at desktop and 573-wide. Does not save."""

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
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-size-probe.log"

PROBE = r"""
local player = game.Players.LocalPlayer
local gui = player.PlayerGui:FindFirstChild("VF_Menu")
local root = gui and gui:FindFirstChild("Root")
local content = root and root:FindFirstChild("Content")
local cam = workspace.CurrentCamera
local inset = game:GetService("GuiService"):GetGuiInset()
local function sz(inst)
	if inst and inst:IsA("GuiObject") then
		return string.format("%.0fx%.0f abs=%.0f,%.0f", inst.AbsoluteSize.X, inst.AbsoluteSize.Y, inst.AbsolutePosition.X, inst.AbsolutePosition.Y)
	end
	return "nil"
end
local briefing = content and content:FindFirstChild("Briefing")
local kit = content and content:FindFirstChild("EquippedKit")
local deploy = content and content:FindFirstChild("Btn_DEPLOY")
local ops = content and content:FindFirstChild("OperatorsFrame")
local header = ops and ops:FindFirstChild("PageHeader")
local scroll = ops and ops:FindFirstChild("OperatorsBodyScroll")
local body = scroll and scroll:FindFirstChild("OperatorsBody")
local roster = body and body:FindFirstChild("Roster")
local bio = roster and roster:FindFirstChild("Bio")
local equip = bio and bio:FindFirstChild("Equip")
return table.concat({
	"viewport=" .. tostring(cam and cam.ViewportSize),
	"inset=" .. tostring(inset),
	"root=" .. sz(root),
	"content=" .. sz(content),
	"briefing=" .. sz(briefing),
	"kit=" .. sz(kit),
	"deploy=" .. sz(deploy),
	"ops=" .. sz(ops),
	"header=" .. sz(header),
	"scroll=" .. sz(scroll),
	"body=" .. sz(body),
	"roster=" .. sz(roster),
	"bio=" .. sz(bio),
	"equip=" .. sz(equip),
	"canvas=" .. tostring(scroll and scroll.CanvasSize),
}, "\n")
"""


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request("tools/call", {"name": name, "arguments": arguments}, timeout=timeout)
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:1500]}")
        return result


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
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        found = studios(mcp)
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "RECOVERY-02" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("studio missing: " + json.dumps(found))
        studio_id = local["id"]
        log("RESTORE=" + resize_studio(1280, 752))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        log("DESKTOP_PLAY\n" + mcp.call("execute_luau", {"studio_id": studio_id, "datamodel_type": "Client", "code": PROBE}))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "instance_path": "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators", "mouse_button": "left"}],
            },
        )
        time.sleep(1.0)
        log("DESKTOP_OPS\n" + mcp.call("execute_luau", {"studio_id": studio_id, "datamodel_type": "Client", "code": PROBE}))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "instance_path": "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play", "mouse_button": "left"}],
            },
        )
        time.sleep(0.6)
        log("RESIZE=" + resize_studio(980, 640))
        time.sleep(2.0)
        log("NARROW_PLAY\n" + mcp.call("execute_luau", {"studio_id": studio_id, "datamodel_type": "Client", "code": PROBE}))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "instance_path": "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators", "mouse_button": "left"}],
            },
        )
        time.sleep(1.0)
        log("NARROW_OPS\n" + mcp.call("execute_luau", {"studio_id": studio_id, "datamodel_type": "Client", "code": PROBE}))
        log("RESTORE=" + resize_studio(1280, 752))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        log("STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
