#!/usr/bin/env python3
"""Retest walk health after Nova uses Encounter.Tuning damage. PlaceId 0 only."""

from __future__ import annotations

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
WANTED = {
    "src/client/ControlMath.luau",
    "src/client/TrainingView.luau",
    "src/shared/MovementConfig.luau",
    "src/shared/HarborPatrol.luau",
}


def studios(mcp: StudioMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


def wait_for_local(mcp: StudioMcp, needle: str) -> dict:
    deadline = time.time() + 120
    last: list[dict] = []
    while time.time() < deadline:
        last = studios(mcp)
        for entry in last:
            if needle.lower() in json.dumps(entry).lower():
                return entry
        time.sleep(2)
    raise McpError(f"studio not listed: {last}")


STATE = r"""
local player = game:GetService("Players").LocalPlayer
local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
return table.concat({
  "health=" .. tostring(hum and hum.Health),
  "mode=" .. tostring(hum and hum:GetAttribute("VFMode")),
  "walk=" .. tostring(hum and hum.WalkSpeed),
  "charge=" .. tostring(hum and hum:GetAttribute("VFCharge")),
  "pos=" .. tostring(root and root.Position),
}, "\n")
"""


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        if studios(mcp):
            raise McpError(f"Studio already open: {studios(mcp)}")
        subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
        local = wait_for_local(mcp, PLACE.stem)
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
        for path, entry in sorted(collect_local(load_mappings()).items()):
            file_path = str(entry["file"]).replace("\\", "/")
            if not any(file_path.endswith(item) for item in WANTED):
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
        print("AFTER_DEPLOY\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}), flush=True)
        mcp.call(
            "user_keyboard_input",
            {"studio_id": studio_id, "datamodel_type": "Client", "actions": [{"action": "keyDown", "key_code": "W"}]},
        )
        time.sleep(0.8)
        print("HOLD_W\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}), flush=True)
        mcp.call(
            "user_keyboard_input",
            {"studio_id": studio_id, "datamodel_type": "Client", "actions": [{"action": "keyUp", "key_code": "W"}]},
        )
        time.sleep(1.2)
        print("AFTER_WALK\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}), flush=True)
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
