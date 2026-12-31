#!/usr/bin/env python3
"""Find visible BACK buttons on OPERATORS. Does not save."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

DUMP = r"""
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
if not gui then
	return "NO_GUI"
end
local rows = {}
for _, inst in gui:GetDescendants() do
	if inst.Name == "Back" or (inst:IsA("TextButton") and inst.Text == "BACK") then
		table.insert(rows, inst:GetFullName() .. " vis=" .. tostring(inst.Visible) .. " parent=" .. inst.Parent.Name)
	end
end
return table.concat(rows, "\n")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    started = False
    sid = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "LOBBY-05-work" in json.dumps(e))
        sid = local["id"]
        if local.get("mode") != "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
            started = True
            time.sleep(12)
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": sid,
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
        time.sleep(1.0)
        print(mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": DUMP}))
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
    except Exception as error:
        print("ERROR=" + str(error))
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            except Exception:
                pass
        mcp.close()
        return 1
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
