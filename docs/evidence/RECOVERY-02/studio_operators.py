#!/usr/bin/env python3
"""Recapture OPERATORS after camera pullback. PlaceId 0 only."""

from __future__ import annotations

import base64
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp, collect_local, load_mappings, strip_read_prefix, try_edit

STUDIO_EXE = Path.home() / "AppData/Local/Roblox/Versions/version-f4c79f07a7ec40d0/RobloxStudioBeta.exe"
LIVE_PLACE = 85291622942077
PLACE = ROOT / "places" / "RECOVERY-02-review.rbxl"
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-operators.log"


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request("tools/call", {"name": name, "arguments": arguments}, timeout=timeout)
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:1500]}")
        return result


def save_capture(result: dict, dest: Path) -> str:
    for item in result.get("content") or []:
        if isinstance(item, dict) and item.get("type") == "image" and item.get("data"):
            dest.write_bytes(base64.b64decode(item["data"]))
            return f"saved {dest.name}"
    return f"no image for {dest.name}"


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    rows = data if isinstance(data, list) else data.get("studios", [])
    return [entry for entry in rows if entry.get("name")]


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        found = studios(mcp)
        log("STUDIOS=" + json.dumps(found))
        if not found:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            log("LAUNCHED")
            deadline = time.time() + 150
            while time.time() < deadline and not found:
                time.sleep(2)
                found = studios(mcp)
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            if PLACE.stem.lower() in json.dumps(entry).lower():
                local = entry
        if not local:
            raise McpError(f"review studio not listed: {found}")
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "code": 'return string.format("placeId=%s", tostring(game.PlaceId))',
                "datamodel_type": "Edit",
                "studio_id": studio_id,
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")
        path = "game.StarterPlayer.StarterPlayerScripts.client.menu.LobbyStage"
        current = strip_read_prefix(
            mcp.call("script_read", {"studio_id": studio_id, "target_file": path, "datamodel_type": "Edit"})
        )
        local_text = collect_local(load_mappings())[path]["text"]
        if current != local_text:
            try_edit(mcp, studio_id, path, None, current, local_text)
            log("SYNC LobbyStage")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(10)
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "play_check"},
        )
        log(save_capture(raw, EVIDENCE / "01_lobby.png"))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {
                        "action": "mouseButtonClick",
                        "instance_path": "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_operators",
                        "mouse_button": "left",
                    }
                ],
            },
        )
        time.sleep(1.3)
        raw_op = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "operators_check"},
        )
        log(save_capture(raw_op, EVIDENCE / "06_operators.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        log("SAVE=" + mcp.call("save_place", {"studio_id": studio_id}, timeout=120))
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
