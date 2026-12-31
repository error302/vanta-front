#!/usr/bin/env python3
"""Open the LOBBY-03 review copy. Does not open the live place."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-open-lobby03.log"
LOBBY = ROOT / "places" / "LOBBY-03-review.rbxl"


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        log("STUDIOS=" + raw)
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        if not found:
            raise McpError("studio missing")
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
        studio_id = found[0]["id"]
        log(
            "OPEN="
            + mcp.call(
                "open_place",
                {"studio_id": studio_id, "file_path": str(LOBBY)},
                timeout=180,
            )
        )
        time.sleep(5)
        raw = mcp.call("list_roblox_studios", {})
        log("STUDIOS_AFTER=" + raw)
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        studio_id = found[0]["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": studio_id,
                "datamodel_type": "Edit",
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
            },
        )
        log("IDENTITY=" + ident)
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
