#!/usr/bin/env python3
"""Probe camera, materials and failed content on the local after-review place."""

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
    if isinstance(data, list):
        return data
    return data.get("studios", [])


PROBE = r"""
local cam = workspace.CurrentCamera
local stage = workspace.VF_LobbyStage
local human = stage:FindFirstChild("HumanZeroPreview")
local curated = stage:FindFirstChild("CuratedHarbor")
local lines = {
  "placeId=" .. tostring(game.PlaceId),
  "viewport=" .. tostring(cam.ViewportSize),
  "camCF=" .. tostring(cam.CFrame),
  "camFOV=" .. tostring(cam.FieldOfView),
  "camType=" .. tostring(cam.CameraType),
}
if human then
  local cf, size = human:GetBoundingBox()
  table.insert(lines, "humanCF=" .. tostring(cf) .. " size=" .. tostring(size))
  for _, item in human:GetDescendants() do
    if item:IsA("MeshPart") then
      local sa = item:FindFirstChildOfClass("SurfaceAppearance")
      table.insert(lines, string.format(
        "HUMAN_MESH %s mesh=%s tex=%s color=%s trans=%.2f saColor=%s saNormal=%s",
        item.Name, item.MeshId, item.TextureID, tostring(item.Color), item.Transparency,
        sa and tostring(sa.ColorMap) or "none",
        sa and tostring(sa.NormalMap) or "none"
      ))
    end
  end
end
if curated then
  local cf, size = curated:GetBoundingBox()
  table.insert(lines, "curatedCF=" .. tostring(cf) .. " size=" .. tostring(size))
  for _, item in curated:GetDescendants() do
    if item:IsA("MeshPart") then
      local sa = item:FindFirstChildOfClass("SurfaceAppearance")
      table.insert(lines, string.format(
        "HARBOR_MESH %s mesh=%s tex=%s trans=%.2f saColor=%s",
        item:GetFullName(), item.MeshId, item.TextureID, item.Transparency,
        sa and tostring(sa.ColorMap) or "none"
      ))
    end
  end
end
return table.concat(lines, "\n")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        entries = studios(mcp)
        local = None
        for entry in entries:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place open")
            if "ART-INTEGRATE-01-after-review" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError(f"after-review studio not listed: {entries}")
        studio_id = local["id"]
        state = mcp.call("get_studio_state", {"studio_id": studio_id})
        print("STATE=" + state)
        if "Play" not in state and '"mode": "Play"' not in state and "Play" not in json.dumps(local):
            mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
            import time
            time.sleep(10)
        dump = mcp.call(
            "execute_luau",
            {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id, "timeout": 60},
        )
        Path(__file__).resolve().parent.joinpath("play_probe.txt").write_text(dump, encoding="utf-8")
        print(dump)
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
