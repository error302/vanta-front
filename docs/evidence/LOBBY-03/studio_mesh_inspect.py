#!/usr/bin/env python3
"""Inspect lobby MeshPart content during Play. PlaceId 0 only."""

from __future__ import annotations

import json
import sys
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
        for path in (
            "Workspace.VF_LobbyStage.CuratedHarbor.Plane",
            "Workspace.VF_LobbyStage.HumanZeroPreview",
        ):
            try:
                print("INSPECT", path)
                print(mcp.call("inspect_instance", {"studio_id": studio_id, "path": path, "datamodel_type": "Client"})[:2500])
            except McpError as error:
                print("INSPECT_ERROR", path, str(error)[:500])
        print(
            "LUAU",
            mcp.call(
                "execute_luau",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Client",
                    "code": r"""
local plane = workspace.VF_LobbyStage.CuratedHarbor:FindFirstChild("Plane", true)
local zero = workspace.VF_LobbyStage.HumanZeroPreview
local mesh = zero and zero:FindFirstChildWhichIsA("MeshPart", true)
local rows = {}
if plane then
  table.insert(rows, "plane meshId=" .. tostring(plane.MeshId) .. " tex=" .. tostring(plane.TextureID) .. " material=" .. tostring(plane.Material) .. " color=" .. tostring(plane.Color))
  local sa = plane:FindFirstChildOfClass("SurfaceAppearance")
  table.insert(rows, "planeSA=" .. tostring(sa ~= nil) .. (if sa then " color=" .. tostring(sa.ColorMap) else ""))
end
if mesh then
  table.insert(rows, "zero mesh=" .. mesh.Name .. " meshId=" .. tostring(mesh.MeshId) .. " tex=" .. tostring(mesh.TextureID) .. " material=" .. tostring(mesh.Material) .. " color=" .. tostring(mesh.Color))
  local sa = mesh:FindFirstChildOfClass("SurfaceAppearance")
  table.insert(rows, "zeroSA=" .. tostring(sa ~= nil))
end
local assets = workspace:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY") or game.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
table.insert(rows, "parkedHarbor=" .. tostring(assets ~= nil))
local human = game.ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY") or workspace:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY")
table.insert(rows, "parkedZero=" .. tostring(human ~= nil))
return table.concat(rows, "\n")
""",
                },
            ),
        )
        print("CONSOLE_TAIL")
        console = mcp.call("get_console_output", {"studio_id": studio_id})
        print(console[-2500:])
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
