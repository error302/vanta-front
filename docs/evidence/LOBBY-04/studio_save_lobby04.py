#!/usr/bin/env python3
"""Save the verified LOBBY-04 work session as places/LOBBY-04-review.rbxl. Refuses LOBBY-03/live."""

from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-save-lobby04.log"
WORK = ROOT / "places" / "LOBBY-04-work.rbxl"
REVIEW = ROOT / "places" / "LOBBY-04-review.rbxl"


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
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "LOBBY-04-work" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("LOBBY-04-work is not open")
        if local.get("mode") == "Play":
            log("STOP=" + mcp.call("start_stop_play", {"studio_id": local["id"], "is_start": False}, timeout=120))
        if local.get("mode") != "Edit" and "Edit" not in str(local.get("state", "")):
            raw = mcp.call("list_roblox_studios", {})
            data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
            found = data if isinstance(data, list) else data.get("studios", [])
            for entry in found:
                if "LOBBY-04-work" in json.dumps(entry):
                    local = entry
            if local.get("mode") != "Edit":
                raise McpError("Studio must be in Edit to save: " + json.dumps(local))
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": studio_id,
                "datamodel_type": "Edit",
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
            },
        )
        log("IDENTITY=" + ident)
        if "LOBBY-03" in ident and "LOBBY-04" not in ident:
            raise McpError("wrong place open")
        log("SAVE=" + mcp.call("save_place", {"studio_id": studio_id}, timeout=120))
        if not WORK.exists():
            raise McpError("work place missing after save")
        shutil.copy2(WORK, REVIEW)
        log(f"COPY={REVIEW}")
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