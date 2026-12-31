#!/usr/bin/env python3
"""Inspect RESCUE-01-work Edit identity and key lobby sources. Does not save."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-inspect-edit.log"

CODE = r"""
local function srcLen(inst)
	if inst and inst:IsA("LuaSourceContainer") then
		return #inst.Source
	end
	return -1
end
local menu = game.StarterPlayer.StarterPlayerScripts.client.menu
local env = game.ReplicatedStorage.shared.Config.LobbyEnvironment
return table.concat({
	"placeId=" .. tostring(game.PlaceId),
	"name=" .. tostring(game.Name),
	"LobbyStage=" .. tostring(srcLen(menu:FindFirstChild("LobbyStage"))),
	"HumanZeroPreview=" .. tostring(srcLen(menu:FindFirstChild("HumanZeroPreview"))),
	"LobbyGallery=" .. tostring(srcLen(menu:FindFirstChild("LobbyGallery"))),
	"MenuApp=" .. tostring(srcLen(menu:FindFirstChild("MenuApp"))),
	"Screens=" .. tostring(srcLen(menu:FindFirstChild("Screens"))),
	"LobbyEnvironment=" .. tostring(srcLen(env)),
	"galleryOn=" .. tostring(string.find(env.Source, "InteriorGallery = true", 1, true) ~= nil),
	"walkModule=" .. tostring(menu:FindFirstChild("ZeroMenuWalk") ~= nil),
	"humanAssets=" .. tostring(game.ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY") ~= nil),
	"harborAssets=" .. tostring(game.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY") ~= nil),
	"hangArms=" .. tostring(string.find(menu.HumanZeroPreview.Source, "hangArms", 1, true) ~= nil),
}, "\n")
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        log("STUDIOS=" + json.dumps(found))
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "RESCUE-01-work" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("RESCUE-01-work missing")
        ident = mcp.call(
            "execute_luau",
            {"studio_id": local["id"], "datamodel_type": "Edit", "code": CODE},
        )
        log("IDENTITY=\n" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")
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
