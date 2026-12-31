#!/usr/bin/env python3
"""Play the LOBBY-04 work place, hide menu UI, and capture an art-only still. Does not save."""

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
LOG = EVIDENCE / "studio-art-capture.log"
DEST = EVIDENCE / "01_art_only.png"

PROBE = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local gallery = stage and stage:FindFirstChild("TerminalGallery")
local cam = workspace.CurrentCamera
local player = game.Players.LocalPlayer
local gui = player and player.PlayerGui:FindFirstChild("VF_Menu")
if gui then
	gui.Enabled = false
end
local rows = {
	"placeId=" .. tostring(game.PlaceId),
	"stage=" .. tostring(stage ~= nil),
	"gallery=" .. tostring(gallery ~= nil),
	"interior=" .. tostring(stage and stage:GetAttribute("InteriorGallery")),
	"deckY=" .. tostring(stage and stage:GetAttribute("DeckY")),
	"crane=" .. tostring(gallery and gallery:GetAttribute("CraneReused")),
	"warehouse=" .. tostring(gallery and gallery:GetAttribute("WarehouseReused")),
	"zero=" .. tostring(stage and stage:FindFirstChild("HumanZeroPreview") ~= nil),
	"fov=" .. tostring(cam and cam.FieldOfView),
	"cam=" .. tostring(cam and cam.CFrame),
	"viewport=" .. tostring(cam and cam.ViewportSize),
	"guiHidden=" .. tostring(gui and not gui.Enabled),
}
local curated = stage and stage:FindFirstChild("CuratedHarbor")
if curated then
	local crane = curated:FindFirstChild("Cube.001_Material.001_0", true)
	local warehouse = curated:FindFirstChild("Cube.001_Industrial_0", true)
	if crane and crane:IsA("BasePart") then
		table.insert(rows, "cranePos=" .. tostring(crane.Position) .. " size=" .. tostring(crane.Size) .. " trans=" .. tostring(crane.Transparency))
	end
	if warehouse and warehouse:IsA("BasePart") then
		table.insert(rows, "warehousePos=" .. tostring(warehouse.Position) .. " size=" .. tostring(warehouse.Size))
	end
end
return table.concat(rows, "\n")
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


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    started = False
    studio_id = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "LOBBY-04-work" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("LOBBY-04-work studio missing: " + raw)
        studio_id = local["id"]
        import subprocess

        ps = r"""
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WinSize {{
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
}}
"@
$p = Get-Process RobloxStudioBeta | Select-Object -First 1
[WinSize]::MoveWindow($p.MainWindowHandle, 0, 20, 1280, 752, $true) | Out-Null
"""
        subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True)
        time.sleep(1.2)
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 436, "y": 203, "mouse_button": "left"}],
            },
        )
        time.sleep(0.5)
        log("PROBE=\n" + mcp.call("execute_luau", {"studio_id": studio_id, "datamodel_type": "Client", "code": PROBE}))
        time.sleep(0.4)
        shot = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "lobby04_art_only"},
        )
        log(save_capture(shot, DEST))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        started = False
        log("STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        if started and studio_id:
            try:
                mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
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
