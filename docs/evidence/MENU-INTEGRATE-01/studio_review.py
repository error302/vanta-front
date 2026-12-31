#!/usr/bin/env python3
"""Private local Studio menu review. Never opens the live place, never saves."""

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
EVIDENCE = Path(__file__).resolve().parent


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request(
            "tools/call", {"name": name, "arguments": arguments}, timeout=timeout
        )
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:1200]}")
        return result


def save_capture(result: dict, dest: Path) -> str:
    dest.parent.mkdir(parents=True, exist_ok=True)
    for item in result.get("content") or []:
        if not isinstance(item, dict):
            continue
        if item.get("type") == "image" and item.get("data"):
            dest.write_bytes(base64.b64decode(item["data"]))
            return f"saved image {dest.name} ({dest.stat().st_size} bytes)"
        text = item.get("text") or ""
        if text.startswith("{") and "data" in text:
            try:
                payload = json.loads(text)
            except json.JSONDecodeError:
                payload = None
            if isinstance(payload, dict) and payload.get("data"):
                dest.write_bytes(base64.b64decode(payload["data"]))
                return f"saved json image {dest.name} ({dest.stat().st_size} bytes)"
        if "base64" in text.lower() or len(text) > 2000:
            dest.with_suffix(".txt").write_text(text[:4000], encoding="utf-8")
    dest.with_suffix(".json").write_text(json.dumps(result)[:8000], encoding="utf-8")
    return f"no image payload for {dest.name}; wrote sidecar"


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    if isinstance(data, list):
        return data
    return data.get("studios", [])


def pick_local(entries: list[dict], needle: str) -> dict | None:
    for entry in entries:
        blob = json.dumps(entry).lower()
        if needle.lower() in blob and str(entry.get("placeId", 0)) in {"0", "None", ""}:
            return entry
        if needle.lower() in blob and entry.get("persistedToCloud") is False:
            return entry
    return None


def wait_for_local(mcp: ReviewMcp, needle: str, seconds: float = 90.0) -> dict:
    deadline = time.time() + seconds
    last: list[dict] = []
    while time.time() < deadline:
        last = studios(mcp)
        found = pick_local(last, needle)
        if found:
            return found
        time.sleep(2)
    raise McpError(f"local studio not listed for {needle}: {last}")


IDENTITY = """
return string.format(
  "placeId=%s gameId=%s name=%s isStudio=%s VF_Cyber=%s VF_Maps=%s curated=%s viewport=%s",
  tostring(game.PlaceId),
  tostring(game.GameId),
  tostring(game.Name),
  tostring(game:GetService("RunService"):IsStudio()),
  tostring(game.ReplicatedStorage:FindFirstChild("VF_Cyber") ~= nil),
  tostring(game.ServerStorage:FindFirstChild("VF_Maps") ~= nil),
  tostring(game.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY") ~= nil),
  tostring(workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize)
)
"""

MENU_PROBE = """
local player = game:GetService("Players").LocalPlayer
local gui = player and player:FindFirstChild("PlayerGui")
if not gui then
  return "NO_PLAYERGUI"
end
local names = {}
for _, child in gui:GetChildren() do
  table.insert(names, child.Name .. ":" .. child.ClassName)
end
local buttons = {}
for _, inst in gui:GetDescendants() do
  if inst:IsA("TextButton") and inst.Visible then
    table.insert(buttons, inst.Name .. "=" .. inst.Text)
  end
end
local cam = workspace.CurrentCamera
local lighting = game:GetService("Lighting")
return table.concat({
  "guis=" .. table.concat(names, ","),
  "buttons=" .. table.concat(buttons, " | "),
  "viewport=" .. tostring(cam and cam.ViewportSize),
  "brightness=" .. tostring(lighting.Brightness),
  "exposure=" .. tostring(lighting.ExposureCompensation),
  "clock=" .. tostring(lighting.ClockTime),
  "stage=" .. tostring(workspace:FindFirstChild("VF_LobbyStage") ~= nil),
  "curated=" .. tostring(workspace:FindFirstChild("VF_LobbyStage") and workspace.VF_LobbyStage:FindFirstChild("CuratedHarbor") ~= nil),
}, "\\n")
"""


def click_named(mcp: ReviewMcp, studio_id: str, text_or_name: str) -> str:
    code = f"""
local player = game:GetService("Players").LocalPlayer
local gui = player.PlayerGui
local target
for _, inst in gui:GetDescendants() do
  if inst:IsA("GuiButton") and inst.Visible then
    if inst.Name == {json.dumps(text_or_name)} or inst.Text == {json.dumps(text_or_name)} or string.find(inst.Text, {json.dumps(text_or_name)}, 1, true) then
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
    info = mcp.call(
        "execute_luau",
        {"code": code, "datamodel_type": "Client", "studio_id": studio_id},
    )
    if info.startswith("MISSING"):
        return info
    parts = info.split("|")
    if len(parts) != 5:
        return "BAD_HIT " + info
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
    return f"clicked {text_or_name} at {x:.1f},{y:.1f} ({parts[0]})"


def main() -> int:
    tag = sys.argv[1]
    place = Path(sys.argv[2]).resolve()
    log_path = EVIDENCE / f"studio-{tag}.log"
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    if not place.is_file():
        raise SystemExit(f"missing place {place}")
    mcp = ReviewMcp(MCP_BAT)
    launched = None
    try:
        before = studios(mcp)
        log("STUDIOS_BEFORE=" + json.dumps(before))
        for entry in before:
            if entry.get("placeId") == LIVE_PLACE:
                log("LIVE_PLACE_PRESENT_UNTOUCHED=true")
        local = pick_local(before, place.name)
        if local is None:
            log(f"LAUNCH {place}")
            launched = subprocess.Popen([str(STUDIO_EXE), str(place)])
            log(f"LAUNCH_PID={launched.pid}")
            local = wait_for_local(mcp, place.stem)
        studio_id = local["id"]
        log("LOCAL_STUDIO=" + json.dumps(local))
        if local.get("placeId") not in (0, None) and local.get("placeId") != 0:
            raise McpError(f"refusing non-zero PlaceId studio {local}")
        identity = mcp.call(
            "execute_luau",
            {"code": IDENTITY, "datamodel_type": "Edit", "studio_id": studio_id},
        )
        log("IDENTITY_EDIT=" + identity)
        if "placeId=0" not in identity:
            raise McpError("PlaceId is not 0; aborting")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        log("PLAY_STARTED")
        time.sleep(12)
        state = mcp.call("get_studio_state", {"studio_id": studio_id})
        log("STATE=" + state)
        probe = mcp.call(
            "execute_luau",
            {"code": MENU_PROBE, "datamodel_type": "Client", "studio_id": studio_id},
        )
        log("MENU_PROBE=\n" + probe)
        cap = mcp.call_raw(
            "screen_capture",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "capture_id": f"{tag}_play",
            },
        )
        log(save_capture(cap, EVIDENCE / f"{tag}_play.png"))
        tabs = ["LOADOUT", "OPERATORS", "CHALLENGES", "STORE", "SETTINGS", "PLAY"]
        for tab in tabs:
            try:
                log(click_named(mcp, studio_id, tab))
                time.sleep(0.6)
                cap = mcp.call_raw(
                    "screen_capture",
                    {
                        "studio_id": studio_id,
                        "datamodel_type": "Client",
                        "capture_id": f"{tag}_{tab.lower()}",
                    },
                )
                log(save_capture(cap, EVIDENCE / f"{tag}_{tab.lower()}.png"))
            except Exception as error:
                log(f"TAB_{tab}_ERROR={error}")
        try:
            log(click_named(mcp, studio_id, "CAREER"))
        except Exception as error:
            log(f"CAREER_CLICK_ERROR={error}")
        # Rank badge is the CAREER route.
        try:
            log(click_named(mcp, studio_id, "RankBadge"))
            time.sleep(0.6)
            cap = mcp.call_raw(
                "screen_capture",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Client",
                    "capture_id": f"{tag}_career",
                },
            )
            log(save_capture(cap, EVIDENCE / f"{tag}_career.png"))
            log(click_named(mcp, studio_id, "BACK"))
            time.sleep(0.5)
            cap = mcp.call_raw(
                "screen_capture",
                {
                    "studio_id": studio_id,
                    "datamodel_type": "Client",
                    "capture_id": f"{tag}_after_back",
                },
            )
            log(save_capture(cap, EVIDENCE / f"{tag}_after_back.png"))
        except Exception as error:
            log(f"CAREER_FLOW_ERROR={error}")
        console = mcp.call("get_console_output", {"studio_id": studio_id})
        (EVIDENCE / f"{tag}_console.txt").write_text(console, encoding="utf-8")
        log("CONSOLE_SAVED")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        log("PLAY_STOPPED")
    except Exception as error:
        log(f"ERROR={error}")
        log_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    log_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
