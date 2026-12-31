#!/usr/bin/env python3
"""Save the open LOBBY-03 review place. Refuses to save any other file."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-save-lobby03.log"


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    try:
        raw = mcp.call("list_roblox_studios", {})
        log("STUDIOS=" + raw)
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "LOBBY-03" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("LOBBY-03 is not the open place")
        if local.get("mode") != "Edit":
            raise McpError("Studio is not in Edit")
        log("SAVE=" + mcp.call("save_place", {"studio_id": local["id"]}, timeout=120))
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
