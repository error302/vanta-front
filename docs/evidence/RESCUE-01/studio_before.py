#!/usr/bin/env python3
"""Play RESCUE-01-work and capture live lobby stills. Does not save."""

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
LOG = EVIDENCE / "studio-before.log"

PROBE = r"""
local GuiService = game:GetService("GuiService")
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local cam = workspace.CurrentCamera
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if not zero then
	return "NO_ZERO"
end
local head = zero:FindFirstChild("Head", true)
local footL = zero:FindFirstChild("Foot.L", true)
local footR = zero:FindFirstChild("Foot.R", true)
local hl = zero:FindFirstChild("Hand.L", true)
local hr = zero:FindFirstChild("Hand.R", true)
local inset = GuiService:GetGuiInset()
local nav = gui and gui:FindFirstChild("Nav", true)
local topBar = gui and gui:FindFirstChild("TopBar", true)
local deploy = gui and gui:FindFirstChild("Btn_DEPLOY", true)
local briefing = gui and gui:FindFirstChild("Briefing", true)
local function screenY(world)
	local v, on = cam:WorldToViewportPoint(world)
	return v.Y, on, v.X
end
local headY, headOn, headX = screenY(head.WorldPosition)
local footLY = select(1, screenY(footL.WorldPosition))
local navBottom = -1
if nav and nav:IsA("GuiObject") then
	navBottom = nav.AbsolutePosition.Y + nav.AbsoluteSize.Y
elseif topBar and topBar:IsA("GuiObject") then
	navBottom = topBar.AbsolutePosition.Y + topBar.AbsoluteSize.Y
end
local deployBox = "none"
if deploy and deploy:IsA("GuiObject") then
	deployBox = string.format("%.0f,%.0f %.0fx%.0f", deploy.AbsolutePosition.X, deploy.AbsolutePosition.Y, deploy.AbsoluteSize.X, deploy.AbsoluteSize.Y)
end
local briefBox = "none"
if briefing and briefing:IsA("GuiObject") then
	briefBox = string.format("%.0f,%.0f %.0fx%.0f", briefing.AbsolutePosition.X, briefing.AbsolutePosition.Y, briefing.AbsoluteSize.X, briefing.AbsoluteSize.Y)
end
return string.format(
	"placeId=%s viewport=%s inset=%s headY=%.1f headX=%.1f headOn=%s navBottom=%.1f helmetGap=%.1f footLY=%.1f footL=%.3f footR=%.3f span=%.3f deploy=%s briefing=%s playback=%s gui=%s",
	tostring(game.PlaceId),
	tostring(cam.ViewportSize),
	tostring(inset),
	headY,
	headX,
	tostring(headOn),
	navBottom,
	headY - navBottom,
	footLY,
	footL.WorldPosition.Y,
	footR.WorldPosition.Y,
	(hl.WorldPosition - hr.WorldPosition).Magnitude,
	deployBox,
	briefBox,
	tostring(zero:GetAttribute("IdlePlayback")),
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
            if "RESCUE-01-work" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("RESCUE-01-work missing")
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
        time.sleep(14)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 900, "y": 280, "mouse_button": "left"}],
            },
        )
        time.sleep(0.5)
        log("DESKTOP=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "r01_before_desk"}), EVIDENCE / "00_before_lobby.png"))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": ART})
        time.sleep(0.35)
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "r01_before_art"}), EVIDENCE / "00_before_art.png"))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": UI})
        time.sleep(0.4)
        resize(980, 640)
        time.sleep(2.2)
        log("NARROW=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "r01_before_narrow"}), EVIDENCE / "00_before_narrow.png"))
        resize(1280, 752)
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
