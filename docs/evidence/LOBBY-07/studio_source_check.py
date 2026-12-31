#!/usr/bin/env python3
"""Confirm the open work place still has LOBBY-06 menu source. Read-only."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "LOBBY-07-work" in json.dumps(e))
        if local.get("placeId") == 85291622942077:
            raise McpError("live place is open")
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": local["id"],
                "datamodel_type": "Edit",
                "code": (
                    'local theme = game.ReplicatedStorage.shared.Config.MenuTheme.Source\n'
                    'local screens = game.StarterPlayer.StarterPlayerScripts.client.menu.Screens.Source\n'
                    'return string.format("placeId=%s name=%s chrome=%s play=%s", tostring(game.PlaceId), tostring(game.Name), tostring(string.find(theme, "height < 420", 1, true) ~= nil), tostring(string.find(screens, "stacked and short then 126", 1, true) ~= nil))'
                ),
            },
        )
        print("IDENTITY=" + ident)
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
