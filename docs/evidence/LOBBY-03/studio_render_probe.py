#!/usr/bin/env python3
"""Probe whether harbor meshes project into the Play camera. PlaceId 0 only."""

from __future__ import annotations

import base64
import json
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


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


PROBE = r"""
local cam = workspace.CurrentCamera
local rows = {}
table.insert(rows, "streaming=" .. tostring(workspace.StreamingEnabled))
table.insert(rows, "camParent=" .. tostring(cam and cam.Parent) .. " near=" .. tostring(cam and cam.NearPlaneZ))
local stage = workspace:FindFirstChild("VF_LobbyStage")
local harbor = stage and stage:FindFirstChild("CuratedHarbor")
if harbor then
  for _, item in harbor:GetDescendants() do
    if item:IsA("MeshPart") then
      local screen, onScreen = cam:WorldToViewportPoint(item.Position)
      table.insert(rows, string.format("%s on=%s screen=%.1f,%.1f,%.1f tex=%s ltm=%.2f collide=%s", item.Name, tostring(onScreen), screen.X, screen.Y, screen.Z, item.TextureID, item.LocalTransparencyModifier, tostring(item.CanCollide)))
    end
  end
end
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if zero then
  for _, item in zero:GetDescendants() do
    if item:IsA("MeshPart") then
      local screen, onScreen = cam:WorldToViewportPoint(item.Position)
      table.insert(rows, string.format("ZERO %s on=%s screen=%.1f,%.1f,%.1f tex=%s trans=%.2f ltm=%.2f", item.Name, tostring(onScreen), screen.X, screen.Y, screen.Z, item.TextureID, item.Transparency, item.LocalTransparencyModifier))
    end
  end
end
local sky = game.Lighting:FindFirstChildOfClass("Sky")
table.insert(rows, "sky=" .. tostring(sky ~= nil))
local atmosphere = game.Lighting:FindFirstChildOfClass("Atmosphere")
table.insert(rows, "atmosphere=" .. tostring(atmosphere ~= nil) .. (if atmosphere then " density=" .. tostring(atmosphere.Density) else ""))
return table.concat(rows, "\n")
"""


def main() -> int:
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
        print(mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        try:
            print("PLUGIN_GUIS=" + mcp.call("list_plugin_guis", {"studio_id": studio_id})[:2000])
        except McpError as error:
            print("PLUGIN_GUIS_ERROR=" + str(error)[:400])
        try:
            print("ACTIONS=" + mcp.call("list_plugin_actions", {"studio_id": studio_id})[:2000])
        except McpError as error:
            print("ACTIONS_ERROR=" + str(error)[:400])
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
