#!/usr/bin/env python3
"""Probe ZERO thigh/arm local axes on the work place. Does not save."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-thigh-axis.log"

PROBE = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not zero then return "NO_ZERO" end
local bones = {}
for _, item in zero:GetDescendants() do
	if item:IsA("Bone") then bones[item.Name] = item end
end
local names = {"Thigh.L","Shin.L","Foot.L","UpperArm.L","Forearm.L","Hand.L","Pelvis"}
local rest = {}
for _, name in names do
	rest[name] = bones[name].Transform
end
local function report(tag)
	local f = bones["Foot.L"].WorldPosition
	local h = bones["Hand.L"].WorldPosition
	local k = bones["Shin.L"].WorldPosition
	return string.format("%s FootL=%.3f,%.3f,%.3f ShinL=%.3f,%.3f,%.3f HandL=%.3f,%.3f,%.3f", tag, f.X,f.Y,f.Z, k.X,k.Y,k.Z, h.X,h.Y,h.Z)
end
local rows = {report("idle")}
local trials = {
	{"ThighX25", "Thigh.L", CFrame.Angles(math.rad(25),0,0)},
	{"ThighX-25", "Thigh.L", CFrame.Angles(math.rad(-25),0,0)},
	{"ThighY25", "Thigh.L", CFrame.Angles(0,math.rad(25),0)},
	{"ThighZ25", "Thigh.L", CFrame.Angles(0,0,math.rad(25))},
	{"ShinX25", "Shin.L", CFrame.Angles(math.rad(25),0,0)},
	{"ShinX-25", "Shin.L", CFrame.Angles(math.rad(-25),0,0)},
	{"ArmX18", "UpperArm.L", CFrame.Angles(math.rad(18),0,0)},
	{"ArmX-18", "UpperArm.L", CFrame.Angles(math.rad(-18),0,0)},
}
for _, trial in trials do
	bones[trial[2]].Transform = rest[trial[2]] * trial[3]
	table.insert(rows, report(trial[1]))
	bones[trial[2]].Transform = rest[trial[2]]
end
return table.concat(rows, "\n")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    lines = []
    started = False
    sid = ""
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        local = next(e for e in found if "ZERO-ARM-01-work" in json.dumps(e))
        if local.get("placeId") == LIVE_PLACE:
            raise McpError("live place")
        sid = local["id"]
        if local.get("mode") == "Play":
            mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            time.sleep(2)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": True}, timeout=180)
        started = True
        time.sleep(11)
        out = mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Client", "code": PROBE})
        lines.append(out)
        print(out)
        mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
        started = False
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return 0
    except Exception as error:
        lines.append("ERROR=" + str(error))
        print(lines[-1])
        if started and sid:
            try:
                mcp.call("start_stop_play", {"studio_id": sid, "is_start": False}, timeout=120)
            except Exception:
                pass
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
