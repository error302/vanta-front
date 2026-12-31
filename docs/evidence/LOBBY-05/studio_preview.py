#!/usr/bin/env python3
"""Play LOBBY-05-work after the focus/lighting pass. Does not save."""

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
local cam = workspace.CurrentCamera
local selected = game:GetService("GuiService").SelectedObject
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
return string.format(
	"viewport=%s selected=%s focusRing=%s destHint=%s",
	tostring(cam.ViewportSize),
	selected and selected.Name or "nil",
	tostring(gui and gui:GetAttribute("VFFocusRing")),
	tostring(gui ~= nil and gui.Enabled)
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


def click_path(mcp: ReviewMcp, studio_id: str, path: str) -> str:
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "instance_path": path, "mouse_button": "left"}],
        },
    )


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
        local = next(e for e in found if "LOBBY-05-work" in json.dumps(e))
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
        time.sleep(0.4)
        log("DESKTOP=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_lobby"}), EVIDENCE / f"{PREFIX}_lobby.png"))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": ART})
        time.sleep(0.35)
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_art"}), EVIDENCE / f"{PREFIX}_art.png"))
        mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": UI})
        time.sleep(0.4)
        log("SETTINGS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(0.9)
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_settings"}), EVIDENCE / f"{PREFIX}_settings.png"))
        log("BACK=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.8)
        log("AFTER_BACK=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_back"}), EVIDENCE / f"{PREFIX}_back_focus.png"))
        log("OPERATORS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators"))
        time.sleep(0.9)
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_ops"}), EVIDENCE / f"{PREFIX}_operators.png"))
        log("OPS_BACK=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.OperatorsFrame.PageHeader.Back"))
        time.sleep(0.8)
        log("AFTER_OPS_BACK=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_ops_back"}), EVIDENCE / f"{PREFIX}_ops_back.png"))
        time.sleep(0.8)
        resize(980, 640)
        time.sleep(2.0)
        log("NARROW=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_narrow"}), EVIDENCE / f"{PREFIX}_narrow.png"))
        log("NARROW_SETTINGS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(0.9)
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_narrow_settings"}), EVIDENCE / f"{PREFIX}_narrow_settings.png"))
        log("NARROW_BACK=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.8)
        log("NARROW_AFTER_BACK=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(save_capture(mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": "l05_narrow_back"}), EVIDENCE / f"{PREFIX}_narrow_back.png"))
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
