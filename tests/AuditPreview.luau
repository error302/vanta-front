-- DEV_ONLY. Compare the saved Studio artifact, GLBs and Blender rest pose without opening an editor.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local out = "docs/evidence/A-00-B/"
local source = serde.decode("json", fs.readFile(out .. "blender.json"))
local tag = require("@lune/process").args[1] or "M1-04-F"
assert(tag:match("^[%w_-]+$"), "Invalid local build tag")
local place = roblox.deserializePlace(fs.readFile("places/Vanta-Studio-" .. tag .. ".rbxl"))
local folder = place.ReplicatedStorage.VF_Cyber
local rigSource = place.StarterPlayer.StarterPlayerScripts.client.CyberRig.Source
local function normalize(s)
	return (s:gsub("\r", ""):gsub("%s+$", ""))
end
assert(normalize(rigSource) == normalize(fs.readFile("src/client/CyberRig.luau")), "Rig differs from checkout")
local rig = luau.load("return function(Vector3,CFrame)\n" .. rigSource .. "\nend")()(roblox.Vector3, roblox.CFrame)
local bones = {}
for _, bone in source.armatures.ZERO do
	bones[bone.name] = bone
end
local report = { pivots = {}, meshes = {} }
assert(#rig.links == 15 and #source.armatures.ZERO == 15, "Expected 15 joints")
local function xyz(v)
	return { v.X, v.Y, v.Z }
end
for _, link in rig.links do
	local b = assert(bones[link.name], "Missing bone " .. link.name)
	assert((b.parent or "") == link.parent, link.name .. " parent mismatch")
	local m = b.rest
	local pos = roblox.Vector3.new(m[1][4], m[3][4], -m[2][4])
	report.pivots[link.name] =
		{ parent = link.parent, fit = xyz(pos), runtime = xyz(link.pivot), distance = (pos - link.pivot).Magnitude }
	bones[link.name] = nil
end
assert(next(bones) == nil, "Unused bones")
local meshes = {}
for _, x in folder:GetDescendants() do
	if x:IsA("MeshPart") then
		assert(not meshes[x.Name], "Duplicate " .. x.Name)
		meshes[x.Name] = x
	end
end
for _, name in { "ARC7", "CyberZero" } do
	local raw = fs.readFile("assets/exports/" .. name .. ".glb")
	local g = serde.decode("json", raw:sub(21, 20 + string.unpack("<I4", raw, 13)))
	assert(not g.skins and not g.animations, "Reassess static preview contract")
	local total = 0
	for _, node in g.nodes do
		local n = node.name
		local mesh = assert(meshes[n], "Missing Studio mesh " .. n)
		local item = source.meshes[n]
		local prim = g.meshes[node.mesh + 1].primitives[1]
		local bounds = g.accessors[prim.attributes.POSITION + 1]
		local tris = g.accessors[prim.indices + 1].count / 3
		assert(tris == item.triangles, n .. " triangle drift")
		local size = (roblox.Vector3.new(unpack(bounds.max)) - roblox.Vector3.new(unpack(bounds.min))) / 0.28
		local b = item.local_size_xyz
		assert((size - roblox.Vector3.new(b[1], b[3], b[2])).Magnitude < 0.001, n .. " GLB bounds drift")
		assert((size - mesh.Size).Magnitude < 0.001, n .. " Studio bounds drift")
		assert(mesh.MeshId ~= "" and mesh.TextureID ~= "", n .. " missing reference")
		report.meshes[n] =
			{ glb = xyz(size), studio = xyz(mesh.Size), delta = (size - mesh.Size).Magnitude, triangles = tris }
		total += tris
		meshes[n] = nil
	end
	print(name, total)
end
assert(next(meshes) == nil, "Unexpected meshes")
fs.writeFile(out .. "comparison.json", serde.encode("json", report, true) .. "\n")
