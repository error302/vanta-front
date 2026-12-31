#!/usr/bin/env python3
"""Find Don't Save on the open Studio prompt. Does not click or save."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, StudioMcp  # noqa: E402

CODE = r"""
local out = {}
local function add(s)
	table.insert(out, s)
end
local ok, svc = pcall(function()
	return game:GetService("RobloxPluginGuiService")
end)
add("getservice=" .. tostring(ok) .. " " .. tostring(svc))
if ok and svc then
	for _, child in svc:GetDescendants() do
		if child:IsA("GuiObject") then
			local text = ""
			pcall(function()
				text = tostring(child.Text)
			end)
			if text ~= "" or string.find(string.lower(child.Name), "save") then
				add(
					child:GetFullName()
						.. " "
						.. child.ClassName
						.. " text="
						.. text
						.. " abs="
						.. tostring(child.AbsolutePosition)
						.. " size="
						.. tostring(child.AbsoluteSize)
				)
			end
		end
	end
end
return table.concat(out, "\n")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        print(raw)
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        sid = found[0]["id"]
        try:
            print(mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Edit", "code": CODE}))
        except Exception as error:
            print("ERR", error)
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
