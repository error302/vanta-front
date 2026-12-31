#!/usr/bin/env python3
"""Remove the unused walk module from the ZERO-ARM-01 work place. Does not save."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077

CODE = r"""
local menu = game.StarterPlayer.StarterPlayerScripts.client.menu
local walk = menu:FindFirstChild("ZeroMenuWalk")
if walk then
	walk:Destroy()
end
local preview = menu.HumanZeroPreview.Source
return string.format(
	"placeId=%s walkGone=%s hangArms=%s walkRequire=%s",
	tostring(game.PlaceId),
	tostring(menu:FindFirstChild("ZeroMenuWalk") == nil),
	tostring(string.find(preview, "hangArms", 1, true) ~= nil),
	tostring(string.find(preview, "ZeroMenuWalk", 1, true) ~= nil)
)
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "ZERO-ARM-01-work" in json.dumps(e))
        if local.get("placeId") == LIVE_PLACE:
            raise McpError("live place is open")
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": local["id"], "is_start": False}, timeout=120)
        print(mcp.call("execute_luau", {"studio_id": local["id"], "datamodel_type": "Edit", "code": CODE}))
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
