#!/usr/bin/env python3
"""Dismiss the RECOVERY-02 save prompt with Don't Save. Never writes that file."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LOG = Path(__file__).resolve().parent / "studio-dont-save.log"
GUI = "rplg_sabuiltin_Dialog.rbxm_Dialog_DataModel:Standalone,_PluginId:PlaceManagement,_Category:Panels,_ItemId:SavePlaceDialog"

FIND = r"""
local names = {}
local function scan(root, label)
	if not root then
		table.insert(names, label .. "=nil")
		return
	end
	table.insert(names, label .. "=" .. root.ClassName)
	for _, child in root:GetDescendants() do
		if child:IsA("GuiObject") and (child.Name:lower():find("save") or (child:IsA("TextButton") or child:IsA("TextLabel"))) then
			local text = ""
			pcall(function()
				text = tostring(child.Text)
			end)
			table.insert(names, string.format("%s %s text=%s abs=%s size=%s", child:GetFullName(), child.ClassName, text, tostring(child.AbsolutePosition), tostring(child.AbsoluteSize)))
		end
	end
end
pcall(function()
	scan(game:GetService("RobloxPluginGuiService"), "RobloxPluginGuiService")
end)
pcall(function()
	scan(game:FindService("RobloxPluginGuiService"), "FindService")
end)
return table.concat(names, "\n")
"""


class ReviewMcp(StudioMcp):
    pass


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        studio_id = found[0]["id"]
        try:
            dump = mcp.call(
                "execute_luau",
                {"studio_id": studio_id, "datamodel_type": "Edit", "code": FIND},
            )
            log("DUMP=\n" + dump)
        except McpError as error:
            log("DUMP_ERROR=" + str(error)[:500])
        # Keyboard path: Save is focused, Tab moves to Don't Save, Enter confirms.
        log(
            "KEYS="
            + mcp.call(
                "user_keyboard_input",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Edit",
                    "actions": [
                        {"action": "keyPress", "key_code": "Tab"},
                        {"action": "wait", "wait_time_ms": 200},
                        {"action": "keyPress", "key_code": "Return"},
                    ],
                },
            )
        )
        time.sleep(2)
        log("STUDIOS=" + mcp.call("list_roblox_studios", {}))
        log("GUIS=" + mcp.call("list_plugin_guis", {"studio_id": studio_id}))
    except Exception as error:
        log("ERROR=" + str(error))
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
