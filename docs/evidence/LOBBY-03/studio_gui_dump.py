#!/usr/bin/env python3
"""Dump lobby GUI/harbor state and capture the Studio window. PlaceId 0 only."""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-gui-dump.log"


class ReviewMcp(StudioMcp):
    pass


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


PROBE = r"""
local rows = {}
local cam = workspace.CurrentCamera
table.insert(rows, "viewport=" .. tostring(cam and cam.ViewportSize))
local lighting = game:GetService("Lighting")
table.insert(rows, "exposure=" .. tostring(lighting.ExposureCompensation) .. " brightness=" .. tostring(lighting.Brightness))
local stage = workspace:FindFirstChild("VF_LobbyStage")
local harbor = stage and stage:FindFirstChild("CuratedHarbor")
if harbor then
  for _, item in harbor:GetDescendants() do
    if item:IsA("BasePart") then
      table.insert(rows, string.format("HARBOR %s class=%s trans=%.2f size=%s pos=%s mesh=%s", item.Name, item.ClassName, item.Transparency, tostring(item.Size), tostring(item.Position), tostring(item:IsA("MeshPart") and item.MeshId or "")))
    end
  end
end
local pg = game.Players.LocalPlayer.PlayerGui
for _, gui in pg:GetChildren() do
  table.insert(rows, string.format("GUI %s enabled=%s order=%s", gui.Name, tostring(gui:IsA("LayerCollector") and gui.Enabled), tostring(gui:IsA("ScreenGui") and gui.DisplayOrder)))
  if gui:IsA("ScreenGui") then
    for _, child in gui:GetChildren() do
      if child:IsA("GuiObject") then
        table.insert(rows, string.format("  %s %s vis=%s trans=%.2f abs=%s size=%s z=%d", child.ClassName, child.Name, tostring(child.Visible), child.BackgroundTransparency, tostring(child.AbsolutePosition), tostring(child.AbsoluteSize), child.ZIndex))
      end
    end
  end
end
return table.concat(rows, "\n")
"""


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
                raise McpError("live place is open; aborting")
            if "RECOVERY-02" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("review studio not listed")
        studio_id = local["id"]
        dump = mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id})
        log(dump)
        shot = EVIDENCE / "00_studio_window.png"
        ps = rf"""
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$p = Get-Process RobloxStudioBeta | Where-Object {{ $_.MainWindowTitle -like '*RECOVERY-02*' }} | Select-Object -First 1
if (-not $p) {{ throw 'studio window not found' }}
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win {{
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  public struct RECT {{ public int Left; public int Top; public int Right; public int Bottom; }}
}}
"@
[Win]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 400
$r = New-Object Win+RECT
[Win]::GetWindowRect($p.MainWindowHandle, [ref]$r) | Out-Null
$w = $r.Right - $r.Left
$h = $r.Bottom - $r.Top
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($r.Left, $r.Top, 0, 0, (New-Object System.Drawing.Size $w, $h))
$bmp.Save('{shot.as_posix()}', [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Output ("WINDOW {0}x{1} title={2}" -f $w, $h, $p.MainWindowTitle)
"""
        result = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True)
        log("WINDOW_CAPTURE=" + (result.stdout + result.stderr).strip())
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
