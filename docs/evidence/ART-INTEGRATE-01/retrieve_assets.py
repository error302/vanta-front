#!/usr/bin/env python3
"""Retrieve the two owner-approved private models into a local PlaceId 0 review file.

Never opens, saves, or publishes live place 85291622942077.
Never uploads, never changes permissions.
"""

from __future__ import annotations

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
PLACE = ROOT / "places" / "ART-INTEGRATE-01-review.rbxl"
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "retrieve.log"

HARBOR_ID = "112379228547797"
ZERO_ID = "117912996699104"


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 180.0) -> dict:
        result = self.request(
            "tools/call", {"name": name, "arguments": arguments}, timeout=timeout
        )
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:2000]}")
        return result


def text_of(result: dict) -> str:
    content = result.get("content") or []
    texts = [c.get("text", "") for c in content if isinstance(c, dict) and c.get("type") == "text"]
    return "\n".join(texts)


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


def wait_for_local(mcp: ReviewMcp, needle: str, seconds: float = 120.0) -> dict:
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
  "placeId=%s gameId=%s name=%s isStudio=%s curated=%s human=%s cyber=%s",
  tostring(game.PlaceId),
  tostring(game.GameId),
  tostring(game.Name),
  tostring(game:GetService("RunService"):IsStudio()),
  tostring(game.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY") ~= nil),
  tostring(game.ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY") ~= nil),
  tostring(game.ReplicatedStorage:FindFirstChild("VF_Cyber") ~= nil)
)
"""

INSPECT = """
local function summarize(root)
  if not root then
    return "MISSING"
  end
  local meshes, bones, anims, parts = 0, 0, 0, 0
  local names = {}
  for _, item in root:GetDescendants() do
    if item:IsA("MeshPart") then
      meshes += 1
    elseif item:IsA("Bone") then
      bones += 1
    elseif item:IsA("Animation") or item:IsA("AnimationController") or item:IsA("Animator") then
      anims += 1
    elseif item:IsA("BasePart") then
      parts += 1
    end
    if #names < 24 then
      table.insert(names, item.ClassName .. ":" .. item.Name)
    end
  end
  local cf, size = root:GetBoundingBox()
  return string.format(
    "class=%s name=%s children=%d meshes=%d bones=%d animLike=%d parts=%d size=%s pos=%s sample=%s",
    root.ClassName,
    root.Name,
    #root:GetChildren(),
    meshes,
    bones,
    anims,
    parts,
    tostring(size),
    tostring(cf.Position),
    table.concat(names, ",")
  )
end
local rs = game.ReplicatedStorage
local harborGroup = rs:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
local zeroGroup = rs:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY")
local harbor = harborGroup and (harborGroup:FindFirstChild("CuratedHarborLobby") or harborGroup:FindFirstChildWhichIsA("Model"))
local zero = zeroGroup and (zeroGroup:FindFirstChild("HumanZero") or zeroGroup:FindFirstChildWhichIsA("Model"))
return "HARBOR " .. summarize(harbor) .. "\\nZERO " .. summarize(zero)
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    if not PLACE.is_file():
        raise SystemExit(f"missing {PLACE}")
    mcp = ReviewMcp(MCP_BAT)
    try:
        before = studios(mcp)
        log("STUDIOS_BEFORE=" + json.dumps(before))
        for entry in before:
            if entry.get("placeId") == LIVE_PLACE:
                log("LIVE_PLACE_PRESENT_UNTOUCHED=true")
                raise McpError("live place is open; refusing to continue")
        local = pick_local(before, PLACE.name)
        if local is None:
            log(f"LAUNCH {PLACE}")
            launched = subprocess.Popen([str(STUDIO_EXE), str(PLACE)])
            log(f"LAUNCH_PID={launched.pid}")
            local = wait_for_local(mcp, PLACE.stem)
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

        for scope, query in (
            ("user", "112379228547797"),
            ("user", "Curated Harbor"),
            ("user", "117912996699104"),
            ("user", "ZERO"),
        ):
            try:
                raw = mcp.call(
                    "search_asset",
                    {
                        "studio_id": studio_id,
                        "scope": scope,
                        "assetType": "Model",
                        "query": query,
                    },
                    timeout=60,
                )
                log(f"SEARCH scope={scope} query={query} => {raw[:2500]}")
            except Exception as error:
                log(f"SEARCH_FAIL scope={scope} query={query} => {error}")

        # Isolated folders first so inserts never land in Workspace play.
        mcp.call(
            "execute_luau",
            {
                "code": """
local rs = game.ReplicatedStorage
local function ensure(name)
  local folder = rs:FindFirstChild(name)
  if not folder then
    folder = Instance.new("Folder")
    folder.Name = name
    folder.Parent = rs
  end
  return folder
end
ensure("VF_CuratedHarborAssets_DEV_ONLY")
ensure("VF_HumanZeroAssets_DEV_ONLY")
return "FOLDERS_READY"
""",
                "datamodel_type": "Edit",
                "studio_id": studio_id,
            },
        )

        inserts = (
            (HARBOR_ID, "CuratedHarborLobby", "game.ReplicatedStorage.VF_CuratedHarborAssets_DEV_ONLY"),
            (ZERO_ID, "HumanZero", "game.ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY"),
        )
        for asset_id, name, parent in inserts:
            try:
                raw = mcp.call(
                    "insert_asset",
                    {
                        "studio_id": studio_id,
                        "datamodel_type": "Edit",
                        "assetId": asset_id,
                        "assetName": name,
                        "assetType": "Model",
                        "parentPath": parent,
                    },
                    timeout=180,
                )
                log(f"INSERT_OK id={asset_id} name={name} => {raw[:2000]}")
            except Exception as error:
                log(f"INSERT_FAIL id={asset_id} name={name} => {error}")

        inspect = mcp.call(
            "execute_luau",
            {"code": INSPECT, "datamodel_type": "Edit", "studio_id": studio_id},
        )
        log("INSPECT=\n" + inspect)
        identity = mcp.call(
            "execute_luau",
            {"code": IDENTITY, "datamodel_type": "Edit", "studio_id": studio_id},
        )
        log("IDENTITY_AFTER=" + identity)
        save = mcp.call("save_place", {"studio_id": studio_id}, timeout=120)
        log("SAVE=" + save)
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
