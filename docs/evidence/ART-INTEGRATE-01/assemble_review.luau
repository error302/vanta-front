--!strict
-- Assemble a private local review place: keep art from the donor review place
-- and replace only the Rojo-managed source folders. Never writes the live place.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local basePath = assert(process.args[1], "base rbxl")
local sourcePath = assert(process.args[2], "source-only rbxl")
local outPath = assert(process.args[3], "output rbxl")

assert(fs.isFile(basePath), "missing base place")
assert(fs.isFile(sourcePath), "missing source-only place")
assert(not fs.isFile(outPath), "refusing to overwrite existing review place")

local base = roblox.deserializePlace(fs.readFile(basePath))
local source = roblox.deserializePlace(fs.readFile(sourcePath))

local function replaceChild(parent: Instance, name: string, donorParent: Instance)
	local existing = parent:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local donor = donorParent:FindFirstChild(name)
	assert(donor, "source missing " .. name)
	donor:Clone().Parent = parent
end

replaceChild(base.ReplicatedFirst, "VantaStartup", source.ReplicatedFirst)
replaceChild(base.ReplicatedStorage, "shared", source.ReplicatedStorage)
replaceChild(base.ServerScriptService, "server", source.ServerScriptService)
replaceChild(base.StarterPlayer.StarterPlayerScripts, "client", source.StarterPlayer.StarterPlayerScripts)
replaceChild(base.StarterGui, "ui", source.StarterGui)

local maps = base.ServerStorage:FindFirstChild("VF_Maps")
if maps then
	maps:Destroy()
end
local donorMaps = source.ServerStorage:FindFirstChild("VF_Maps")
assert(donorMaps, "source missing VF_Maps")
donorMaps:Clone().Parent = base.ServerStorage

fs.writeFile(outPath, roblox.serializePlace(base))
print("WROTE " .. outPath)
print("CURATED=" .. tostring(base.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY") ~= nil))
print("HUMAN=" .. tostring(base.ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY") ~= nil))
print("CYBER=" .. tostring(base.ReplicatedStorage:FindFirstChild("VF_Cyber") ~= nil))
