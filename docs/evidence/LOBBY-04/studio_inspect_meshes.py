#!/usr/bin/env python3
"""Inspect imported curated harbor mesh parts. Does not save."""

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
	return "missing source"
end
for _, item in source:GetDescendants() do
	if item:IsA("BasePart") then
		local tex = ""
		if item:IsA("MeshPart") then
			tex = tostring(item.TextureID)
		end
		local appear = item:FindFirstChildOfClass("SurfaceAppearance")
		table.insert(rows, string.format(
			"%s class=%s size=%s pos=%s mat=%s color=%s trans=%.2f tex=%s appear=%s",
			item.Name,
			item.ClassName,
			tostring(item.Size),
			tostring(item.Position),
			tostring(item.Material),
			tostring(item.Color),
			item.Transparency,
			tex,
			tostring(appear ~= nil)
		))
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
