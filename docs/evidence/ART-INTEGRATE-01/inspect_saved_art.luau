--!strict
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local path = assert(process.args[1], "rbxl")
local place = roblox.deserializePlace(fs.readFile(path))

local function dump(root: Instance, limit: number)
	local count = 0
	local function walk(inst: Instance, depth: number)
		if count >= limit then
			return
		end
		count += 1
		local extra = ""
		if inst:IsA("MeshPart") then
			local mesh = inst :: MeshPart
			extra = string.format(" MeshId=%s TextureID=%s Size=%s", mesh.MeshId, mesh.TextureID, tostring(mesh.Size))
		elseif inst:IsA("Animation") then
			extra = " AnimationId=" .. tostring((inst :: Animation).AnimationId)
		elseif inst.ClassName == "SurfaceAppearance" then
			local okColor, color = pcall(function()
				return (inst :: any).ColorMap
			end)
			local okNormal, normal = pcall(function()
				return (inst :: any).NormalMap
			end)
			extra = string.format(" ColorMap=%s NormalMap=%s", tostring(okColor and color), tostring(okNormal and normal))
		end
		print(string.rep(".", depth) .. inst.ClassName .. " " .. inst.Name .. extra)
		for _, child in inst:GetChildren() do
			walk(child, depth + 1)
		end
	end
	walk(root, 0)
end

local harbor = place.ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
local zero = place.ReplicatedStorage:FindFirstChild("VF_HumanZeroAssets_DEV_ONLY")
print("HARBOR_PRESENT=" .. tostring(harbor ~= nil))
print("ZERO_PRESENT=" .. tostring(zero ~= nil))
if harbor then
	print("HARBOR_TREE")
	dump(harbor, 80)
end
if zero then
	print("ZERO_TREE")
	dump(zero, 160)
end
