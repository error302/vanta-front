--!strict
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local p = roblox.deserializePlace(fs.readFile("places/ART-INTEGRATE-01-after-review.rbxl"))
local z = p.ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY.HumanZero
for _, d in z:GetDescendants() do
	if d:IsA("BasePart") then
		print(d.ClassName, d.Name, tostring(d.Size), "T=" .. tostring(d.Transparency))
	end
end
local wanted = {
	["139761370707618"] = true,
	["98672606901885"] = true,
	["132386093849809"] = true,
	["129040534455936"] = true,
	["97198140941291"] = true,
}
local function scan(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("MeshPart") then
			local mesh = d :: MeshPart
			for id in wanted do
				if string.find(mesh.MeshId, id, 1, true) or string.find(mesh.TextureID, id, 1, true) then
					print("HIT", d:GetFullName(), mesh.MeshId, mesh.TextureID)
				end
			end
		end
		if d.ClassName == "SurfaceAppearance" then
			local color = tostring((d :: any).ColorMap)
			local normal = tostring((d :: any).NormalMap)
			local metal = tostring((d :: any).MetalnessMap)
			local rough = tostring((d :: any).RoughnessMap)
			for id in wanted do
				if string.find(color, id, 1, true) or string.find(normal, id, 1, true) or string.find(metal, id, 1, true) or string.find(rough, id, 1, true) then
					print("SA_HIT", d:GetFullName(), color, normal, metal, rough)
				end
			end
		end
	end
end
scan(p.ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY)
scan(p.ReplicatedStorage.VF_CuratedHarborAssets_DEV_ONLY)
