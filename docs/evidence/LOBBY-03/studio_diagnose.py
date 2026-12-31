#!/usr/bin/env python3
"""Diagnose black lobby capture on the open RECOVERY-02 Play session."""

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
LOG = EVIDENCE / "studio-diagnose.log"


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


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


PROBE = r"""
local cam = workspace.CurrentCamera
local stage = workspace:FindFirstChild("VF_LobbyStage")
local lighting = game:GetService("Lighting")
local rows = {}
table.insert(rows, "camType=" .. tostring(cam and cam.CameraType))
table.insert(rows, "fov=" .. tostring(cam and cam.FieldOfView))
table.insert(rows, "camCF=" .. tostring(cam and cam.CFrame))
table.insert(rows, "clock=" .. tostring(lighting.ClockTime) .. " bright=" .. tostring(lighting.Brightness) .. " ambient=" .. tostring(lighting.Ambient) .. " outdoor=" .. tostring(lighting.OutdoorAmbient))
table.insert(rows, "fog=" .. tostring(lighting.FogStart) .. "-" .. tostring(lighting.FogEnd) .. " fogColor=" .. tostring(lighting.FogColor))
if stage then
  table.insert(rows, "stageChildren=" .. tostring(#stage:GetChildren()))
  local harbor = stage:FindFirstChild("CuratedHarbor")
  table.insert(rows, "harbor=" .. tostring(harbor ~= nil) .. " parent=" .. tostring(harbor and harbor.Parent))
  if harbor then
    local n = 0
    for _, item in harbor:GetDescendants() do
      if item:IsA("BasePart") then n += 1 end
    end
    table.insert(rows, "harborParts=" .. tostring(n))
    local plane = harbor:FindFirstChild("Plane", true)
    if plane and plane:IsA("BasePart") then
      table.insert(rows, string.format("plane y=%.3f trans=%.2f size=%s", plane.Position.Y, plane.Transparency, tostring(plane.Size)))
    end
  end
  local zero = stage:FindFirstChild("HumanZeroPreview")
  table.insert(rows, "zero=" .. tostring(zero ~= nil) .. " parent=" .. tostring(zero and zero.Parent))
  if zero then
    local meshes = 0
    local visible = 0
    for _, item in zero:GetDescendants() do
      if item:IsA("MeshPart") then
        meshes += 1
        if item.Transparency < 0.95 then visible += 1 end
      end
    end
    table.insert(rows, string.format("zeroMeshes=%d visible=%d pivot=%s", meshes, visible, tostring(zero:GetPivot())))
  end
else
  table.insert(rows, "stage=absent")
end
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
table.insert(rows, "menuEnabled=" .. tostring(gui and gui.Enabled))
return table.concat(rows, "\n")
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        found = studios(mcp)
        log("STUDIOS=" + json.dumps(found))
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            if "RECOVERY-02" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("review studio not listed")
        studio_id = local["id"]
        log("STATE=" + mcp.call("get_studio_state", {"studio_id": studio_id}))
        log("PROBE=\n" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        try:
            console = mcp.call("get_console_output", {"studio_id": studio_id})
            log("CONSOLE=\n" + console[:4000])
        except McpError as error:
            log("CONSOLE_ERROR=" + str(error)[:400])
        time.sleep(2)
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "lobby03_diag"},
        )
        log(save_capture(raw, EVIDENCE / "00_baseline_retry.png"))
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
