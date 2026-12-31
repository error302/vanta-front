#!/usr/bin/env python3
"""Final RECOVERY-02 lobby recapture and menu tab smoke. PlaceId 0 only."""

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
LOG = EVIDENCE / "studio-menus.log"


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


def click(mcp: ReviewMcp, studio_id: str, path: str) -> str:
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "instance_path": path, "mouse_button": "left"}],
        },
    )


def crop_feet(src: Path, dest: Path) -> str:
    from PIL import Image

    image = Image.open(src)
    w, h = image.size
    box = (int(w * 0.38), int(h * 0.52), int(w * 0.62), int(h * 0.92))
    image.crop(box).save(dest)
    return f"saved {dest.name} {box} from {w}x{h}"


PROBE = r"""
local cam = workspace.CurrentCamera
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not cam or not zero then return "MISSING" end
local lowestVisible = math.huge
for _, item in zero:GetDescendants() do
  if item:IsA("MeshPart") and item.Transparency < 0.95 then
    local sx, sy, sz = item.Size.X * 0.5, item.Size.Y * 0.5, item.Size.Z * 0.5
    for _, ox in { -sx, sx } do
      for _, oy in { -sy, sy } do
        for _, oz in { -sz, sz } do
          lowestVisible = math.min(lowestVisible, item.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz)).Y)
        end
      end
    end
  end
end
local left = zero:FindFirstChild("Hand.L", true)
local right = zero:FindFirstChild("Hand.R", true)
return string.format(
  "viewport=%s idle=%s deckY=%s soleY=%.3f handSpan=%.3f shadows=%s/%s",
  tostring(cam.ViewportSize),
  tostring(zero:GetAttribute("IdlePlayback")),
  tostring(stage:GetAttribute("DeckY")),
  lowestVisible,
  if left and right then math.abs(left.WorldPosition.X - right.WorldPosition.X) else -1,
  tostring(stage:FindFirstChild("FootShadowL") ~= nil),
  tostring(stage:FindFirstChild("FootShadowR") ~= nil)
)
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    try:
        found = [entry for entry in studios(mcp) if entry.get("name")]
        log("STUDIOS=" + json.dumps(found))
        if not found:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            log("LAUNCHED")
            deadline = time.time() + 150
            while time.time() < deadline and not found:
                time.sleep(2)
                found = [entry for entry in studios(mcp) if entry.get("name")]
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            if PLACE.stem.lower() in json.dumps(entry).lower():
                local = entry
        if not local:
            raise McpError("review studio not listed")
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
            except McpError:
                try_edit(mcp, studio_id, path, entry["class"], "", entry["text"])
                updated += 1
                log("SYNC created " + path)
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
        log("PROBE=" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        raw = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "recovery02_final_lobby"},
        )
        shot = EVIDENCE / "01_lobby.png"
        log(save_capture(raw, shot))
        log(crop_feet(shot, EVIDENCE / "02_feet_contact.png"))
        time.sleep(1.6)
        raw2 = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "recovery02_final_idle"},
        )
        log(save_capture(raw2, EVIDENCE / "03_lobby_idle_later.png"))
        for dest, shot_name in (
            ("loadout", "05_loadout.png"),
            ("operators", "06_operators.png"),
            ("settings", "07_settings.png"),
        ):
            click(mcp, studio_id, f"LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_{dest}")
            time.sleep(1.2)
            log(
                f"TAB_{dest}="
                + mcp.call(
                    "execute_luau",
                    {
                        "code": "return tostring(game.Players.LocalPlayer:GetAttribute('VFMenuOpen'))",
                        "datamodel_type": "Client",
                        "studio_id": studio_id,
                    },
                )
            )
            raw_tab = mcp.call_raw(
                "screen_capture",
                {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "tab_" + dest},
            )
            log(save_capture(raw_tab, EVIDENCE / shot_name))
        click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play")
        time.sleep(1.0)
        raw_play = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "play_return"},
        )
        log(save_capture(raw_play, EVIDENCE / "08_play_after_tabs.png"))
        log("RETURN_PROBE=" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        log("SAVE=" + mcp.call("save_place", {"studio_id": studio_id}, timeout=120))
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
