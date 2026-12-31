#!/usr/bin/env python3
"""Probe ZERO/harbor contact in the local PlaceId 0 review. Never opens the live place."""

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
LOG = EVIDENCE / "studio-probe-ground.log"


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


PROBE = r"""
local cam = workspace.CurrentCamera
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local harbor = stage and stage:FindFirstChild("CuratedHarbor")
local contact = stage and stage:FindFirstChild("HeroContact")
if not cam or not zero then return "MISSING" end
local rows = {}
local cf, size = zero:GetBoundingBox()
table.insert(rows, string.format("bbox pos=%s size=%s bottomY=%.3f", tostring(cf.Position), tostring(size), cf.Position.Y - size.Y * 0.5))
table.insert(rows, "pivot=" .. tostring(zero:GetPivot().Position))
table.insert(rows, "cam=" .. tostring(cam.CFrame.Position) .. " fov=" .. tostring(cam.FieldOfView) .. " viewport=" .. tostring(cam.ViewportSize))
if contact and contact:IsA("BasePart") then
  local p = cam:WorldToViewportPoint(contact.Position)
  table.insert(rows, string.format("contact pos=%s screen=%.1f,%.1f", tostring(contact.Position), p.X, p.Y))
end
local lowestVisible = math.huge
local lowestAny = math.huge
for _, item in zero:GetDescendants() do
  if item:IsA("BasePart") then
    local bottom = item.Position.Y - item.Size.Y * 0.5
    -- Oriented parts: use the 8 corners.
    local minY = math.huge
    local maxY = -math.huge
    local sx, sy, sz = item.Size.X * 0.5, item.Size.Y * 0.5, item.Size.Z * 0.5
    for _, ox in { -sx, sx } do
      for _, oy in { -sy, sy } do
        for _, oz in { -sz, sz } do
          local world = item.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz))
          minY = math.min(minY, world.Y)
          maxY = math.max(maxY, world.Y)
        end
      end
    end
    lowestAny = math.min(lowestAny, minY)
    if item.Transparency < 0.95 then
      lowestVisible = math.min(lowestVisible, minY)
    end
    local screen = cam:WorldToViewportPoint(Vector3.new(item.Position.X, minY, item.Position.Z))
    table.insert(rows, string.format(
      "PART %s class=%s size=%s trans=%.2f minY=%.3f maxY=%.3f screenBottom=%.1f,%.1f",
      item.Name, item.ClassName, tostring(item.Size), item.Transparency, minY, maxY, screen.X, screen.Y
    ))
  elseif item:IsA("Bone") and (item.Name == "Foot.L" or item.Name == "Foot.R" or item.Name == "Head") then
    local screen = cam:WorldToViewportPoint(item.WorldPosition)
    table.insert(rows, string.format("BONE %s world=%s screen=%.1f,%.1f", item.Name, tostring(item.WorldPosition), screen.X, screen.Y))
  end
end
table.insert(rows, string.format("lowestAny=%.3f lowestVisible=%.3f", lowestAny, lowestVisible))
if harbor then
  local hcf, hsize = harbor:GetBoundingBox()
  table.insert(rows, string.format("harbor pos=%s size=%s", tostring(hcf.Position), tostring(hsize)))
  local floor = harbor:FindFirstChild("HarborFloor_Asphalt", true)
  if floor then
    local plane = floor:IsA("BasePart") and floor or floor:FindFirstChildWhichIsA("BasePart", true)
    if plane then
      table.insert(rows, string.format("floor name=%s pos=%s size=%s", plane.Name, tostring(plane.Position), tostring(plane.Size)))
    end
  end
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances = { harbor }
  local hit = workspace:Raycast(Vector3.new(5, 430, -1.2), Vector3.new(0, -20, 0), params)
  if hit then
    local screen = cam:WorldToViewportPoint(hit.Position)
    table.insert(rows, string.format("rayHit %s pos=%s screen=%.1f,%.1f", hit.Instance.Name, tostring(hit.Position), screen.X, screen.Y))
  else
    table.insert(rows, "rayHit=none")
  end
end
return table.concat(rows, "\n")
"""


def main() -> int:
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        found = studios(mcp)
        log("STUDIOS=" + json.dumps(found))
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
        if not found:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            log("LAUNCHED")
            deadline = time.time() + 150
            while time.time() < deadline and not found:
                time.sleep(2)
                found = studios(mcp)
            log("STUDIOS_AFTER=" + json.dumps(found))
        local = None
        for entry in found:
            if PLACE.stem.lower() in json.dumps(entry).lower():
                local = entry
        if not local:
            raise McpError(f"review studio not listed: {found}")
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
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
