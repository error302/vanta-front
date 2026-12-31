#!/usr/bin/env python3
"""Play a LOBBY-06 place and capture menu pages. Does not save."""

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
PREFIX = sys.argv[1] if len(sys.argv) > 1 else "00_before"
PLACE_TOKEN = sys.argv[2] if len(sys.argv) > 2 else "LOBBY-06-work"
LOG = EVIDENCE / f"studio-{PREFIX}.log"

PROBE = r"""
local cam = workspace.CurrentCamera
return string.format("viewport=%s", tostring(cam.ViewportSize))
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


def capture(mcp: ReviewMcp, studio_id: str, name: str) -> str:
    return save_capture(
        mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": name}),
        EVIDENCE / f"{PREFIX}_{name}.png",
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
        local = next(e for e in found if PLACE_TOKEN in json.dumps(e))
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
        log(capture(mcp, sid, "play"))
        for dest, nav in (
            ("loadout", "Nav_loadout"),
            ("operators", "Nav_operators"),
            ("challenges", "Nav_challenges"),
            ("store", "Nav_store"),
            ("settings", "Nav_settings"),
        ):
            log(dest.upper() + "=" + click_path(mcp, sid, f"LocalPlayer.PlayerGui.VF_Menu.Root.Nav.{nav}"))
            time.sleep(0.9)
            log(capture(mcp, sid, dest))
        career = mcp.call(
            "execute_luau",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "code": r"""
local badge = game.Players.LocalPlayer.PlayerGui.VF_Menu.Root.TopBar:FindFirstChild("RankBadge", true)
return badge and badge:GetFullName() or "missing"
""",
            },
        )
        log("CAREER_PATH=" + career)
        if "missing" not in career:
            log("CAREER=" + click_path(mcp, sid, "LocalPlayer.PlayerGui." + career.split("PlayerGui.", 1)[-1] if "PlayerGui." in career else career))
            time.sleep(0.9)
            log(capture(mcp, sid, "career"))
        log("PLAYBACK=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play"))
        time.sleep(0.7)
        resize(980, 640)
        time.sleep(2.0)
        log("NARROW=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        log(capture(mcp, sid, "narrow_play"))
        log("NARROW_SETTINGS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(0.9)
        log(capture(mcp, sid, "narrow_settings"))
        log("NARROW_BACK=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.7)
        log("NARROW_OPERATORS=" + click_path(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators"))
        time.sleep(0.9)
        log(capture(mcp, sid, "narrow_operators"))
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
