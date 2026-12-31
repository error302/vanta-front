#!/usr/bin/env python3
"""Dump selected official Studio MCP tool schemas."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, StudioMcp  # noqa: E402

WANTED = {
    "insert_asset",
    "search_asset",
    "open_place",
    "save_place",
    "list_roblox_studios",
    "get_studio_state",
    "execute_luau",
    "close_place",
}


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        result = mcp.request("tools/list", {})
        tools = result.get("tools") or []
        for tool in tools:
            if tool.get("name") in WANTED:
                print(json.dumps(tool, indent=2)[:6000])
                print("---")
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
