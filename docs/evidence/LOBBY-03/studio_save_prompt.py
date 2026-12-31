#!/usr/bin/env python3
"""Inspect the Studio save prompt without saving RECOVERY-02."""

from __future__ import annotations

import base64
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

EVIDENCE = Path(__file__).resolve().parent


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request("tools/call", {"name": name, "arguments": arguments}, timeout=timeout)
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:1500]}")
        return result


def main() -> int:
    mcp = ReviewMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        print("STUDIOS=" + raw)
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        studio_id = found[0]["id"]
        print("GUIS=" + mcp.call("list_plugin_guis", {"studio_id": studio_id}))
        print("ACTIONS=" + mcp.call("list_plugin_actions", {"studio_id": studio_id})[:2000])
        shot = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Edit", "capture_id": "save_prompt"})
        for item in shot.get("content") or []:
            if isinstance(item, dict) and item.get("type") == "image" and item.get("data"):
                dest = EVIDENCE / "save_prompt.png"
                dest.write_bytes(base64.b64decode(item["data"]))
                print(f"saved {dest.name} ({dest.stat().st_size} bytes)")
        return 0
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
