#!/usr/bin/env python3
"""Capture the LOBBY-03 before still and inspect the curated harbor model. Does not save."""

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
LOG = EVIDENCE / "studio-before.log"

INSPECT = r"""
local assets = game.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
	or workspace:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
local source = assets and assets:FindFirstChild("CuratedHarborLobby")
local rows = {
	"placeId=" .. tostring(game.PlaceId),
	"name=" .. tostring(game.Name),
	"assets=" .. tostring(assets and assets:GetFullName()),
	"source=" .. tostring(source and source.ClassName),
}
if source then
	for _, child in source:GetChildren() do
		local n = 0
		for _, d in child:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		table.insert(rows, string.format("child %s %s parts=%d", child.Name, child.ClassName, n))
	end
	local names = {}
	for _, d in source:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(names, d.Name)
		end
	end
	table.sort(names)
	table.insert(rows, "parts=" .. tostring(#names))
	table.insert(rows, table.concat(names, ","))
end
return table.concat(rows, "\n")
"""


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


def main() -> int:
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    started = False
    studio_id = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "LOBBY-03" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("LOBBY-03 studio missing: " + raw)
        studio_id = local["id"]
        log("INSPECT=\n" + mcp.call("execute_luau", {"studio_id": studio_id, "datamodel_type": "Edit", "code": INSPECT}))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "mouseButtonClick", "x": 436, "y": 203, "mouse_button": "left"}],
            },
        )
        time.sleep(0.4)
        probe = mcp.call(
            "execute_luau",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "code": 'return tostring(workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize)',
            },
        )
        log("VIEWPORT=" + probe)
        shot = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "lobby04_before"},
        )
        log(save_capture(shot, EVIDENCE / "00_before_lobby03.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        started = False
        log("STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        if started and studio_id:
            try:
                mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
            except Exception:
                pass
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
