#!/usr/bin/env python3
"""Probe live ZERO yaw versus visible facing. Does not save."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp, strip_read_prefix  # noqa: E402

LIVE_PLACE = 85291622942077


def studios(mcp: StudioMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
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
        src = strip_read_prefix(
            mcp.call(
                "script_read",
                {
                    "studio_id": studio_id,
                    "target_file": "game.StarterPlayer.StarterPlayerScripts.client.menu.HumanZeroPreview",
                    "datamodel_type": "Edit",
                },
            )
        )
        for line in src.splitlines():
            if "plant(model" in line or "0.38" in line or "math.pi" in line:
                print("SRC", line)
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        print(
            mcp.call(
                "execute_luau",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Client",
                    "code": r"""
local stage = workspace.VF_LobbyStage
local rows = {}
for _, child in stage:GetChildren() do
  if string.find(child.Name, "Zero") or string.find(child.Name, "Preview") then
    table.insert(rows, child.Name .. " " .. child.ClassName)
  end
end
local zero = stage:FindFirstChild("HumanZeroPreview")
table.insert(rows, "pivotLook=" .. tostring(zero:GetPivot().LookVector))
local head = zero:FindFirstChild("Head", true)
if head then
  table.insert(rows, "head=" .. head.ClassName .. " cf=" .. tostring(head.WorldCFrame or head.CFrame))
end
local cam = workspace.CurrentCamera
table.insert(rows, "camPos=" .. tostring(cam.CFrame.Position) .. " camLook=" .. tostring(cam.CFrame.LookVector))
return table.concat(rows, "\n")
""",
                },
            )
        )
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
