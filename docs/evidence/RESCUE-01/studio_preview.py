#!/usr/bin/env python3
"""Play RESCUE-01-work after the framing pass and capture lobby stills. Does not save."""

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
LOG = EVIDENCE / "studio-preview.log"
PREFIX = sys.argv[1] if len(sys.argv) > 1 else "01"

PROBE = r"""
local GuiService = game:GetService("GuiService")
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local cam = workspace.CurrentCamera
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if not zero then
	return "NO_ZERO"
end
local function partTop(part)
	local maxY = -math.huge
	local sx, sy, sz = part.Size.X * 0.5, part.Size.Y * 0.5, part.Size.Z * 0.5
	for _, ox in { -sx, sx } do
		for _, oy in { -sy, sy } do
			for _, oz in { -sz, sz } do
				maxY = math.max(maxY, part.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz)).Y)
			end
		end
	end
	return maxY
end
local helmetY = -math.huge
local soleY = math.huge
for _, item in zero:GetDescendants() do
	if item:IsA("MeshPart") and item.Transparency < 0.95 then
		helmetY = math.max(helmetY, partTop(item))
		local minY = math.huge
		local sx, sy, sz = item.Size.X * 0.5, item.Size.Y * 0.5, item.Size.Z * 0.5
		for _, ox in { -sx, sx } do
			for _, oy in { -sy, sy } do
				for _, oz in { -sz, sz } do
					minY = math.min(minY, item.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz)).Y)
				end
			end
		end
		soleY = math.min(soleY, minY)
	end
end
local head = zero:FindFirstChild("Head", true)
local footL = zero:FindFirstChild("Foot.L", true)
local footR = zero:FindFirstChild("Foot.R", true)
local hl = zero:FindFirstChild("Hand.L", true)
local hr = zero:FindFirstChild("Hand.R", true)
local helmetScreen = cam:WorldToViewportPoint(Vector3.new(head.WorldPosition.X, helmetY, head.WorldPosition.Z))
local soleScreen = cam:WorldToViewportPoint(Vector3.new(footL.WorldPosition.X, soleY, footL.WorldPosition.Z))
local nav = gui and gui:FindFirstChild("Nav", true)
local topBar = gui and gui:FindFirstChild("TopBar", true)
local deploy = gui and gui:FindFirstChild("Btn_DEPLOY", true)
local briefing = gui and gui:FindFirstChild("Briefing", true)
local navBottom = -1
if nav and nav:IsA("GuiObject") and nav.Visible then
	navBottom = math.max(navBottom, nav.AbsolutePosition.Y + nav.AbsoluteSize.Y)
end
if topBar and topBar:IsA("GuiObject") then
	navBottom = math.max(navBottom, topBar.AbsolutePosition.Y + topBar.AbsoluteSize.Y)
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
	"placeId=%s viewport=%s helmetY=%.3f helmetScreenY=%.1f navBottom=%.1f helmetGap=%.1f soleY=%.3f soleScreenY=%.1f footL=%.3f footR=%.3f span=%.3f deploy=%s briefing=%s playback=%s fov=%.1f",
	tostring(game.PlaceId),
	tostring(cam.ViewportSize),
	helmetY,
	helmetScreen.Y,
	navBottom,
	helmetScreen.Y - navBottom,
	soleY,
	soleScreen.Y,
	footL.WorldPosition.Y,
	footR.WorldPosition.Y,
	(hl.WorldPosition - hr.WorldPosition).Magnitude,
	deployBox,
	briefBox,
	tostring(zero:GetAttribute("IdlePlayback")),
	cam.FieldOfView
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
        local = next(e for e in found if "RESCUE-01-work" in json.dumps(e))
        if local.get("placeId") == LIVE_PLACE:
            raise McpError("live place is open")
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
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "r01_desk"}), EVIDENCE / f"{PREFIX}_lobby.png"))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": ART})
        time.sleep(0.35)
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "r01_art"}), EVIDENCE / f"{PREFIX}_art.png"))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": UI})
        time.sleep(0.4)
        resize(980, 640)
        time.sleep(2.2)
        log("NARROW=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "r01_narrow"}), EVIDENCE / f"{PREFIX}_narrow.png"))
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
