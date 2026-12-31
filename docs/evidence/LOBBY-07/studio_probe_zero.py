#!/usr/bin/env python3
"""Probe live ZERO materials and current Play viewport. Does not save."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

PROBE = r"""
local cam = workspace.CurrentCamera
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview", true)
local lines = {
	"viewport=" .. tostring(cam and cam.ViewportSize),
	"zero=" .. tostring(zero ~= nil),
}
if zero then
	local n = 0
	for _, item in zero:GetDescendants() do
		if item:IsA("MeshPart") and item.Transparency < 0.95 then
			n += 1
			if n <= 12 then
				local sa = item:FindFirstChildOfClass("SurfaceAppearance")
				table.insert(lines, string.format(
					"mesh=%s color=%s mat=%s refl=%.2f sa=%s",
					item.Name,
					tostring(item.Color),
					tostring(item.Material),
					item.Reflectance,
					sa and (sa.ColorMap .. "/" .. tostring(sa.AlphaMode)) or "none"
				))
			end
		end
	end
	table.insert(lines, "meshCount=" .. tostring(n))
end
return table.concat(lines, " | ")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if e.get("placeId") != 85291622942077)
        if local.get("mode") != "Play":
            raise McpError("Play is not running")
        print(mcp.call("execute_luau", {"studio_id": local["id"], "datamodel_type": "Client", "code": PROBE}))
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
