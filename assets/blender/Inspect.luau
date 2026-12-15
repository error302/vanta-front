--!strict
-- DEV_ONLY Edit-mode inspection. No asset IDs, dynamic collision or player data.
local service = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local data: { [string]: string } = require(script.Parent:WaitForChild("BlenderData"))
local colors = {
	"0C1016",
	"232832",
	"464B55",
	"D7E2EA",
	"E42342",
	"98051A",
	"081121",
	"FB0D28",
	"F59832",
	"181B22",
	"FFF3C9",
	"663B2D",
	"100E13",
	"482222",
	"824839",
	"22171A",
	"30353F",
	"70021A",
}
type Piece = { part: MeshPart, offset: CFrame, joint: string, mesh: EditableMesh }
local function decode(name: string, parts: { Piece }, owned: { EditableMesh })
	local bytes = encoding:Base64Decode(buffer.fromstring(data[name]))
	local nv = buffer.readu16(bytes, 0)
	local nt = buffer.readu16(bytes, 2)
	assert(buffer.len(bytes) == 4 + nv * 6 + nt * 7, "Invalid Blender geometry")
	for _, glow in { false, true } do
		local mesh: EditableMesh? = nil
		local positions: { [number]: number } = {}
		local normals: { [number]: number } = {}
		local palette: { [number]: number } = {}
		for i = 0, nt - 1 do
			local base = 4 + nv * 6 + i * 7
			local material = buffer.readu8(bytes, base + 6) + 1
			if glow ~= (material == 8 or material == 11) then
				continue
			end
			if not mesh then
				mesh = service:CreateEditableMesh()
				assert(mesh, "Mesh memory unavailable")
				table.insert(owned, mesh)
			end
			local m = mesh :: EditableMesh
			local ids = {}
			local ns = {}
			for k = 0, 2 do
				local index = buffer.readu16(bytes, base + 2 * k)
				if not positions[index] then
					local off = 4 + index * 6
					positions[index] = m:AddVertex(
						Vector3.new(
							buffer.readi16(bytes, off),
							buffer.readi16(bytes, off + 2),
							buffer.readi16(bytes, off + 4)
						) / 10000
					)
					normals[index] = m:AddNormal()
				end
				ids[k + 1] = positions[index]
				ns[k + 1] = normals[index]
			end
			local face = m:AddTriangle(ids[1], ids[2], ids[3])
			local c = palette[material] or m:AddColor(Color3.fromHex(colors[material]), 1)
			palette[material] = c
			m:SetFaceColors(face, { c, c, c })
			m:SetFaceNormals(face, ns)
		end
		if mesh then
			local p = service:CreateMeshPartAsync(
				Content.fromObject(mesh),
				{ CollisionFidelity = Enum.CollisionFidelity.Box }
			)
			p.Name = name .. (if glow then "_Light" else "_Shell")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = not glow
			p.Color = Color3.new(1, 1, 1)
			p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
			table.insert(parts, { part = p, offset = CFrame.identity, joint = name, mesh = mesh })
		end
	end
end
return function(origins: { [string]: Vector3 }, at: CFrame)
	assert(not game:GetService("RunService"):IsRunning(), "Only inspect in Edit")
	local parts: { Piece } = {}
	local owned: { EditableMesh } = {}
	for name in data do
		decode(name, parts, owned)
	end
	local model = Instance.new("Model")
	model.Name = "VF_CyberReview"
	for _, piece in parts do
		local origin = origins[piece.joint]
		piece.part.CFrame = at * CFrame.new(origin) * piece.offset
		if piece.joint == "ARC7" then
			piece.part.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		end
		piece.part.Parent = model
	end
	return model
end
