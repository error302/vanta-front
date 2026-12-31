#!/usr/bin/env python3
"""Capture RECOVERY-02 grounded lobby. Local PlaceId 0 only."""

from __future__ import annotations

import base64
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import (  # noqa: E402
    MCP_BAT,
    McpError,
    StudioMcp,
    collect_local,
    load_mappings,
    strip_read_prefix,
    try_edit,
)

STUDIO_EXE = Path.home() / "AppData/Local/Roblox/Versions/version-f4c79f07a7ec40d0/RobloxStudioBeta.exe"
LIVE_PLACE = 85291622942077
PLACE = ROOT / "places" / "RECOVERY-02-review.rbxl"
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-capture.log"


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
    dest.with_suffix(".json").write_text(json.dumps(result)[:4000], encoding="utf-8")
    return f"no image for {dest.name}"


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


PROBE = r"""
local cam = workspace.CurrentCamera
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not cam or not zero then return "MISSING" end
local rows = {}
table.insert(rows, "viewport=" .. tostring(cam.ViewportSize))
table.insert(rows, "fov=" .. tostring(cam.FieldOfView))
table.insert(rows, "deckY=" .. tostring(stage:GetAttribute("DeckY")))
table.insert(rows, "idle=" .. tostring(zero:GetAttribute("IdlePlayback")))
local lowestVisible = math.huge
local highestVisible = -math.huge
for _, item in zero:GetDescendants() do
  if item:IsA("MeshPart") and item.Transparency < 0.95 then
    local sx, sy, sz = item.Size.X * 0.5, item.Size.Y * 0.5, item.Size.Z * 0.5
    for _, ox in { -sx, sx } do
      for _, oy in { -sy, sy } do
        for _, oz in { -sz, sz } do
          local y = item.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz)).Y
          lowestVisible = math.min(lowestVisible, y)
          highestVisible = math.max(highestVisible, y)
        end
      end
    end
  elseif item:IsA("Bone") and (item.Name == "Foot.L" or item.Name == "Foot.R" or item.Name == "Head") then
    local screen = cam:WorldToViewportPoint(item.WorldPosition)
    table.insert(rows, string.format("%s worldY=%.3f screen=%.1f,%.1f", item.Name, item.WorldPosition.Y, screen.X, screen.Y))
  end
end
local sole = cam:WorldToViewportPoint(Vector3.new(5, lowestVisible, -1.2))
local helm = cam:WorldToViewportPoint(Vector3.new(5, highestVisible, -1.2))
table.insert(rows, string.format("visibleY=%.3f..%.3f height=%.3f", lowestVisible, highestVisible, highestVisible - lowestVisible))
table.insert(rows, string.format("soleScreen=%.1f helmScreen=%.1f occupancy=%.3f", sole.Y, helm.Y, (sole.Y - helm.Y) / cam.ViewportSize.Y))
for _, name in { "FootShadowL", "FootShadowR", "HeroContact" } do
  local part = stage:FindFirstChild(name)
  if part and part:IsA("BasePart") then
    local screen = cam:WorldToViewportPoint(part.Position)
    table.insert(rows, string.format("%s y=%.3f screen=%.1f,%.1f", name, part.Position.Y, screen.X, screen.Y))
  else
    table.insert(rows, name .. "=absent")
  end
end
local floor = stage:FindFirstChild("CuratedHarbor") and stage.CuratedHarbor:FindFirstChild("Plane", true)
if floor and floor:IsA("BasePart") then
  table.insert(rows, string.format("floorY=%.3f", floor.Position.Y))
end
return table.concat(rows, "\n")
"""


def crop_feet(src: Path, dest: Path) -> str:
    try:
        from PIL import Image
    except ImportError:
        return "PIL missing; crop not written"
    image = Image.open(src)
    w, h = image.size
    # Lower-centre band covering both boots and the deck immediately under them.
    box = (int(w * 0.38), int(h * 0.52), int(w * 0.62), int(h * 0.92))
    image.crop(box).save(dest)
    return f"saved {dest.name} {box} from {w}x{h}"


def main() -> int:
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
        named = [entry for entry in found if entry.get("name")]
        if len(named) > 1:
            raise McpError(f"multiple review studios open: {named}")
        if not named:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            log("LAUNCHED")
        deadline = time.time() + 180
        local = None
        while time.time() < deadline:
            found = studios(mcp)
            log("STUDIOS_POLL=" + json.dumps(found))
            for entry in found:
                if entry.get("placeId") == LIVE_PLACE:
                    raise McpError("live place is open; aborting")
                blob = json.dumps(entry).lower()
                ready = entry.get("responsive") is True or entry.get("name")
                if ready and PLACE.stem.lower() in blob:
                    local = entry
                    break
            if local:
                break
            time.sleep(3)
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
        updated = 0
        same = 0
        for path, entry in sorted(collect_local(load_mappings()).items()):
            try:
                current = strip_read_prefix(
                    mcp.call("script_read", {"studio_id": studio_id, "target_file": path, "datamodel_type": "Edit"})
                )
            except McpError as error:
                try:
                    try_edit(mcp, studio_id, path, entry["class"], "", entry["text"])
                    updated += 1
                    log("SYNC created " + path)
                    continue
                except McpError as create_error:
                    log(f"SYNC missing {path} {error} / create {create_error}")
                    continue
            if current != entry["text"]:
                try_edit(mcp, studio_id, path, None, current, entry["text"])
                updated += 1
                log("SYNC updated " + path)
            else:
                same += 1
        log(f"SYNC same={same} updated={updated}")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        log("PROBE=\n" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "recovery02_lobby"},
        )
        shot = EVIDENCE / "01_lobby.png"
        log(save_capture(raw, shot))
        log(crop_feet(shot, EVIDENCE / "02_feet_contact.png"))
        time.sleep(1.2)
        raw2 = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "recovery02_lobby_idle"},
        )
        log(save_capture(raw2, EVIDENCE / "03_lobby_idle_later.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        saved = mcp.call("save_place", {"studio_id": studio_id}, timeout=120)
        log("SAVE=" + saved)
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
