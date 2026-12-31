#!/usr/bin/env python3
"""Inspect inserted approved models in the local PlaceId 0 review place."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
EVIDENCE = Path(__file__).resolve().parent


def studios(mcp: StudioMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    if isinstance(data, list):
        return data
    return data.get("studios", [])


INSPECT = r"""
local function dump(root, limit)
  local lines = {}
  local count = 0
  local function walk(inst, depth)
    if count >= limit then
      return
    end
    count += 1
    local extra = ""
    if inst:IsA("MeshPart") then
      extra = string.format(" mesh=%s tex=%s size=%s", inst.MeshId, inst.TextureID, tostring(inst.Size))
    elseif inst:IsA("Animation") then
      extra = " anim=" .. tostring(inst.AnimationId)
    elseif inst:IsA("SurfaceAppearance") then
      extra = string.format(" color=%s normal=%s", tostring(inst.ColorMap), tostring(inst.NormalMap))
    elseif inst:IsA("Bone") then
      extra = " bone"
    end
    table.insert(lines, string.rep(".", depth) .. inst.ClassName .. " " .. inst.Name .. extra)
    for _, child in inst:GetChildren() do
      walk(child, depth + 1)
    end
  end
  walk(root, 0)
  return table.concat(lines, "\n")
end

local harbor = game.ReplicatedStorage.VF_CuratedHarborAssets_DEV_ONLY.CuratedHarborLobby
local zero = game.ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY.HumanZero
local anims = {}
for _, item in zero:GetDescendants() do
  if item:IsA("Animation") or item:IsA("AnimationController") or item:IsA("Animator") or item:IsA("Humanoid") then
    table.insert(anims, item.ClassName .. ":" .. item.Name .. ":" .. item:GetFullName())
  end
end
local hcf, hsize = harbor:GetBoundingBox()
local zcf, zsize = zero:GetBoundingBox()
return table.concat({
  "PLACE=" .. tostring(game.PlaceId),
  "HARBOR_SIZE=" .. tostring(hsize),
  "HARBOR_POS=" .. tostring(hcf.Position),
  "ZERO_SIZE=" .. tostring(zsize),
  "ZERO_POS=" .. tostring(zcf.Position),
  "ZERO_PRIMARY=" .. tostring(zero.PrimaryPart),
  "ZERO_ANIM=" .. table.concat(anims, " | "),
  "HARBOR_TREE",
  dump(harbor, 80),
  "ZERO_TREE",
  dump(zero, 120),
}, "\n")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        entries = studios(mcp)
        local = None
        for entry in entries:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; abort")
            blob = json.dumps(entry)
            if "ART-INTEGRATE-01-review" in blob:
                local = entry
        if not local:
            raise McpError(f"review studio not found: {entries}")
        studio_id = local["id"]
        identity = mcp.call(
            "execute_luau",
            {
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
                "datamodel_type": "Edit",
                "studio_id": studio_id,
            },
        )
        print("IDENTITY=" + identity)
        if "placeId=0" not in identity:
            raise McpError("PlaceId is not 0")
        dump = mcp.call(
            "execute_luau",
            {"code": INSPECT, "datamodel_type": "Edit", "studio_id": studio_id, "timeout": 60},
        )
        (EVIDENCE / "inserted_tree.txt").write_text(dump, encoding="utf-8")
        print(dump)
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
