#!/usr/bin/env python3
"""Measure lobby arm adduction on the local RECOVERY-02 place. PlaceId 0 only."""

from __future__ import annotations

import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp

STUDIO_EXE = Path.home() / "AppData/Local/Roblox/Versions/version-f4c79f07a7ec40d0/RobloxStudioBeta.exe"
LIVE_PLACE = 85291622942077
PLACE = ROOT / "places" / "RECOVERY-02-review.rbxl"
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-pose-arms.log"


class ReviewMcp(StudioMcp):
    pass


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


PROBE = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not zero then return "NO_ZERO" end
local bones = {}
for _, item in zero:GetDescendants() do
  if item:IsA("Bone") then bones[item.Name] = item end
end
local idleL = bones["UpperArm.L"].Transform
local idleR = bones["UpperArm.R"].Transform
local function report(tag)
  local hl = bones["Hand.L"].WorldPosition
  local hr = bones["Hand.R"].WorldPosition
  local pelvis = bones["Pelvis"].WorldPosition
  local span = math.abs(hl.X - hr.X)
  return string.format("%s span=%.3f HandL=%.3f,%.3f HandR=%.3f,%.3f pelvisY=%.3f", tag, span, hl.X, hl.Y, hr.X, hr.Y, pelvis.Y)
end
local rows = { report("idle") }
local trials = {
  {"Lz-25", CFrame.Angles(0, 0, math.rad(-25)), CFrame.Angles(0, 0, math.rad(25))},
  {"Lz-40", CFrame.Angles(0, 0, math.rad(-40)), CFrame.Angles(0, 0, math.rad(40))},
  {"Lz-55", CFrame.Angles(0, 0, math.rad(-55)), CFrame.Angles(0, 0, math.rad(55))},
  {"Lz25", CFrame.Angles(0, 0, math.rad(25)), CFrame.Angles(0, 0, math.rad(-25))},
  {"Lx25", CFrame.Angles(math.rad(25), 0, 0), CFrame.Angles(math.rad(25), 0, 0)},
  {"Lx-25", CFrame.Angles(math.rad(-25), 0, 0), CFrame.Angles(math.rad(-25), 0, 0)},
  {"Ly25", CFrame.Angles(0, math.rad(25), 0), CFrame.Angles(0, math.rad(-25), 0)},
  {"Ly-25", CFrame.Angles(0, math.rad(-25), 0), CFrame.Angles(0, math.rad(25), 0)},
  {"preLz-40", CFrame.Angles(0, 0, math.rad(-40)), CFrame.Angles(0, 0, math.rad(40))},
}
for _, trial in trials do
  if string.sub(trial[1], 1, 3) == "pre" then
    bones["UpperArm.L"].Transform = trial[2] * idleL
    bones["UpperArm.R"].Transform = trial[3] * idleR
  else
    bones["UpperArm.L"].Transform = idleL * trial[2]
    bones["UpperArm.R"].Transform = idleR * trial[3]
  end
  table.insert(rows, report(trial[1]))
  bones["UpperArm.L"].Transform = idleL
  bones["UpperArm.R"].Transform = idleR
end
return table.concat(rows, "\n")
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        found = [e for e in studios(mcp) if e.get("name")]
        log("STUDIOS=" + json.dumps(found))
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            if PLACE.stem.lower() in json.dumps(entry).lower():
                local = entry
                break
        if not local:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            deadline = time.time() + 150
            while time.time() < deadline and not local:
                time.sleep(2)
                for entry in studios(mcp):
                    if entry.get("name") and PLACE.stem.lower() in json.dumps(entry).lower():
                        local = entry
                        break
        if not local:
            raise McpError("review studio not listed")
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
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(10)
        log(mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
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
