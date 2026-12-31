#!/usr/bin/env python3
"""Retry a usable narrow viewport via window size and Edit-mode device sim."""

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
LOG = EVIDENCE / "studio-narrow2.log"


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
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}}
"@
$p = Get-Process RobloxStudioBeta | Select-Object -First 1
[WinSize]::ShowWindow($p.MainWindowHandle, 9) | Out-Null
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
            raise McpError("studio missing")
        studio_id = local["id"]
        actions = mcp.call("list_plugin_actions", {"studio_id": studio_id})
        for line in actions.splitlines():
            if "Device" in line or "Emulat" in line:
                log("ACTION " + line)
        try:
            mcp.call(
                "open_plugin",
                {
                    "studio_id": studio_id,
                    "plugin_id": "DeviceEmulation",
                    "plugin_type": "Feature",
                    "item_id": "Toggle",
                    "data_model": "Standalone",
                    "open": True,
                },
            )
            log("EDIT_DEVICE_SIM_OPEN")
        except McpError as error:
            log("EDIT_DEVICE_SIM_ERROR=" + str(error)[:400])

        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 200, "y": 180, "mouse_button": "left"}],
            },
        )
        log("VIEW_DEFAULT=" + viewport(mcp, studio_id))
        for width, height, tag in ((1100, 700, "mid"), (980, 640, "narrowish")):
            log("RESIZE=" + resize_studio(width, height))
            time.sleep(2.0)
            mcp.call(
                "user_mouse_input",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Client",
                    "actions": [{"action": "mouseButtonClick", "x": 180, "y": 160, "mouse_button": "left"}],
                },
            )
            time.sleep(0.4)
            log(f"VIEW_{tag}=" + viewport(mcp, studio_id))
            raw = mcp.call_raw(
                "screen_capture",
                {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "narrow_" + tag},
            )
            log(save_capture(raw, EVIDENCE / f"09_narrow_{tag}.png"))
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
