#!/usr/bin/env python3
"""LOBBY-03 baseline: inspect the open RECOVERY-02 review place. PlaceId 0 only."""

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
PLACE_STEM = "RECOVERY-02-review"
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-baseline.log"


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
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
local root = gui and gui:FindFirstChild("Root")
local topBar = root and root:FindFirstChild("TopBar")
local nav = root and root:FindFirstChild("Nav")
local brand = topBar and topBar:FindFirstChild("BrandMark")
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local user = game:GetService("UserInputService")
local rows = {}
table.insert(rows, "placeId=" .. tostring(game.PlaceId))
table.insert(rows, "viewport=" .. tostring(cam and cam.ViewportSize))
table.insert(rows, "menuOpen=" .. tostring(game.Players.LocalPlayer:GetAttribute("VFMenuOpen")))
table.insert(rows, "deploy=" .. tostring(game.Players.LocalPlayer:GetAttribute("VFDeployReady")))
table.insert(rows, string.format("mouseIcon=%s behavior=%s", tostring(user.MouseIconEnabled), tostring(user.MouseBehavior)))
if topBar and topBar:IsA("GuiObject") then
  table.insert(rows, string.format("topBar pos=%s size=%s abs=%s", tostring(topBar.AbsolutePosition), tostring(topBar.AbsoluteSize), tostring(topBar.AbsoluteSize)))
end
if nav and nav:IsA("GuiObject") then
  table.insert(rows, string.format("nav pos=%s size=%s", tostring(nav.AbsolutePosition), tostring(nav.AbsoluteSize)))
end
if brand and brand:IsA("ImageLabel") then
  table.insert(rows, string.format("brand image=%s content=%s children=%d", brand.Image, tostring(brand.ImageContent), #brand:GetChildren()))
end
local editable = "unknown"
pcall(function()
  local img = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(8, 8) })
  editable = if img then "ok" else "nil"
end)
table.insert(rows, "editableImage=" .. editable)
if cam and zero then
  local head = zero:FindFirstChild("Head", true)
  local helmY = nil
  if head and head:IsA("Bone") then
    local screen = cam:WorldToViewportPoint(head.WorldPosition)
    helmY = screen.Y
    table.insert(rows, string.format("headBone screen=%.1f,%.1f world=%s", screen.X, screen.Y, tostring(head.WorldPosition)))
  end
  local highest = -math.huge
  local hx, hy = 0, 0
  for _, item in zero:GetDescendants() do
    if item:IsA("MeshPart") and item.Transparency < 0.95 then
      local sx, sy, sz = item.Size.X * 0.5, item.Size.Y * 0.5, item.Size.Z * 0.5
      for _, ox in { -sx, sx } do
        for _, oy in { -sy, sy } do
          for _, oz in { -sz, sz } do
            local world = item.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz))
            if world.Y > highest then
              highest = world.Y
              local screen = cam:WorldToViewportPoint(world)
              hx, hy = screen.X, screen.Y
            end
          end
        end
      end
    end
  end
  table.insert(rows, string.format("helmTop worldY=%.3f screen=%.1f,%.1f", highest, hx, hy))
  local navBottom = 0
  if topBar and topBar:IsA("GuiObject") then
    navBottom = math.max(navBottom, topBar.AbsolutePosition.Y + topBar.AbsoluteSize.Y)
  end
  if nav and nav:IsA("GuiObject") then
    navBottom = math.max(navBottom, nav.AbsolutePosition.Y + nav.AbsoluteSize.Y)
  end
  local inset = game:GetService("GuiService"):GetGuiInset()
  table.insert(rows, string.format("guiInset=%s navBottom=%.1f helmMinusNav=%.1f", tostring(inset), navBottom, hy - navBottom))
  local look = zero:GetPivot().LookVector
  table.insert(rows, string.format("zeroLook=%s camLook=%s", tostring(look), tostring(cam.CFrame.LookVector)))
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
        tools = mcp.request("tools/list", {})
        names = []
        for tool in tools.get("tools") or []:
            if isinstance(tool, dict) and tool.get("name"):
                names.append(tool["name"])
        log("TOOLS=" + ",".join(names))
        found = studios(mcp)
        log("STUDIOS=" + json.dumps(found))
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            blob = json.dumps(entry).lower()
            if PLACE_STEM.lower() in blob or "recovery-02" in blob:
                local = entry
        if not local:
            named = [entry for entry in found if entry.get("name")]
            if len(named) == 1:
                local = named[0]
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
        playing = False
        try:
            probe = mcp.call(
                "execute_luau",
                {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id},
            )
            playing = True
            log("ALREADY_PLAYING")
            log("PROBE=\n" + probe)
        except McpError as error:
            log("NOT_PLAYING=" + str(error)[:400])
        if not playing:
            mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
            time.sleep(12)
            log("PROBE=\n" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "lobby03_baseline"},
        )
        log(save_capture(raw, EVIDENCE / "00_baseline_lobby.png"))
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
