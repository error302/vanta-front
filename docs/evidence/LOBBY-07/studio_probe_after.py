#!/usr/bin/env python3
"""Play LOBBY-07-work and probe ZERO materials plus page scroll. Does not save."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-probe-after.log"

PROBE = r"""
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and (stage:FindFirstChild("HumanZeroPreview", true) or stage:FindFirstChild("HumanZero", true) or stage:FindFirstChild("Zero", true))
local lines = {}
table.insert(lines, "stage=" .. tostring(stage ~= nil))
table.insert(lines, "zero=" .. tostring(zero and zero:GetFullName() or "nil"))
if zero then
	local meshes = 0
	for _, item in zero:GetDescendants() do
		if item:IsA("MeshPart") then
			meshes += 1
			if meshes <= 4 then
				local sa = item:FindFirstChildOfClass("SurfaceAppearance")
				table.insert(lines, string.format(
					"mesh=%s color=%s mat=%s tex=%s sa=%s cmap=%s",
					item.Name,
					tostring(item.Color),
					tostring(item.Material),
					tostring(item.TextureID),
					tostring(sa ~= nil),
					sa and tostring(sa.ColorMap) or "nil"
				))
			end
		end
	end
	table.insert(lines, "meshes=" .. tostring(meshes))
end
local gui = player.PlayerGui:FindFirstChild("VF_Menu")
local root = gui and gui.Root
local content = root and root:FindFirstChild("Content")
local scroll = content and content:FindFirstChild("ScreenScroll")
if scroll and scroll:IsA("ScrollingFrame") then
	table.insert(lines, string.format(
		"scroll abs=%s canvas=%s y=%s",
		tostring(scroll.AbsoluteSize),
		tostring(scroll.AbsoluteCanvasSize),
		tostring(scroll.CanvasPosition)
	))
end
return table.concat(lines, " | ")
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = StudioMcp(MCP_BAT)
    started = False
    sid = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "LOBBY-07-work" in json.dumps(e))
        if local.get("placeId") == LIVE_PLACE:
            raise McpError("live place is open")
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(14)
        log("ZERO=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": sid,
                "datamodel_type": "Client",
                "actions": [
                    {
                        "action": "mouseButtonClick",
                        "instance_path": "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_settings",
                        "mouse_button": "left",
                    }
                ],
            },
        )
        time.sleep(0.8)
        log("SETTINGS=" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE}))
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        log("STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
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
