#!/usr/bin/env python3
from __future__ import annotations
import json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, StudioMcp
mcp = StudioMcp(MCP_BAT)
try:
    result = mcp.request("tools/list", {})
    for tool in result.get("tools") or []:
        if tool.get("name") in {"user_mouse_input", "capture_plugin_gui"}:
            print(json.dumps(tool, indent=2)[:4000])
            print("---")
finally:
    mcp.close()
