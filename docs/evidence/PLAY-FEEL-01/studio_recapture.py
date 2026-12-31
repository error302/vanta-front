#!/usr/bin/env python3
"""Recapture the walk view after PLAY-FEEL-01. PlaceId 0 only."""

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

STUDIO_EXE = (
    Path.home()
    / "AppData/Local/Roblox/Versions/version-f4c79f07a7ec40d0/RobloxStudioBeta.exe"
)
PLACE = ROOT / "places" / "ART-INTEGRATE-01-lobby-review.rbxl"
EVIDENCE = Path(__file__).resolve().parent


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request(
            "tools/call", {"name": name, "arguments": arguments}, timeout=timeout
        )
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


def wait_for_local(mcp: ReviewMcp, needle: str) -> dict:
    deadline = time.time() + 120
    last: list[dict] = []
    while time.time() < deadline:
        last = studios(mcp)
        for entry in last:
            if needle.lower() in json.dumps(entry).lower():
                return entry
        time.sleep(2)
    raise McpError(f"studio not listed: {last}")


def main() -> int:
    mcp = ReviewMcp(MCP_BAT)
    try:
        listed = studios(mcp)
        print("STUDIOS", listed, flush=True)
        if not listed:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            local = wait_for_local(mcp, PLACE.stem)
        else:
            local = listed[0]
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "code": 'return string.format("placeId=%s", tostring(game.PlaceId))',
                "datamodel_type": "Edit",
                "studio_id": studio_id,
            },
        )
        print("IDENTITY", ident, flush=True)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")
        source = mcp.call(
            "script_read",
            {
                "studio_id": studio_id,
                "target_file": "game.StarterPlayer.StarterPlayerScripts.client.TrainingView",
                "datamodel_type": "Edit",
            },
        )
        print("HAS_WANTS_RUN_BEFORE", "wantsRun" in source, flush=True)
        wanted = {
            "src/client/ControlMath.luau",
            "src/client/TrainingView.luau",
            "src/shared/MovementConfig.luau",
        }
        for path, entry in sorted(collect_local(load_mappings()).items()):
            file_path = str(entry["file"]).replace("\\", "/")
            if not any(file_path.endswith(item) for item in wanted):
                continue
            current = strip_read_prefix(
                mcp.call(
                    "script_read",
                    {"studio_id": studio_id, "target_file": path, "datamodel_type": "Edit"},
                )
            )
            if current != entry["text"]:
                try_edit(mcp, studio_id, path, None, current, entry["text"])
                print("SYNC updated", path, flush=True)
            else:
                print("SYNC same", path, flush=True)
        source = mcp.call(
            "script_read",
            {
                "studio_id": studio_id,
                "target_file": "game.StarterPlayer.StarterPlayerScripts.client.TrainingView",
                "datamodel_type": "Edit",
            },
        )
        print("HAS_WANTS_RUN_AFTER", "wantsRun" in source, flush=True)
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        click = r"""
local player = game:GetService("Players").LocalPlayer
for _, inst in player.PlayerGui:GetDescendants() do
  if inst:IsA("GuiButton") and inst.Visible and (inst.Name == "DEPLOY" or inst.Text == "DEPLOY") then
    local pos, size = inst.AbsolutePosition, inst.AbsoluteSize
    return string.format("%.1f,%.1f", pos.X + size.X/2, pos.Y + size.Y/2)
  end
end
return "MISSING"
"""
        pos = mcp.call("execute_luau", {"code": click, "datamodel_type": "Client", "studio_id": studio_id})
        print("DEPLOY_POS", pos, flush=True)
        if pos != "MISSING":
            x, y = [float(v) for v in pos.split(",")]
            mcp.call(
                "user_mouse_input",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Client",
                    "actions": [
                        {"action": "moveTo", "x": x, "y": y},
                        {"action": "mouseButtonClick", "mouse_button": "left"},
                    ],
                },
            )
        time.sleep(4)
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "recapture_deploy"})
        print(save_capture(cap, EVIDENCE / "15_synced_deploy.png"), flush=True)
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "keyDown", "key_code": "W"}],
            },
        )
        time.sleep(0.8)
        state = mcp.call(
            "execute_luau",
            {
                "code": """
local h = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
local cam = workspace.CurrentCamera
return string.format("mode=%s speedwalk=%s fov=%s cam=%s", tostring(h and h:GetAttribute("VFMode")), tostring(h and h.WalkSpeed), tostring(cam and cam.FieldOfView), tostring(cam and cam.CameraType))
""",
                "datamodel_type": "Client",
                "studio_id": studio_id,
            },
        )
        print("HOLD_W", state, flush=True)
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "recapture_walk"})
        print(save_capture(cap, EVIDENCE / "16_synced_walk.png"), flush=True)
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "keyUp", "key_code": "W"}],
            },
        )
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        print("PLAY_STOPPED", flush=True)
        return 0
    except Exception as error:
        print("ERROR", error, flush=True)
        return 1
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
