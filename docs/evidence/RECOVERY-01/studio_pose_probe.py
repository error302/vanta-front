#!/usr/bin/env python3
"""Probe ZERO bone axes in the local PlaceId 0 review. Never opens the live place."""

from __future__ import annotations

import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp, collect_local, load_mappings, strip_read_prefix, try_edit

STUDIO_EXE = Path.home() / "AppData/Local/Roblox/Versions/version-f4c79f07a7ec40d0/RobloxStudioBeta.exe"
LIVE_PLACE = 85291622942077
PLACE = ROOT / "places" / "RECOVERY-01-review.rbxl"
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-pose-probe.log"


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request("tools/call", {"name": name, "arguments": arguments}, timeout=timeout)
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:1500]}")
        return result


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


def wait_for_local(mcp: ReviewMcp) -> dict:
    deadline = time.time() + 150
    last: list[dict] = []
    while time.time() < deadline:
        last = studios(mcp)
        for entry in last:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            if PLACE.stem.lower() in json.dumps(entry).lower():
                return entry
        time.sleep(2)
    raise McpError(f"studio not listed: {last}")


PROBE = r"""
local assets = game.ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY")
local zero = assets and assets:FindFirstChild("HumanZero")
if not zero then return "NO_ZERO" end
local bones = {}
for _, item in zero:GetDescendants() do
  if item:IsA("Bone") then bones[item.Name] = item end
end
local function hand()
  local h = bones["Hand.L"]
  return h and h.WorldPosition
end
local rows = {}
local upper = bones["UpperArm.L"]
if not upper then return "NO_UPPER" end
local rest = upper.Transform
table.insert(rows, string.format("rest hand=%s", tostring(hand())))
local trials = {
  {"x90", CFrame.Angles(math.rad(90), 0, 0)},
  {"x-90", CFrame.Angles(math.rad(-90), 0, 0)},
  {"y90", CFrame.Angles(0, math.rad(90), 0)},
  {"y-90", CFrame.Angles(0, math.rad(-90), 0)},
  {"z90", CFrame.Angles(0, 0, math.rad(90))},
  {"z-90", CFrame.Angles(0, 0, math.rad(-90))},
  {"z70", CFrame.Angles(0, 0, math.rad(70))},
  {"x70", CFrame.Angles(math.rad(70), 0, 0)},
}
for _, trial in trials do
  upper.Transform = trial[2]
  task.wait(0.05)
  local pos = hand()
  table.insert(rows, string.format("%s hand=%s", trial[1], tostring(pos)))
end
upper.Transform = rest
-- Also report rest axes of UpperArm.L
local cf = upper.WorldCFrame
table.insert(rows, "upperWorld=" .. tostring(cf))
table.insert(rows, "upperRight=" .. tostring(cf.RightVector))
table.insert(rows, "upperUp=" .. tostring(cf.UpVector))
table.insert(rows, "upperLook=" .. tostring(cf.LookVector))
return table.concat(rows, "\n")
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        before = studios(mcp)
        log("STUDIOS_BEFORE=" + json.dumps(before))
        if not before:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            log("LAUNCHED")
        local = wait_for_local(mcp)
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
        for path, entry in sorted(collect_local(load_mappings()).items()):
            try:
                current = strip_read_prefix(
                    mcp.call("script_read", {"studio_id": studio_id, "target_file": path, "datamodel_type": "Edit"})
                )
            except McpError:
                continue
            if current != entry["text"]:
                try_edit(mcp, studio_id, path, None, current, entry["text"])
                log("SYNC " + path)
        log(mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Edit", "studio_id": studio_id}))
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
