#!/usr/bin/env python3
"""Capture the latest local lobby baseline. PlaceId 0 only. Never opens the live place."""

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
LOG = EVIDENCE / "studio-baseline.log"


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
        subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
        local = wait_for_local(mcp, PLACE.stem)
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

        try:
            actions = mcp.call("list_plugin_actions", {"studio_id": studio_id})
            (EVIDENCE / "plugin-actions.json").write_text(actions, encoding="utf-8")
            log("PLUGIN_ACTIONS_SAVED")
        except Exception as error:
            log("PLUGIN_ACTIONS_ERROR=" + str(error))

        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        time.sleep(12)
        log("BASELINE=\n" + mcp.call("execute_luau", {"code": STATE, "datamodel_type": "Client", "studio_id": studio_id}))
        cap = mcp.call_raw(
            "screen_capture",
            {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": "baseline_lobby"},
        )
        log(save_capture(cap, EVIDENCE / "00_baseline_lobby.png"))

        bones = mcp.call(
            "execute_luau",
            {
                "code": """
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
if not zero then return "NO_ZERO" end
local names = {}
for _, item in zero:GetDescendants() do
  if item:IsA("Bone") then table.insert(names, item.Name) end
end
table.sort(names)
return table.concat(names, ",")
""",
                "datamodel_type": "Client",
                "studio_id": studio_id,
            },
        )
        log("BONES=" + bones)
        fps = mcp.call(
            "execute_luau",
            {
                "code": """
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
""",
                "datamodel_type": "Client",
                "studio_id": studio_id,
            },
        )
        log("FPS=" + fps)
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
