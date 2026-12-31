#!/usr/bin/env python3
"""Measure ZERO occupancy and attempt 1344/750 captures. Local PlaceId 0 only."""

from __future__ import annotations

import base64
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp

LIVE_PLACE = 85291622942077
PLACE = ROOT / "places" / "RECOVERY-01-review.rbxl"
PLACE_STEM = "RECOVERY-01-review"
STUDIO_EXE = Path.home() / "AppData/Local/Roblox/Versions/version-f4c79f07a7ec40d0/RobloxStudioBeta.exe"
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
    dest.with_suffix(".json").write_text(json.dumps(result)[:4000], encoding="utf-8")
    return f"no image for {dest.name}"


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


OCCUPANCY = r"""
local cam = workspace.CurrentCamera
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not cam or not zero then return "MISSING" end
local cf, size = zero:GetBoundingBox()
local top = cam:WorldToViewportPoint(cf.Position + Vector3.new(0, size.Y * 0.5, 0))
local bot = cam:WorldToViewportPoint(cf.Position - Vector3.new(0, size.Y * 0.5, 0))
local height = math.abs(bot.Y - top.Y)
local view = cam.ViewportSize
return string.format(
  "viewport=%s fov=%s zeroPx=%.1f occupancy=%.3f topY=%.1f botY=%.1f",
  tostring(view), tostring(cam.FieldOfView), height, height / math.max(1, view.Y), top.Y, bot.Y
)
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        found = studios(mcp)
        log("STUDIOS=" + json.dumps(found))
        if not found:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            log("LAUNCHED_STUDIO")
            deadline = time.time() + 150
            while time.time() < deadline and not found:
                time.sleep(2)
                found = studios(mcp)
            log("STUDIOS_AFTER_LAUNCH=" + json.dumps(found))
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            if PLACE_STEM.lower() in json.dumps(entry).lower():
                local = entry
        if not local:
            raise McpError("review studio not listed")
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "code": 'return string.format("placeId=%s", tostring(game.PlaceId))',
                "datamodel_type": "Edit",
                "studio_id": studio_id,
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")

        actions = mcp.call("list_plugin_actions", {"studio_id": studio_id})
        device_rows = [row for row in actions.splitlines() if "Device" in row or "Emulat" in row]
        log("DEVICE_ACTIONS=\n" + "\n".join(device_rows))

        for item_id in ("Toggle", "ShowToolbar"):
            try:
                mcp.call(
                    "open_plugin",
                    {
                        "studio_id": studio_id,
                        "plugin_id": "DeviceEmulation",
                        "plugin_type": "Feature",
                        "item_id": item_id,
                        "open": True,
                    },
                )
                log("OPENED " + item_id)
            except Exception as error:
                log(f"OPEN_{item_id}_ERROR=" + str(error))

        guis = mcp.call("list_plugin_guis", {"studio_id": studio_id})
        log("GUIS=\n" + guis)
        (EVIDENCE / "plugin-guis-verify.json").write_text(guis, encoding="utf-8")

        dump = mcp.call(
            "execute_luau",
            {
                "code": r"""
local rows = {}
local function scan(root, label)
  if not root then table.insert(rows, label .. "=nil") return end
  for _, gui in root:GetChildren() do
    table.insert(rows, label .. " " .. gui.ClassName .. " " .. gui.Name .. " title=" .. tostring(gui.Title) .. " enabled=" .. tostring(gui.Enabled) .. " size=" .. tostring(gui.AbsoluteSize))
  end
end
pcall(function() scan(game:GetService("PluginGuiService"), "PluginGui") end)
pcall(function() scan(game:GetService("RobloxPluginGuiService"), "RobloxPluginGui") end)
return table.concat(rows, "\n")
""",
                "datamodel_type": "Edit",
                "studio_id": studio_id,
            },
        )
        log("GUI_DUMP=\n" + dump)
        (EVIDENCE / "device-gui-verify.txt").write_text(dump, encoding="utf-8")

        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(10)
        log("OCCUPANCY=" + mcp.call("execute_luau", {"code": OCCUPANCY, "datamodel_type": "Client", "studio_id": studio_id}))
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "verify_lobby"},
        )
        log(save_capture(raw, EVIDENCE / "15_verify_lobby.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        log("PLAY_STOPPED")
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
