--!strict
-- Scan a local rbxl for approved lobby art instances. Read-only.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local path = assert(process.args[1], "rbxl path")
local place = roblox.deserializePlace(fs.readFile(path))

local needles = {
	"VF_CuratedHarborAssets_DEV_ONLY",
	"CuratedHarborLobby",
	"CuratedHarbor",
	"VF_HumanZero",
	"HumanZero",
	"ZERO_Dot",
	"VF_ZERO",
}

local function walk(inst: Instance, prefix: string)
	local name = inst.Name
	for _, needle in needles do
		if string.find(name, needle, 1, true) then
			print(prefix .. "/" .. name .. " [" .. inst.ClassName .. "]")
		end
	end
	if inst:IsA("MeshPart") then
		local meshId = (inst :: MeshPart).MeshId
		if string.find(meshId, "112379228547797", 1, true) or string.find(meshId, "117912996699104", 1, true) then
			print("MESHID " .. prefix .. "/" .. name .. " " .. meshId)
		end
	end
	for _, child in inst:GetChildren() do
		walk(child, prefix .. "/" .. name)
	end
end

print("FILE " .. path)
print("RS_CHILDREN")
for _, child in place.ReplicatedStorage:GetChildren() do
	print("  " .. child.Name .. " [" .. child.ClassName .. "]")
end
print("WS_CHILDREN")
for _, child in place.Workspace:GetChildren() do
	print("  " .. child.Name .. " [" .. child.ClassName .. "]")
end
walk(place, "")
print("DONE")
