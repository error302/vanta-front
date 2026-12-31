#!/usr/bin/env python3
"""Recapture PLAY and OPERATORS after camera/facing correction. Does not save."""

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
            if "RECOVERY-02" in json.dumps(entry) or "LOBBY-03" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("studio missing")
        studio_id = local["id"]
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 436, "y": 240, "mouse_button": "left"}],
            },
        )
        time.sleep(0.4)
        probe = mcp.call(
            "execute_luau",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "code": r"""
local cam = workspace.CurrentCamera
local zero = workspace.VF_LobbyStage.HumanZeroPreview
return string.format("cam=%s look=%s viewport=%s", tostring(cam.CFrame.Position), tostring(zero:GetPivot().LookVector), tostring(cam.ViewportSize))
""",
            },
        )
        print("PROBE=" + probe)
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "reframe_play"},
        )
        print(save_capture(raw, EVIDENCE / "01_lobby.png"))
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
        time.sleep(1.2)
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "reframe_ops"},
        )
        print(save_capture(raw, EVIDENCE / "02_operators.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        print("STOPPED_NO_SAVE")
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
