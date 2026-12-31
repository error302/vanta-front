#!/usr/bin/env python3
"""Compare ZERO MeshPart orientation to model pivot. Does not save."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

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
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        print(
            mcp.call(
                "execute_luau",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Client",
                    "code": r"""
local zero = workspace.VF_LobbyStage.HumanZeroPreview
local rows = { "pivot=" .. tostring(zero:GetPivot()) }
for _, item in zero:GetDescendants() do
  if item:IsA("MeshPart") then
    table.insert(rows, item.Name .. " look=" .. tostring(item.CFrame.LookVector) .. " pos=" .. tostring(item.Position))
  end
end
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
