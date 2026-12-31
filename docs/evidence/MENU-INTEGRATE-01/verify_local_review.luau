--!strict
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local reviewPath = assert(process.args[1], "review rbxl")
local sourcePath = assert(process.args[2], "source-only rbxl")
local review = roblox.deserializePlace(fs.readFile(reviewPath))
local source = roblox.deserializePlace(fs.readFile(sourcePath))

local function walk(root: Instance, prefix: string, out: { [string]: Instance })
	for _, child in root:GetChildren() do
		local path = prefix .. "/" .. child.Name
		out[path] = child
		walk(child, path, out)
	end
end

local reviewScripts: { [string]: Instance } = {}
local sourceScripts: { [string]: Instance } = {}
walk(review, "", reviewScripts)
walk(source, "", sourceScripts)

local matched = 0
local missing = 0
local mismatched = 0
for path, inst in sourceScripts do
	if inst:IsA("LuaSourceContainer") then
		local other = reviewScripts[path]
		if not other or not other:IsA("LuaSourceContainer") then
			missing += 1
			print("MISSING " .. path)
		elseif (other :: any).Source ~= (inst :: any).Source then
			mismatched += 1
			print("MISMATCH " .. path)
		else
			matched += 1
		end
	end
end

local cyber = review.ReplicatedStorage:FindFirstChild("VF_Cyber")
local maps = review.ServerStorage:FindFirstChild("VF_Maps")
local curated = review.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
print(string.format("SCRIPTS matched=%d missing=%d mismatched=%d", matched, missing, mismatched))
print("VF_Cyber=" .. tostring(cyber ~= nil))
print("VF_Maps=" .. tostring(maps ~= nil) .. " PreviewMap=" .. tostring(maps and maps:GetAttribute("PreviewMap")))
print("CuratedLobbyAssets=" .. tostring(curated ~= nil))
print("PlaceHint Name check is runtime-only")
