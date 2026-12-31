#!/usr/bin/env python3
"""List official Studio MCP tools. Does not open a place."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, StudioMcp  # noqa: E402


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        result = mcp.request("tools/list", {})
        tools = result.get("tools") or result.get("result", {}).get("tools") or []
        if not tools and isinstance(result, dict):
            print(json.dumps(result)[:4000])
            return 1
        for tool in tools:
            name = tool.get("name", "")
            desc = (tool.get("description") or "").replace("\n", " ")[:160]
            print(f"{name}\t{desc}")
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
