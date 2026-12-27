--!strict
-- Clone-only. All five renderers share the same UVs and material choices.
-- Approved templates live outside CyberZero so the rig enumerator never sees them.
local white = Color3.new(1, 1, 1)
local glassTint = Color3.fromHex("AFC6CB")
local weaveTint = Color3.fromHex("A4B5BD")
local gloveTint = Color3.fromHex("838C91")

return function(mesh: MeshPart, library: Instance?)
	local gun = mesh.Name == "ARC7"
	local glove = string.match(mesh.Name, "Hand$") or string.match(mesh.Name, "Foot$")
	local dark = if gun then "354048" elseif glove then "171E23" else "27323D"
	local tint = if gun then glassTint elseif glove then gloveTint else weaveTint
	mesh.Material = if gun then Enum.Material.Metal elseif glove then Enum.Material.Leather else Enum.Material.Fabric

	-- Never delete or replace an artist-authored surface. Map IDs are Studio-only.
	local surface = mesh:FindFirstChildOfClass("SurfaceAppearance")
	if not surface then
		local finishes = library and library:FindFirstChild("Finishes")
		local template = finishes and finishes:FindFirstChild(if gun then "ARC7" else "CyberZero")
		if template and template:IsA("SurfaceAppearance") and template:GetAttribute("VFApproved") == true then
			local copy = template:Clone()
			copy.Parent = mesh
			surface = copy
		end
	end
	if surface then
		mesh.Color = white
		if surface:GetAttribute("VFApproved") == true then
			surface.Color = white
		else
			surface.Color = tint
		end
	else
		mesh.Color = if mesh.TextureID ~= "" then tint else Color3.fromHex(dark)
	end
end
