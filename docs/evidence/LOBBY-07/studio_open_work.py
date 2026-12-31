#!/usr/bin/env python3
"""Stop Play, preserve LOBBY-06, and open places/LOBBY-07-work.rbxl. Does not save LOBBY-06."""

from __future__ import annotations

import json
import shutil
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-open-work.log"
REVIEW06 = ROOT / "places" / "LOBBY-06-review.rbxl"
WORK = ROOT / "places" / "LOBBY-07-work.rbxl"
GUI = "rplg_sabuiltin_Dialog.rbxm_Dialog_DataModel:Standalone,_PluginId:PlaceManagement,_Category:Panels,_ItemId:SavePlaceDialog"


def studios(mcp: StudioMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = StudioMcp(MCP_BAT)
    try:
        if not REVIEW06.exists():
            raise McpError("LOBBY-06-review.rbxl missing")
        shutil.copy2(REVIEW06, WORK)
        log(f"COPY={WORK}")
        found = studios(mcp)
        log("STUDIOS=" + json.dumps(found))
        if not found:
            raise McpError("studio missing")
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
        studio_id = found[0]["id"]
        if found[0].get("mode") == "Play":
            log("STOP=" + mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120))
            time.sleep(2)
            found = studios(mcp)
            studio_id = found[0]["id"]
        name = str(found[0].get("name") or found[0].get("file") or "")
        if "LOBBY-07-work" not in name:
            log("CLOSE=" + mcp.call("close_place", {"studio_id": studio_id}, timeout=60))
            time.sleep(1.5)
            try:
                log("GUIS=" + mcp.call("list_plugin_guis", {"studio_id": studio_id}))
            except McpError as error:
                log("GUIS_ERROR=" + str(error)[:300])
            for x, y in ((232, 78), (465, 155), (466, 156)):
                try:
                    log(
                        f"DONT_SAVE {x},{y}="
                        + mcp.call(
                            "user_mouse_input",
                            {
                                "studio_id": studio_id,
                                "datamodel_type": "Edit",
                                "plugin_gui_id": GUI,
                                "actions": [{"action": "mouseButtonClick", "x": x, "y": y, "mouse_button": "left"}],
                            },
                        )
                    )
                except McpError as error:
                    log(f"DONT_SAVE_ERROR {x},{y}=" + str(error)[:240])
                time.sleep(0.8)
            time.sleep(2)
            found = studios(mcp)
            log("STUDIOS_AFTER_CLOSE=" + json.dumps(found))
            if not found:
                raise McpError("studio missing after close")
            studio_id = found[0]["id"]
        log("OPEN=" + mcp.call("open_place", {"studio_id": studio_id, "file_path": str(WORK)}, timeout=180))
        time.sleep(6)
        found = studios(mcp)
        log("STUDIOS_AFTER_OPEN=" + json.dumps(found))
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
        if "LOBBY-07-work" not in ident and "LOBBY-07-work" not in json.dumps(found):
            raise McpError("work place is not open: " + ident)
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
