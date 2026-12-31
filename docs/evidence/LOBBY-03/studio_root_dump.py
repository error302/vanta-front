#!/usr/bin/env python3
"""Dump VF_Menu Root children during Play. PlaceId 0 only."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
EVIDENCE = Path(__file__).resolve().parent


def studios(mcp: StudioMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


PROBE = r"""
local rows = {}
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
local root = gui and gui:FindFirstChild("Root")
if not root then return "NO_ROOT" end
for _, child in root:GetChildren() do
  if child:IsA("GuiObject") then
    table.insert(rows, string.format("%s %s vis=%s trans=%.2f color=%s abs=%s size=%s z=%d kids=%d", child.ClassName, child.Name, tostring(child.Visible), child.BackgroundTransparency, tostring(child.BackgroundColor3), tostring(child.AbsolutePosition), tostring(child.AbsoluteSize), child.ZIndex, #child:GetChildren()))
    if child.Name == "Backdrop" then
      local g = child:FindFirstChildOfClass("UIGradient")
      table.insert(rows, "  gradient=" .. tostring(g ~= nil) .. (if g then " trans=" .. tostring(g.Transparency) else ""))
    end
  end
end
return table.concat(rows, "\n")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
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
        print(mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": local["id"]}))
    finally:
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
