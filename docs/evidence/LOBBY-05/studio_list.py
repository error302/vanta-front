#!/usr/bin/env python3
"""List open Studio places. Never opens live."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, StudioMcp  # noqa: E402

mcp = StudioMcp(MCP_BAT)
print(mcp.call("list_roblox_studios", {}))
mcp.close()
