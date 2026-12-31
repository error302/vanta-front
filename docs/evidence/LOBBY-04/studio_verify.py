#!/usr/bin/env python3
"""Desktop and narrow menu captures for LOBBY-04. Does not save."""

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
LOG = EVIDENCE / "studio-verify.log"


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


def viewport(mcp: ReviewMcp, studio_id: str) -> str:
    return mcp.call(
        "execute_luau",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "code": "return tostring(workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize)",
        },
    )


def focus(mcp: ReviewMcp, studio_id: str) -> None:
    size = viewport(mcp, studio_id)
    width, height = 873.0, 484.0
    try:
        parts = size.replace(" ", "").split(",")
        width, height = float(parts[0]), float(parts[1])
    except (TypeError, ValueError, IndexError):
        pass
    mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [
                {
                    "action": "mouseButtonClick",
                    "x": int(width * 0.62),
                    "y": int(height * (0.50 if height < 400 else 0.42)),
                    "mouse_button": "left",
                }
            ],
        },
    )


def click(mcp: ReviewMcp, studio_id: str, path: str) -> str:
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "instance_path": path, "mouse_button": "left"}],
        },
    )


def shot(mcp: ReviewMcp, studio_id: str, capture_id: str, dest: Path) -> str:
    focus(mcp, studio_id)
    time.sleep(0.3)
    raw = mcp.call_raw(
        "screen_capture",
        {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": capture_id},
    )
    return save_capture(raw, dest)


def mouse_state(mcp: ReviewMcp, studio_id: str) -> str:
    return mcp.call(
        "execute_luau",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "code": """
local uis = game:GetService("UserInputService")
return string.format("mouseBehavior=%s mouseIcon=%s destHint=%s", tostring(uis.MouseBehavior), tostring(uis.MouseIconEnabled), tostring(game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu") ~= nil))
""",
        },
    )


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    started = False
    studio_id = ""
    try:
        found = studios(mcp)
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "LOBBY-04-work" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("LOBBY-04-work studio missing")
        studio_id = local["id"]
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        log("DESKTOP_VIEW=" + viewport(mcp, studio_id))
        log("MOUSE=" + mouse_state(mcp, studio_id))
        log(shot(mcp, studio_id, "lobby04_desk_play", EVIDENCE / "03_lobby.png"))
        log(click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(1.0)
        log(shot(mcp, studio_id, "lobby04_desk_settings", EVIDENCE / "04_settings.png"))
        log(click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.7)
        log(click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators"))
        time.sleep(1.0)
        log(shot(mcp, studio_id, "lobby04_desk_ops", EVIDENCE / "05_operators.png"))
        log(click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play"))
        time.sleep(0.7)
        log(shot(mcp, studio_id, "lobby04_desk_play_return", EVIDENCE / "06_play_return.png"))

        log("RESIZE=" + resize_studio(980, 640))
        time.sleep(2.0)
        log("NARROW_VIEW=" + viewport(mcp, studio_id))
        log(shot(mcp, studio_id, "lobby04_narrow_play", EVIDENCE / "07_narrow_play.png"))
        log(click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(1.0)
        log(shot(mcp, studio_id, "lobby04_narrow_settings", EVIDENCE / "08_narrow_settings.png"))
        log(click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.7)
        log(click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators"))
        time.sleep(1.0)
        log(shot(mcp, studio_id, "lobby04_narrow_ops", EVIDENCE / "09_narrow_operators.png"))
        log(click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play"))
        time.sleep(0.7)
        log(shot(mcp, studio_id, "lobby04_narrow_return", EVIDENCE / "10_narrow_return.png"))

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
