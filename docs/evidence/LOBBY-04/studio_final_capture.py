#!/usr/bin/env python3
"""Recapture desktop PLAY, OPERATORS, narrow PLAY, and art-only still. Does not save."""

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


def shot(mcp: ReviewMcp, sid: str, cid: str, dest: Path) -> str:
    raw = mcp.call_raw("screen_capture", {"studio_id": sid, "datamodel_type": "Client", "capture_id": cid})
    return save_capture(raw, dest)


def click(mcp: ReviewMcp, sid: str, path: str) -> None:
    mcp.call(
        "user_mouse_input",
        {
            "studio_id": sid,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "instance_path": path, "mouse_button": "left"}],
        },
    )


def main() -> int:
    mcp = ReviewMcp(MCP_BAT)
    started = False
    sid = ""
    lines: list[str] = []
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "LOBBY-04-work" in json.dumps(e))
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        resize(1280, 752)
        time.sleep(1.2)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        mcp.call(
            "execute_luau",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "code": "local g=game.Players.LocalPlayer.PlayerGui:FindFirstChild('VF_Menu'); if g then g.Enabled=false end return tostring(workspace.CurrentCamera.ViewportSize)",
            },
        )
        time.sleep(0.3)
        lines.append(shot(mcp, sid, "l4_art", EVIDENCE / "01_art_only.png"))
        mcp.call(
            "execute_luau",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "code": "local g=game.Players.LocalPlayer.PlayerGui:FindFirstChild('VF_Menu'); if g then g.Enabled=true end",
            },
        )
        time.sleep(0.4)
        lines.append(shot(mcp, sid, "l4_play", EVIDENCE / "03_lobby.png"))
        click(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators")
        time.sleep(1.0)
        lines.append(shot(mcp, sid, "l4_ops", EVIDENCE / "05_operators.png"))
        click(mcp, sid, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play")
        time.sleep(0.7)
        resize(980, 640)
        time.sleep(2.0)
        lines.append(shot(mcp, sid, "l4_narrow", EVIDENCE / "07_narrow_play.png"))
        resize(1280, 752)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        print("\n".join(lines))
        return 0
    except Exception as error:
        print("ERROR=" + str(error))
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            except Exception:
                pass
        mcp.close()
        return 1
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())