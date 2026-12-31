#!/usr/bin/env python3
"""Save LOBBY-05 work as places/LOBBY-05-review.rbxl. Refuses preserved places and live."""

from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-save-review.log"
WORK = ROOT / "places" / "LOBBY-05-work.rbxl"
REVIEW = ROOT / "places" / "LOBBY-05-review.rbxl"
PRESERVED = (
    ROOT / "places" / "RESCUE-01-review.rbxl",
    ROOT / "places" / "LOBBY-04-review.rbxl",
    ROOT / "places" / "LOBBY-03-review.rbxl",
    ROOT / "places" / "ZERO-ARM-01-work.rbxl",
)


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
            blob = json.dumps(entry)
            if "RESCUE-01" in blob or "LOBBY-04" in blob or "LOBBY-03" in blob or "ZERO-ARM-01" in blob:
                raise McpError("refusing to save a preserved place")
            if "LOBBY-05-work" in blob:
                local = entry
        if not local:
            raise McpError("LOBBY-05-work is not open")
        if local.get("mode") == "Play":
            log("STOP=" + mcp.call("start_stop_play", {"studio_id": local["id"], "is_start": False}, timeout=120))
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": studio_id,
                "datamodel_type": "Edit",
                "code": (
                    'local menu = game.StarterPlayer.StarterPlayerScripts.client.menu.MenuApp.Source\n'
                    'local gallery = game.StarterPlayer.StarterPlayerScripts.client.menu.LobbyGallery.Source\n'
                    'return string.format("placeId=%s name=%s focus=%s key=%s", tostring(game.PlaceId), tostring(game.Name), tostring(string.find(menu, "VFFocusRing", 1, true) ~= nil), tostring(string.find(gallery, "key.Brightness = 3.35", 1, true) ~= nil))'
                ),
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident or "LOBBY-05-work" not in ident:
            raise McpError("wrong place open: " + ident)
        if "focus=true" not in ident or "key=true" not in ident:
            raise McpError("work place is missing LOBBY-05 source: " + ident)
        log("SAVE=" + mcp.call("save_place", {"studio_id": studio_id}, timeout=120))
        if not WORK.exists():
            raise McpError("work place missing after save")
        shutil.copy2(WORK, REVIEW)
        log(f"COPY={REVIEW}")
        for path in PRESERVED:
            log(f"PRESERVED {path.name} exists={path.exists()} size={path.stat().st_size if path.exists() else 0}")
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
