#!/usr/bin/env python3
"""Probe ZERO bones, harbor bounds, and device emulator. PlaceId 0 only."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        studios = data if isinstance(data, list) else data.get("studios", [])
        print("STUDIOS", json.dumps(studios))
        if not studios:
            raise McpError("no studio")
        if any(s.get("placeId") == LIVE_PLACE for s in studios):
            raise McpError("live place open")
        studio_id = studios[0]["id"]
        print(
            mcp.call(
                "execute_luau",
                {
                    "code": 'return string.format("placeId=%s", tostring(game.PlaceId))',
                    "datamodel_type": "Edit",
                    "studio_id": studio_id,
                },
            )
        )
        guis = mcp.call("list_plugin_guis", {"studio_id": studio_id})
        Path(__file__).with_name("plugin-guis.txt").write_text(guis, encoding="utf-8")
        print("GUIS_SAVED", len(guis))
        print(
            mcp.call(
                "execute_luau",
                {
                    "code": r"""
local assets = game.ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY")
local zero = assets and assets:FindFirstChild("HumanZero")
local harborAssets = game.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
local harbor = harborAssets and harborAssets:FindFirstChild("CuratedHarborLobby")
local lines = {}
if zero then
  local cf, size = zero:GetBoundingBox()
  table.insert(lines, "zeroSize=" .. tostring(size))
  for _, item in zero:GetDescendants() do
    if item:IsA("Bone") then
      local t = item.Transform
      local rx, ry, rz = t:ToOrientation()
      table.insert(lines, string.format("bone %s pos=%s ori=%.2f,%.2f,%.2f", item.Name, tostring(item.Position), math.deg(rx), math.deg(ry), math.deg(rz)))
    end
  end
else
  table.insert(lines, "NO_ZERO")
end
if harbor then
  local cf, size = harbor:GetBoundingBox()
  table.insert(lines, "harborSize=" .. tostring(size) .. " pos=" .. tostring(cf.Position))
else
  table.insert(lines, "NO_HARBOR")
end
return table.concat(lines, "\n")
""",
                    "datamodel_type": "Edit",
                    "studio_id": studio_id,
                },
            )
        )
        return 0
    except Exception as error:
        print("ERROR", error)
        return 1
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
