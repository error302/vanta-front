#!/usr/bin/env python3
"""Inspect imported ZERO rest pose and lobby preview scripts. PlaceId 0 only. Does not save."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
LOG = Path(__file__).resolve().parent / "studio-inspect-source.log"

INSPECT = r"""
local assets = game.ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY")
local source = assets and assets:FindFirstChild("HumanZero")
local preview = game.StarterPlayer.StarterPlayerScripts:FindFirstChild("client")
	and game.StarterPlayer.StarterPlayerScripts.client:FindFirstChild("menu")
	and game.StarterPlayer.StarterPlayerScripts.client.menu:FindFirstChild("HumanZeroPreview")
local idle = preview and preview.Parent:FindFirstChild("ZeroMenuIdle")
local rows = {
	"placeId=" .. tostring(game.PlaceId),
	"name=" .. tostring(game.Name),
	"source=" .. tostring(source and source.ClassName),
	"previewScript=" .. tostring(preview and preview.ClassName),
	"idleScript=" .. tostring(idle and idle.ClassName),
}
if preview and preview:IsA("LuaSourceContainer") then
	local src = preview.Source
	table.insert(rows, "hangArms=" .. tostring(string.find(src, "hangArms", 1, true) ~= nil))
	table.insert(rows, "deg28=" .. tostring(string.find(src, "math.rad(-28)", 1, true) ~= nil or string.find(src, "math.rad(28)", 1, true) ~= nil))
end
if not source then
	return table.concat(rows, "\n")
end
local bones, meshes = {}, {}
for _, item in source:GetDescendants() do
	if item:IsA("Bone") then
		table.insert(bones, item.Name)
	elseif item:IsA("MeshPart") then
		table.insert(meshes, string.format("%s t=%.2f size=%s", item.Name, item.Transparency, tostring(item.Size)))
	end
end
table.sort(bones)
table.insert(rows, "bones=" .. table.concat(bones, ","))
table.insert(rows, "meshes=" .. table.concat(meshes, " | "))

local clone = source:Clone()
clone.Name = "ZERO_ARM_01_INSPECT"
clone.Parent = workspace
for _, item in clone:GetDescendants() do
	if item:IsA("BasePart") then
		item.Anchored = true
	end
	if item:IsA("Bone") then
		item.Transform = CFrame.identity
	end
end
clone:PivotTo(CFrame.new(0, 420, 0))
local function bone(name)
	return clone:FindFirstChild(name, true)
end
local hl, hr = bone("Hand.L"), bone("Hand.R")
local ual, uar = bone("UpperArm.L"), bone("UpperArm.R")
local pelvis = bone("Pelvis")
if hl and hr and pelvis then
	table.insert(rows, string.format(
		"rest span=%.3f HandL=%.3f,%.3f,%.3f HandR=%.3f,%.3f,%.3f pelvis=%.3f,%.3f,%.3f",
		math.abs(hl.WorldPosition.X - hr.WorldPosition.X),
		hl.WorldPosition.X, hl.WorldPosition.Y, hl.WorldPosition.Z,
		hr.WorldPosition.X, hr.WorldPosition.Y, hr.WorldPosition.Z,
		pelvis.WorldPosition.X, pelvis.WorldPosition.Y, pelvis.WorldPosition.Z
	))
end
if ual and uar then
	table.insert(rows, "rest UpperArm.L World=" .. tostring(ual.WorldCFrame.Position) .. " Transform=" .. tostring(ual.Transform))
	table.insert(rows, "rest UpperArm.R World=" .. tostring(uar.WorldCFrame.Position) .. " Transform=" .. tostring(uar.Transform))
end
clone:Destroy()
return table.concat(rows, "\n")
"""


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        log("STUDIOS=" + json.dumps(found))
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open")
            if "ZERO-ARM-01-work" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("ZERO-ARM-01-work studio missing: " + raw)
        sid = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "studio_id": sid,
                "datamodel_type": "Edit",
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")
        log("INSPECT=\n" + mcp.call("execute_luau", {"studio_id": sid, "datamodel_type": "Edit", "code": INSPECT}))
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
