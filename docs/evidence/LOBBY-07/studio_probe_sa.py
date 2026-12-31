#!/usr/bin/env python3
"""Read SurfaceAppearance fields on the live ZERO clone. Does not save."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

CODE = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview", true)
if not zero then
	return "missing"
end
local mesh = zero:FindFirstChildWhichIsA("MeshPart", true)
local sa = mesh and mesh:FindFirstChildOfClass("SurfaceAppearance")
if not sa then
	return "no-sa"
end
local ok, color = pcall(function()
	return sa.Color
end)
return string.format(
	"meshColor=%s saColorOk=%s saColor=%s alpha=%s cmap=%s",
	tostring(mesh.Color),
	tostring(ok),
	tostring(color),
	tostring(sa.AlphaMode),
	tostring(sa.ColorMap)
)
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    started = False
    sid = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "LOBBY-07-work" in json.dumps(e))
        if local.get("placeId") == 85291622942077:
            raise McpError("live place is open")
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        print(mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": CODE}))
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
    finally:
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            except Exception:
                pass
        mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
