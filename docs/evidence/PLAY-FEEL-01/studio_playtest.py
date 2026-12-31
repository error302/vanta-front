#!/usr/bin/env python3
"""Local PlaceId 0 playtest: lobby, deploy, move, stop, fire. Never opens the live place."""

from __future__ import annotations

import base64
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

STUDIO_EXE = (
    Path.home()
    / "AppData/Local/Roblox/Versions/version-f4c79f07a7ec40d0/RobloxStudioBeta.exe"
)
LIVE_PLACE = 85291622942077
PLACE = ROOT / "places" / "ART-INTEGRATE-01-lobby-review.rbxl"
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-playtest.log"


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
    dest.parent.mkdir(parents=True, exist_ok=True)
    for item in result.get("content") or []:
        if isinstance(item, dict) and item.get("type") == "image" and item.get("data"):
            dest.write_bytes(base64.b64decode(item["data"]))
            return f"saved {dest.name} ({dest.stat().st_size} bytes)"
        text = (item.get("text") or "") if isinstance(item, dict) else ""
        if text.startswith("{") and "data" in text:
            try:
                payload = json.loads(text)
            except json.JSONDecodeError:
                payload = None
            if isinstance(payload, dict) and payload.get("data"):
                dest.write_bytes(base64.b64decode(payload["data"]))
                return f"saved {dest.name} ({dest.stat().st_size} bytes)"
    dest.with_suffix(".json").write_text(json.dumps(result)[:4000], encoding="utf-8")
    return f"no image for {dest.name}"


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    if isinstance(data, list):
        return data
    return data.get("studios", [])


def wait_for_local(mcp: ReviewMcp, needle: str, seconds: float = 120.0) -> dict:
    deadline = time.time() + seconds
    last: list[dict] = []
    while time.time() < deadline:
        last = studios(mcp)
        for entry in last:
            blob = json.dumps(entry).lower()
            if needle.lower() in blob and str(entry.get("placeId", 0)) in {"0", "None", ""}:
                return entry
        time.sleep(2)
    raise McpError(f"local studio not listed for {needle}: {last}")


def click_named(mcp: ReviewMcp, studio_id: str, text_or_name: str) -> str:
    code = f"""
local player = game:GetService("Players").LocalPlayer
local gui = player.PlayerGui
local target
for _, inst in gui:GetDescendants() do
  if inst:IsA("GuiButton") and inst.Visible then
    if inst.Name == {json.dumps(text_or_name)} or inst.Text == {json.dumps(text_or_name)} then
      target = inst
      break
    end
  end
end
if not target then
  return "MISSING " .. {json.dumps(text_or_name)}
end
local pos = target.AbsolutePosition
local size = target.AbsoluteSize
return string.format("%s|%.1f|%.1f|%.1f|%.1f", target:GetFullName(), pos.X, pos.Y, size.X, size.Y)
"""
    info = mcp.call("execute_luau", {"code": code, "datamodel_type": "Client", "studio_id": studio_id})
    if info.startswith("MISSING"):
        return info
    parts = info.split("|")
    x = float(parts[1]) + float(parts[3]) / 2
    y = float(parts[2]) + float(parts[4]) / 2
    mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [
                {"action": "moveTo", "x": x, "y": y},
                {"action": "mouseButtonClick", "mouse_button": "left"},
                {"action": "wait", "wait_time_ms": 400},
            ],
        },
    )
    return f"clicked {text_or_name} at {x:.1f},{y:.1f}"


STATE = r"""
local player = game:GetService("Players").LocalPlayer
local char = player.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
local root = char and char:FindFirstChild("HumanoidRootPart")
local cam = workspace.CurrentCamera
local menu = player.PlayerGui:FindFirstChild("VF_Menu")
return table.concat({
  "placeId=" .. tostring(game.PlaceId),
  "viewport=" .. tostring(cam and cam.ViewportSize),
  "menuEnabled=" .. tostring(menu and menu.Enabled),
  "deployed=" .. tostring(player:GetAttribute("VFDeployed")),
  "training=" .. tostring(player:GetAttribute("VF_Training")),
  "health=" .. tostring(hum and hum.Health),
  "walk=" .. tostring(hum and hum.WalkSpeed),
  "mode=" .. tostring(hum and hum:GetAttribute("VFMode")),
  "move=" .. tostring(hum and hum.MoveDirection.Magnitude),
  "speed=" .. tostring(root and Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude),
  "pos=" .. tostring(root and root.Position),
  "camType=" .. tostring(cam and cam.CameraType),
  "fov=" .. tostring(cam and cam.FieldOfView),
  "combat=" .. tostring(player:GetAttribute("VFCombat")),
  "weapon=" .. tostring(hum and hum:GetAttribute("VFWeapon")),
  "charge=" .. tostring(hum and hum:GetAttribute("VFCharge")),
  "capacity=" .. tostring(hum and hum:GetAttribute("VFCapacity")),
  "reserve=" .. tostring(hum and hum:GetAttribute("VFReserve")),
}, "\n")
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
        for entry in before:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
        if before:
            raise McpError(f"Studio already open: {before}")
        log(f"LAUNCH {PLACE}")
        subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
        local = wait_for_local(mcp, PLACE.stem)
        studio_id = local["id"]
        log("LOCAL_STUDIO=" + json.dumps(local))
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
        log("PLAY_STARTED")
        time.sleep(12)
        log("LOBBY=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "lobby"})
        log(save_capture(cap, EVIDENCE / "01_lobby.png"))
        log(click_named(mcp, studio_id, "DEPLOY"))
        time.sleep(4)
        log("AFTER_DEPLOY=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "deployed"})
        log(save_capture(cap, EVIDENCE / "02_deployed.png"))

        # Hold W, then release, sampling planar speed.
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "keyDown", "key_code": "W"}],
            },
        )
        time.sleep(0.8)
        log("HOLD_W=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "hold_w"})
        log(save_capture(cap, EVIDENCE / "03_hold_w.png"))
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "keyUp", "key_code": "W"}],
            },
        )
        time.sleep(0.15)
        log("RELEASE_150MS=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        time.sleep(0.55)
        log("RELEASE_700MS=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "stopped"})
        log(save_capture(cap, EVIDENCE / "04_after_stop.png"))

        viewport = mcp.call(
            "execute_luau",
            {
                "code": "local cam = workspace.CurrentCamera; return string.format('%.1f,%.1f', cam.ViewportSize.X/2, cam.ViewportSize.Y/2)",
                "datamodel_type": "Client",
                "studio_id": studio_id,
            },
        )
        cx, cy = [float(part) for part in viewport.split(",")]
        log(f"CENTER={cx},{cy}")
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "moveTo", "x": cx, "y": cy},
                    {"action": "mouseButtonDown", "mouse_button": "right"},
                    {"action": "wait", "wait_time_ms": 600},
                ],
            },
        )
        log("ADS=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "ads"})
        log(save_capture(cap, EVIDENCE / "05_ads.png"))
        mcp.call(
            "user_mouse_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "moveTo", "x": cx, "y": cy},
                    {"action": "mouseButtonClick", "mouse_button": "left"},
                    {"action": "wait", "wait_time_ms": 250},
                    {"action": "mouseButtonUp", "mouse_button": "right"},
                ],
            },
        )
        time.sleep(0.3)
        log("AFTER_FIRE=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "fire"})
        log(save_capture(cap, EVIDENCE / "06_after_fire.png"))

        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [
                    {"action": "keyPress", "key_code": "V"},
                    {"action": "wait", "wait_time_ms": 400},
                ],
            },
        )
        log("AFTER_V=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "tps"})
        log(save_capture(cap, EVIDENCE / "07_after_v.png"))
        for i in range(8):
            time.sleep(1.0)
            log(f"WAIT_{i+1}=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw("screen_capture", {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "late"})
        log(save_capture(cap, EVIDENCE / "09_late_fight.png"))

        console = mcp.call("get_console_output", {"studio_id": studio_id})
        (EVIDENCE / "console.txt").write_text(console, encoding="utf-8")
        log("CONSOLE_SAVED")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        log("PLAY_STOPPED")
    except Exception as error:
        log(f"ERROR={error}")
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
