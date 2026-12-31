#!/usr/bin/env python3
"""Capture ZERO walk-in contact frames on the work place. Does not save."""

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
LOG = EVIDENCE / "studio-walk-capture.log"

HIDE = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if gui then gui.Enabled = false end
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not zero then return "NO_ZERO" end
local hl = zero:FindFirstChild("Hand.L", true)
local hr = zero:FindFirstChild("Hand.R", true)
local fl = zero:FindFirstChild("Foot.L", true)
local fr = zero:FindFirstChild("Foot.R", true)
return string.format(
	"playback=%s pivot=%s span=%.3f FootL=%.3f,%.3f,%.3f FootR=%.3f,%.3f,%.3f",
	tostring(zero:GetAttribute("IdlePlayback")),
	tostring(zero:GetPivot().Position),
	(hl.WorldPosition - hr.WorldPosition).Magnitude,
	fl.WorldPosition.X, fl.WorldPosition.Y, fl.WorldPosition.Z,
	fr.WorldPosition.X, fr.WorldPosition.Y, fr.WorldPosition.Z
)
"""

SHOW = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if gui then gui.Enabled = true end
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
        local = next(e for e in found if "ZERO-ARM-01-work" in json.dumps(e))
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
                "code": 'return string.format("placeId=%s name=%s walk=%s", tostring(game.PlaceId), tostring(game.Name), tostring(game.StarterPlayer.StarterPlayerScripts.client.menu:FindFirstChild("ZeroMenuWalk") ~= nil))',
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")
        resize(1280, 752)
        time.sleep(1.0)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        ready_code = r"""
local pg = game.Players.LocalPlayer.PlayerGui
local startup = pg:FindFirstChild("VF_Startup")
local menu = pg:FindFirstChild("VF_Menu")
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
return string.format(
	"startup=%s menu=%s zero=%s playback=%s",
	tostring(startup ~= nil),
	tostring(menu and menu.Enabled),
	tostring(zero ~= nil),
	tostring(zero and zero:GetAttribute("IdlePlayback"))
)
"""
        deadline = time.time() + 22
        ready = False
        while time.time() < deadline:
            try:
                probe = mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": ready_code})
                log("WAIT=" + probe)
                if "startup=false" in probe and "zero=true" in probe:
                    ready = True
                    break
            except Exception as error:
                log("WAIT_ERR=" + str(error))
            time.sleep(0.35)
        if not ready:
            raise McpError("lobby never became visible")
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 900, "y": 280, "mouse_button": "left"}],
            },
        )
        time.sleep(0.3)
        mcp.call(
            "execute_luau",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "code": 'local z=workspace.VF_LobbyStage:FindFirstChild("HumanZeroPreview"); if z then z:SetAttribute("ReplayWalk", os.clock()) end; local g=game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu"); if g then g.Enabled=false end; return "replay"',
            },
        )
        time.sleep(0.15)
        log("START=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": HIDE}))
        stamps = (0.00, 0.35, 0.70, 1.05, 1.40, 1.75, 2.10, 2.45, 2.80, 3.40)
        t0 = time.time()
        for index, stamp in enumerate(stamps):
            wait = stamp - (time.time() - t0)
            if wait > 0:
                time.sleep(wait)
            log(f"T{stamp:.2f}=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": HIDE}))
            dest = EVIDENCE / f"walk_{index:02d}_{stamp:.2f}.png"
            log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": f"walk_{index}"}), dest))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": SHOW})
        time.sleep(0.4)
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "walk_settled"}), EVIDENCE / "07_settled_lobby.png"))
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
