#!/usr/bin/env python3
"""RECOVERY-01 after capture. Local PlaceId 0 only. Never opens the live place."""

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
LIVE_PLACE = 85291622942077
PLACE = ROOT / "places" / "RECOVERY-01-review.rbxl"
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-after.log"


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
    return data if isinstance(data, list) else data.get("studios", [])


def wait_for_local(mcp: ReviewMcp, needle: str) -> dict:
    deadline = time.time() + 150
    last: list[dict] = []
    while time.time() < deadline:
        last = studios(mcp)
        for entry in last:
            blob = json.dumps(entry).lower()
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            if needle.lower() in blob:
                return entry
        time.sleep(2)
    raise McpError(f"studio not listed: {last}")


def luau(mcp: ReviewMcp, studio_id: str, code: str, dm: str = "Client") -> str:
    return mcp.call(
        "execute_luau",
        {"code": code, "datamodel_type": dm, "studio_id": studio_id},
        timeout=60,
    )


def click(mcp: ReviewMcp, studio_id: str, path: str) -> str:
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "instance_path": path, "mouse_button": "left"}],
        },
    )


STATE = r"""
local player = game:GetService("Players").LocalPlayer
local cam = workspace.CurrentCamera
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local harbor = stage and stage:FindFirstChild("CuratedHarbor")
local cf, size
if zero and zero:IsA("Model") then
  cf, size = zero:GetBoundingBox()
end
local bones = 0
if zero then
  for _, item in zero:GetDescendants() do
    if item:IsA("Bone") then bones += 1 end
  end
end
local user = game:GetService("UserInputService")
return table.concat({
  "placeId=" .. tostring(game.PlaceId),
  "viewport=" .. tostring(cam and cam.ViewportSize),
  "fov=" .. tostring(cam and cam.FieldOfView),
  "cam=" .. tostring(cam and cam.CFrame.Position),
  "zero=" .. tostring(zero ~= nil),
  "zeroPreview=" .. tostring(stage and stage:GetAttribute("ZeroPreview")),
  "idle=" .. tostring(zero and zero:GetAttribute("IdlePlayback")),
  "bones=" .. tostring(bones),
  "zeroSize=" .. tostring(size),
  "zeroPos=" .. tostring(cf and cf.Position),
  "harbor=" .. tostring(harbor ~= nil),
  "curated=" .. tostring(stage and stage:GetAttribute("CuratedHarbor")),
  "menu=" .. tostring(player.PlayerGui:FindFirstChild("VF_Menu") and player.PlayerGui.VF_Menu.Enabled),
  "menuOpen=" .. tostring(player:GetAttribute("VFMenuOpen")),
  "mouseIcon=" .. tostring(user.MouseIconEnabled),
  "mouseBehavior=" .. tostring(user.MouseBehavior),
}, "\n")
"""

BONES = r"""
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not zero then return "NO_ZERO" end
local rows = {}
for _, item in zero:GetDescendants() do
  if item:IsA("Bone") then
    local rx, ry, rz = item.Transform:ToEulerAnglesYXZ()
    local world = item.WorldPosition
    table.insert(rows, string.format("%s t=%.1f,%.1f,%.1f w=%.2f,%.2f,%.2f", item.Name, math.deg(rx), math.deg(ry), math.deg(rz), world.X, world.Y, world.Z))
  end
end
table.sort(rows)
return table.concat(rows, "\n")
"""

GUI = r"""
local player = game:GetService("Players").LocalPlayer
local gui = player.PlayerGui:FindFirstChild("VF_Menu")
if not gui then return "NO_MENU" end
local names = {}
for _, item in gui:GetDescendants() do
  if item:IsA("GuiButton") and item.Visible then
    table.insert(names, item:GetFullName() .. " text=" .. tostring((item :: any).Text))
  end
end
table.sort(names)
return table.concat(names, "\n")
"""

FPS = r"""
local samples = {}
local t0 = os.clock()
while os.clock() - t0 < 2 do
  table.insert(samples, 1 / math.max(1e-4, game:GetService("RunService").RenderStepped:Wait()))
end
table.sort(samples)
local sum = 0
for _, v in samples do sum += v end
local avg = sum / #samples
local p95 = samples[math.max(1, math.floor(#samples * 0.05))]
return string.format("n=%d avgFps=%.2f p95LowFps=%.2f avgMs=%.2f", #samples, avg, p95, 1000 / avg)
"""

WAIT_LOBBY = r"""
local player = game:GetService("Players").LocalPlayer
local t0 = os.clock()
while os.clock() - t0 < 12 do
  if player:GetAttribute("VFMenuOpen") == true and player.PlayerGui:FindFirstChild("VF_Menu") and player.PlayerGui.VF_Menu.Enabled then
    return "LOBBY"
  end
  task.wait(0.2)
end
return "TIMEOUT menuOpen=" .. tostring(player:GetAttribute("VFMenuOpen"))
"""

WAIT_PRACTICE = r"""
local player = game:GetService("Players").LocalPlayer
local t0 = os.clock()
while os.clock() - t0 < 16 do
  local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
  local ready = player:GetAttribute("VFDeployReady")
  if player:GetAttribute("VFMenuOpen") ~= true and ready ~= nil and ready ~= false and h and h.Health > 0 then
    return string.format("PRACTICE health=%s ready=%s", tostring(h.Health), tostring(ready))
  end
  task.wait(0.2)
end
return "TIMEOUT menuOpen=" .. tostring(player:GetAttribute("VFMenuOpen")) .. " deployReady=" .. tostring(player:GetAttribute("VFDeployReady"))
"""

MOVE_START = r"""
local player = game:GetService("Players").LocalPlayer
local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
if not root then return "NO_ROOT" end
return string.format("%.3f,%.3f,%.3f", root.Position.X, root.Position.Y, root.Position.Z)
"""

FIND_BUTTON = r"""
local needle = "NEEDLE"
local player = game:GetService("Players").LocalPlayer
for _, item in player.PlayerGui:GetDescendants() do
  if item:IsA("GuiButton") and item.Visible and (item.Name == needle or item.Text == needle) then
    return item:GetFullName():gsub("^Players%.[^%.]+%.PlayerGui", "LocalPlayer.PlayerGui")
  end
end
return "MISSING " .. needle
"""


def capture(mcp: ReviewMcp, studio_id: str, capture_id: str, dest: Path) -> str:
    raw = mcp.call_raw(
        "screen_capture",
        {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": capture_id},
    )
    return save_capture(raw, dest)


def try_device(mcp: ReviewMcp, studio_id: str, log) -> None:
    try:
        mcp.call(
            "open_plugin",
            {
                "studio_id": studio_id,
                "plugin_id": "DeviceEmulation",
                "plugin_type": "Feature",
                "item_id": "Toggle",
                "data_model": "Standalone",
                "open": True,
            },
        )
        mcp.call(
            "open_plugin",
            {
                "studio_id": studio_id,
                "plugin_id": "DeviceEmulation",
                "plugin_type": "Feature",
                "item_id": "ShowToolbar",
                "data_model": "Standalone",
                "open": True,
            },
        )
        log("DEVICE_SIM_OPENED")
    except Exception as error:
        log("DEVICE_SIM_OPEN_ERROR=" + str(error))
        return
    try:
        guis = mcp.call("list_plugin_guis", {"studio_id": studio_id})
        (EVIDENCE / "plugin-guis.json").write_text(guis, encoding="utf-8")
        log("PLUGIN_GUIS=" + guis[:1500])
    except Exception as error:
        log("PLUGIN_GUIS_ERROR=" + str(error))
    try:
        dump = luau(
            mcp,
            studio_id,
            r"""
local ok, service = pcall(function()
  return game:GetService("PluginGuiService")
end)
if not ok or not service then
  return "NO_PLUGIN_GUI_SERVICE"
end
local rows = {}
for _, gui in service:GetChildren() do
  table.insert(rows, "GUI " .. gui.Name .. " title=" .. tostring(gui.Title) .. " enabled=" .. tostring(gui.Enabled))
  for _, item in gui:GetDescendants() do
    if item:IsA("GuiObject") then
      local text = ""
      if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
        text = item.Text
      end
      table.insert(rows, string.format("%s %s text=%s pos=%s size=%s", item.ClassName, item:GetFullName(), text, tostring(item.AbsolutePosition), tostring(item.AbsoluteSize)))
    end
  end
end
return table.concat(rows, "\n")
""",
            "Edit",
        )
        (EVIDENCE / "device-gui.txt").write_text(dump, encoding="utf-8")
        log("DEVICE_GUI_DUMPED")
    except Exception as error:
        log("DEVICE_GUI_ERROR=" + str(error))
    try:
        raw = mcp.call_raw(
            "capture_plugin_gui",
            {
                "studio_id": studio_id,
                "plugin_gui_id": "rplg_sabuiltin_DeviceSimulatorToolbar.rbxm_DeviceSimulatorToolbar",
            },
        )
        log(save_capture(raw, EVIDENCE / "device-toolbar.png"))
    except Exception as error:
        log("DEVICE_TOOLBAR_CAPTURE_ERROR=" + str(error))


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    studio_id = ""
    try:
        before = studios(mcp)
        log("STUDIOS_BEFORE=" + json.dumps(before))
        for entry in before:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
        if not before:
            subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            log("LAUNCHED_STUDIO")
        elif not any(PLACE.stem.lower() in json.dumps(entry).lower() for entry in before):
            raise McpError(f"unexpected Studio session: {before}")
        local = wait_for_local(mcp, PLACE.stem)
        studio_id = local["id"]
        ident = luau(
            mcp,
            studio_id,
            'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
            "Edit",
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")

        updated = 0
        same = 0
        for path, entry in sorted(collect_local(load_mappings()).items()):
            try:
                current = strip_read_prefix(
                    mcp.call(
                        "script_read",
                        {"studio_id": studio_id, "target_file": path, "datamodel_type": "Edit"},
                    )
                )
            except McpError as error:
                log(f"SYNC missing {path} {error}")
                continue
            if current != entry["text"]:
                try_edit(mcp, studio_id, path, None, current, entry["text"])
                updated += 1
                log("SYNC updated " + path)
            else:
                same += 1
        log(f"SYNC same={same} updated={updated}")

        try_device(mcp, studio_id, log)

        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        log("AFTER_STATE=\n" + luau(mcp, studio_id, STATE))
        log(capture(mcp, studio_id, "after_lobby", EVIDENCE / "10_after_lobby.png"))
        log("BONES=\n" + luau(mcp, studio_id, BONES))
        log("GUI=\n" + luau(mcp, studio_id, GUI))
        log("FPS_LOBBY=" + luau(mcp, studio_id, FPS))

        for dest, shot in (
            ("loadout", "11_loadout.png"),
            ("operators", "12_operators.png"),
            ("settings", "13_settings.png"),
        ):
            try:
                click(mcp, studio_id, f"LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_{dest}")
                time.sleep(1.2)
                log(f"TAB_{dest}=" + luau(mcp, studio_id, "return tostring(game.Players.LocalPlayer:GetAttribute('VFMenuOpen'))"))
                log(capture(mcp, studio_id, dest, EVIDENCE / shot))
            except Exception as error:
                log(f"TAB_{dest}_ERROR=" + str(error))
        try:
            back = luau(mcp, studio_id, FIND_BUTTON.replace("NEEDLE", "Back"))
            log("SETTINGS_BACK_PATH=" + back)
            if back.startswith("LocalPlayer"):
                click(mcp, studio_id, back)
                time.sleep(0.8)
        except Exception as error:
            log("SETTINGS_BACK_ERROR=" + str(error))
        try:
            click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play")
            time.sleep(1.0)
            log(capture(mcp, studio_id, "play_return", EVIDENCE / "14_play_after_tabs.png"))
        except Exception as error:
            log("PLAY_TAB_ERROR=" + str(error))

        for loop in range(1, 4):
            log(f"LOOP_{loop}_START")
            try:
                click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.Briefing.OpenPlaylist")
                time.sleep(0.6)
                click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.PlaylistOverlay.Map_TrainingFacility")
                time.sleep(0.4)
                click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.PlaylistOverlay.ClosePlaylist")
                time.sleep(0.4)
            except Exception as error:
                log(f"LOOP_{loop}_PRACTICE_SELECT_ERROR=" + str(error))
            try:
                click(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.Btn_DEPLOY")
            except Exception as error:
                log(f"LOOP_{loop}_DEPLOY_CLICK_ERROR=" + str(error))
            time.sleep(2)
            log(f"LOOP_{loop}_PRACTICE=" + luau(mcp, studio_id, WAIT_PRACTICE))
            log(f"LOOP_{loop}_CURSOR=" + luau(mcp, studio_id, STATE))
            log(capture(mcp, studio_id, f"practice_{loop}", EVIDENCE / f"2{loop}_practice.png"))
            try:
                start = luau(mcp, studio_id, MOVE_START)
                mcp.call(
                    "user_keyboard_input",
                    {
                        "studio_id": studio_id,
                        "datamodel_type": "Client",
                        "actions": [
                            {"action": "keyDown", "key_code": "W"},
                            {"action": "wait", "wait_time_ms": 500},
                            {"action": "keyUp", "key_code": "W"},
                        ],
                    },
                )
                time.sleep(0.3)
                finish = luau(mcp, studio_id, MOVE_START)
                log(f"LOOP_{loop}_MOVE start={start} end={finish}")
            except Exception as error:
                log(f"LOOP_{loop}_MOVE_ERROR=" + str(error))
            mcp.call(
                "user_keyboard_input",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Client",
                    "actions": [{"action": "keyPress", "key_code": "F2"}],
                },
            )
            time.sleep(0.8)
            log(capture(mcp, studio_id, f"pause_{loop}", EVIDENCE / f"2{loop}_pause.png"))
            try:
                leave = luau(mcp, studio_id, FIND_BUTTON.replace("NEEDLE", "Leave"))
                log(f"LOOP_{loop}_LEAVE_PATH=" + leave)
                if leave.startswith("LocalPlayer"):
                    click(mcp, studio_id, leave)
                    time.sleep(0.5)
                    click(mcp, studio_id, leave)
            except Exception as error:
                log(f"LOOP_{loop}_LEAVE_ERROR=" + str(error))
            time.sleep(2)
            log(f"LOOP_{loop}_LOBBY=" + luau(mcp, studio_id, WAIT_LOBBY))
            log(f"LOOP_{loop}_LOBBY_STATE=\n" + luau(mcp, studio_id, STATE))
            log(capture(mcp, studio_id, f"return_{loop}", EVIDENCE / f"2{loop}_return.png"))

        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        log("PLAY_STOPPED")
        saved = mcp.call("save_place", {"studio_id": studio_id}, timeout=120)
        log("SAVE=" + saved)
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
