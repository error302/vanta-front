#!/usr/bin/env python3
"""Probe narrow PLAY briefing size and Screens source. Does not save."""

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

EDIT = r"""
local src = game.StarterPlayer.StarterPlayerScripts.client.menu.Screens.Source
local i = string.find(src, "briefingW", 1, true)
return string.sub(src, i, i + 280)
"""

PLAY = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
local briefing = gui and gui:FindFirstChild("Briefing", true)
local deploy = gui and gui:FindFirstChild("Btn_DEPLOY", true)
local content = gui and gui:FindFirstChild("Root")
local cam = workspace.CurrentCamera
local rows = {
	"viewport=" .. tostring(cam.ViewportSize),
	"briefing=" .. tostring(briefing and briefing.AbsoluteSize),
	"briefingPos=" .. tostring(briefing and briefing.AbsolutePosition),
	"deploy=" .. tostring(deploy and deploy.AbsoluteSize),
	"deployPos=" .. tostring(deploy and deploy.AbsolutePosition),
}
local src = game.Players.LocalPlayer.PlayerScripts.client.menu.Screens.Source
table.insert(rows, "hasLeftBrief=" .. tostring(string.find(src, "hero face stays in the right band", 1, true) ~= nil))
return table.concat(rows, "\n")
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


def main() -> int:
    lines = []
    mcp = StudioMcp(MCP_BAT)
    started = False
    sid = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "ZERO-ARM-01-work" in json.dumps(e))
        if local.get("placeId") == LIVE_PLACE:
            raise McpError("live place is open")
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        lines.append("EDIT=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Edit", "code": EDIT}))
        resize(980, 640)
        time.sleep(1)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        lines.append("PLAY=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PLAY}))
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        print("\n".join(lines))
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return 0
    except Exception as error:
        lines.append("ERROR=" + str(error))
        print("\n".join(lines))
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            except Exception:
                pass
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
