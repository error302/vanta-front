--!strict
-- DEV_ONLY. Dimensions are authored in studs relative to the original spawn.
local Training = {}
local v = Vector3.new
local graphite = Color3.fromHex("202833")
local slate = Color3.fromHex("536274")
local silver = Color3.fromHex("D9DFE7")
local aqua = Color3.fromHex("49DFDB")
local amber = Color3.fromHex("F1B65C")
local crimson = Color3.fromHex("E53946")

function Training.build(useExistingSpawn: boolean): Model
	local map = Instance.new("Model")
	map.Name = "VF_Training"
	map:SetAttribute("DEV_ONLY", true)
	local function block(name: string, pos: Vector3, size: Vector3, color: Color3, paint: boolean?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.Position = pos
		p.Color = color
		p.Material = if paint then Enum.Material.SmoothPlastic else Enum.Material.Concrete
		p.CanCollide = not paint
		p.CanTouch = false
		p.CanQuery = not paint
		p.CastShadow = not paint
		p.Parent = map
		return p
	end
	local function sign(pos: Vector3, width: number, height: number, caption: string, color: Color3)
		local panel = block("Wayfinding", pos, v(width, height, 0.3), graphite, true)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.CanvasSize = Vector2.new(width * 48, height * 48)
		gui.LightInfluence = 0
		gui.Parent = panel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(0.92, 0.76)
		label.Position = UDim2.fromScale(0.04, 0.12)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = caption
		label.Parent = gui
	end
	block("Deck", v(0, -0.8, -36), v(112, 2, 112), slate)
	if not useExistingSpawn then
		local pad = Instance.new("SpawnLocation")
		pad.Anchored = true
		pad.Size = v(12, 1, 12)
		pad.Position = v(0, 0.5, 0)
		pad.Neutral = true
		pad.Duration = 0
		pad.Color = graphite
		pad.Parent = map
	end
	for _, side in { -1, 1 } do
		local accent = if side < 0 then aqua else amber
		block("EndWall", v(0, 9, -36 + side * 55), v(112, 18, 2), graphite)
		block("SideWall", v(side * 55, 9, -36), v(2, 18, 108), graphite)
		for z = -84, 12, 16 do
			block("Panel", v(side * 53.8, 8, z), v(0.5, 14, 15.6), slate)
			block("Band", v(side * 53.4, 4, z), v(0.4, 0.65, 15.6), accent, true)
			block("Pier", v(side * 53, 10, z + 8), v(2, 20, 1), graphite)
		end
		for _, x in { 9, 41 } do
			block("LaneStripe", v(side * x, 0.23, -48), v(0.26, 0.05, 74), accent, true)
		end
		for z = -82, -14, 4 do
			block("Scale", v(side * 10, 0.23, z), v(1.6, 0.05, 0.22), silver, true)
		end
		for _, x in { 7, 43 } do
			block("Gate", v(side * x, 6, -14), v(2, 12, 2), graphite)
			block("GateLight", v(side * x, 6, -12.95), v(0.42, 10, 0.1), accent, true)
		end
		block("Header", v(side * 25, 12, -14), v(38, 4, 2), graphite)
		sign(
			v(side * 25, 12, -12.8),
			34,
			3.5,
			if side < 0 then "01    /    TRAVERSAL" else "02    /    TARGETS",
			accent
		)
	end
	sign(v(0, 13, -89.7), 56, 6, "VANTA   /   TRAINING", silver)
	block("Underline", v(0, 9.5, -89.6), v(52, 0.4, 0.2), crimson, true)
	for i = 1, 6 do
		local h = i * 0.75
		block("Steps", v(-25, 0.2 + h / 2, -22 - i * 2), v(14, h, 2), silver)
	end
	block("Launch", v(-25, 2.45, -40), v(14, 4.5, 10), graphite)
	for i = 1, 3 do
		local x = if i == 2 then -28 else -23
		local z = -41 - i * 12
		block("Landing", v(x, 2.45, z), v(10, 4.5, 8), slate)
		block("Edge", v(x, 4.73, z + 3.5), v(10, 0.05, 0.7), aqua, true)
	end
	for i = 1, 3 do
		local x = 5 + 10 * i
		local z = -18 - 17 * i
		block("Plinth", v(x, 1.7, z), v(1, 3, 1), graphite)
		block("Marker", v(x, 5, z), v(5, 5, 0.6), silver)
		block("Inset", v(x, 5, z + 0.35), v(4, 4, 0.1), graphite, true)
		block("Center", v(x, 5, z + 0.45), v(2, 2, 0.1), amber, true).Orientation = v(0, 0, 45)
	end
	return map
end
return Training
