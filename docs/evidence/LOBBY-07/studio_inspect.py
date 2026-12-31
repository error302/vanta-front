#!/usr/bin/env python3
"""List Studio instances and report the open place. Does not save."""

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
        raw = mcp.call("list_roblox_studios", {})
        print("STUDIOS=" + raw)
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        if not found:
            return 1
        sid = found[0]["id"]
        mode = found[0].get("mode")
        dm = "Client" if mode == "Play" else "Edit"
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": sid,
                "datamodel_type": dm,
                "code": 'return string.format("placeId=%s name=%s mode=%s", tostring(game.PlaceId), tostring(game.Name), tostring(game:GetService("RunService"):IsRunning()))',
            },
        )
        print("IDENTITY=" + ident)
        tools = mcp.request("tools/list", {})
        names = []
        for tool in tools.get("tools") or []:
            if isinstance(tool, dict) and tool.get("name"):
                names.append(tool["name"])
        print("TOOLS=" + ",".join(names))
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
