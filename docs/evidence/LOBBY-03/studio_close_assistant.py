#!/usr/bin/env python3
"""Find Assistant plugin actions and recapture the Play viewport."""

from __future__ import annotations

import base64
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
EVIDENCE = Path(__file__).resolve().parent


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
            return f"saved {dest.name} ({dest.stat().st_size} bytes)"
    return f"no image for {dest.name}"


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


def main() -> int:
    mcp = ReviewMcp(MCP_BAT)
    try:
        found = studios(mcp)
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "RECOVERY-02" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("studio missing")
        studio_id = local["id"]
        actions = mcp.call("list_plugin_actions", {"studio_id": studio_id})
        hits = [line for line in actions.splitlines() if any(k in line.lower() for k in ("assist", "chat", "output", "viewport", "play"))]
        print("ACTION_HITS")
        print("\n".join(hits[:80]))
        guis = mcp.call("list_plugin_guis", {"studio_id": studio_id})
        print("GUI_HITS")
        print("\n".join(line for line in guis.splitlines() if "assist" in line.lower() or "chat" in line.lower()))
        # Click the Play viewport so the 3D view is focused, then recapture.
        try:
            print(
                "CLICK",
                mcp.call(
                    "user_mouse_input",
                    {
                        "studio_id": studio_id,
                        "datamodel_type": "Client",
                        "actions": [{"action": "mouseButtonClick", "x": 436, "y": 240, "mouse_button": "left"}],
                    },
                ),
            )
        except McpError as error:
            print("CLICK_ERROR", str(error)[:400])
        time.sleep(1.0)
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "lobby03_after_focus"},
        )
        print(save_capture(raw, EVIDENCE / "00_after_focus.png"))
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
