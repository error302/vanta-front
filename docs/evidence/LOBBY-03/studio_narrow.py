#!/usr/bin/env python3
"""Capture desktop PLAY/SETTINGS and attempt a narrow viewport. Does not save."""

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
LOG = EVIDENCE / "studio-narrow.log"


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


def focus(mcp: ReviewMcp, studio_id: str) -> None:
    mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "x": 200, "y": 180, "mouse_button": "left"}],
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


PROBE = r"""
local cam = workspace.CurrentCamera
local gui = game.Players.LocalPlayer.PlayerGui.VF_Menu
local root = gui.Root
local topBar = root.TopBar
local nav = root.Nav
local inset = game:GetService("GuiService"):GetGuiInset()
local user = game:GetService("UserInputService")
local zero = workspace.VF_LobbyStage:FindFirstChild("HumanZeroPreview")
local navBottom = math.max(topBar.AbsolutePosition.Y + topBar.AbsoluteSize.Y, nav.AbsolutePosition.Y + nav.AbsoluteSize.Y) + inset.Y
local highest = -math.huge
local hy = 0
if zero then
  for _, item in zero:GetDescendants() do
    if item:IsA("MeshPart") and item.Transparency < 0.95 then
      local sx, sy, sz = item.Size.X * 0.5, item.Size.Y * 0.5, item.Size.Z * 0.5
      for _, ox in { -sx, sx } do
        for _, oy in { -sy, sy } do
          for _, oz in { -sz, sz } do
            local world = item.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz))
            if world.Y > highest then
              highest = world.Y
              hy = cam:WorldToViewportPoint(world).Y
            end
          end
        end
      end
    end
  end
end
local back = root:FindFirstChild("Back", true)
return string.format(
  "viewport=%s inset=%s navBottom=%.1f helm=%.1f gap=%.1f mouse=%s/%s back=%s safe=%s",
  tostring(cam.ViewportSize),
  tostring(inset),
  navBottom,
  hy,
  hy - navBottom,
  tostring(user.MouseIconEnabled),
  tostring(user.MouseBehavior),
  tostring(back and back.AbsoluteSize),
  tostring(root.AbsoluteSize)
)
"""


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
$p = Get-Process RobloxStudioBeta | Where-Object {{ $_.MainWindowTitle -like '*RECOVERY-02*' -or $_.MainWindowTitle -like '*LOBBY-03*' }} | Select-Object -First 1
if (-not $p) {{ throw 'studio window missing' }}
[WinSize]::ShowWindow($p.MainWindowHandle, 9) | Out-Null
[WinSize]::MoveWindow($p.MainWindowHandle, 0, 20, {width}, {height}, $true) | Out-Null
Write-Output ("resized {width}x{height}")
"""
    result = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True)
    return (result.stdout + result.stderr).strip()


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
            if "RECOVERY-02" in json.dumps(entry) or "LOBBY-03" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("studio missing")
        studio_id = local["id"]
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        focus(mcp, studio_id)
        time.sleep(0.4)
        log("DESKTOP=" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        raw = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "desk_play"})
        log(save_capture(raw, EVIDENCE / "01_lobby.png"))
        log("SETTINGS=" + click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(1.0)
        raw = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "desk_settings"})
        log(save_capture(raw, EVIDENCE / "03_settings.png"))
        log("BACK=" + click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.8)
        log("OPERATORS=" + click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators"))
        time.sleep(1.0)
        raw = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "desk_ops"})
        log(save_capture(raw, EVIDENCE / "02_operators.png"))
        log("PLAY=" + click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play"))
        time.sleep(0.8)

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
            log("DEVICE_SIM_TOGGLED")
        except McpError as error:
            log("DEVICE_SIM_ERROR=" + str(error)[:300])

        log("RESIZE=" + resize_studio(780, 520))
        time.sleep(2.0)
        focus(mcp, studio_id)
        time.sleep(0.5)
        log("NARROW=" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        raw = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "narrow_play"})
        log(save_capture(raw, EVIDENCE / "09_narrow_lobby.png"))
        log("NARROW_SETTINGS=" + click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings"))
        time.sleep(1.0)
        log("NARROW_SETTINGS_PROBE=" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "narrow_settings"},
        )
        log(save_capture(raw, EVIDENCE / "10_narrow_settings.png"))
        log("NARROW_BACK=" + click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.7)
        log("NARROW_OPS=" + click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators"))
        time.sleep(1.0)
        raw = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "narrow_ops"})
        log(save_capture(raw, EVIDENCE / "11_narrow_operators.png"))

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
