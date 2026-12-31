#!/usr/bin/env python3
"""Inspect imported crane/warehouse mesh ids. Does not save or play."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

CODE = r"""
local assets = game.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
	or workspace:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
local source = assets and assets:FindFirstChild("CuratedHarborLobby")
local rows = {}
if not source then
	return "missing"
end
for _, name in { "Cube.001_Material.001_0", "Cube.001_Industrial_0", "Object_0.001" } do
	local part = source:FindFirstChild(name, true)
	if part and part:IsA("MeshPart") then
		table.insert(rows, string.format("%s mesh=%s tex=%s size=%s", name, part.MeshId, part.TextureID, tostring(part.Size)))
		local appear = part:FindFirstChildOfClass("SurfaceAppearance")
		if appear then
			table.insert(rows, string.format("  appear color=%s metal=%s normal=%s rough=%s", tostring(appear.ColorMap), tostring(appear.MetalnessMap), tostring(appear.NormalMap), tostring(appear.RoughnessMap)))
		end
	else
		table.insert(rows, name .. " missing")
	end
end
return table.concat(rows, "\n")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        sid = found[0]["id"]
        print(mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Edit", "code": CODE}))
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
