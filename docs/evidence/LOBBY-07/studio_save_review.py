#!/usr/bin/env python3
"""Save LOBBY-07 work as places/LOBBY-07-review.rbxl. Refuses preserved places and live."""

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
WORK = ROOT / "places" / "LOBBY-07-work.rbxl"
REVIEW = ROOT / "places" / "LOBBY-07-review.rbxl"
PRESERVED = (
    ROOT / "places" / "LOBBY-06-review.rbxl",
    ROOT / "places" / "LOBBY-05-review.rbxl",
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
            if any(token in blob for token in ("LOBBY-06", "LOBBY-05", "RESCUE-01", "LOBBY-04", "LOBBY-03", "ZERO-ARM-01")):
                if "LOBBY-07" not in blob:
                    raise McpError("refusing to save a preserved place")
            if "LOBBY-07-work" in blob:
                local = entry
        if not local:
            raise McpError("LOBBY-07-work is not open")
        if local.get("mode") == "Play":
            log("STOP=" + mcp.call("start_stop_play", {"studio_id": local["id"], "is_start": False}, timeout=120))
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": studio_id,
                "datamodel_type": "Edit",
                "code": (
                    'local theme = game.ReplicatedStorage.shared.Config.MenuTheme.Source\n'
                    'local screens = game.StarterPlayer.StarterPlayerScripts.client.menu.Screens.Source\n'
                    'return string.format("placeId=%s name=%s form=%s settings4=%s whiteZero=%s", '
                    'tostring(game.PlaceId), tostring(game.Name), '
                    'tostring(string.find(theme, "function MenuTheme.Form", 1, true) ~= nil), '
                    'tostring(string.find(screens, "columns == 4", 1, true) ~= nil), '
                    'tostring(string.find(game.StarterPlayer.StarterPlayerScripts.client.menu.HumanZeroPreview.Source, "Color3.new(1, 1, 1)", 1, true) ~= nil))'
                ),
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident or "LOBBY-07-work" not in ident:
            raise McpError("wrong place open: " + ident)
        if "settings4=false" in ident or "form=false" in ident:
            raise McpError("work place is missing LOBBY-07 source: " + ident)
        log("SAVE=" + mcp.call("save_place", {"studio_id": studio_id}, timeout=120))
        if not WORK.exists():
            raise McpError("work place missing after save")
        shutil.copy2(WORK, REVIEW)
        log(f"COPY={REVIEW}")
        for path in (WORK, REVIEW, *PRESERVED):
            if path.exists():
                import hashlib

                digest = hashlib.sha256(path.read_bytes()).hexdigest().upper()
                log(f"HASH {path.name}={digest}")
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