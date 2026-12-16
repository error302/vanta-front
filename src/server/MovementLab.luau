--!strict
-- Additional Studio lane along the west wall. Leave the authored time trial intact.
return function(): Model
	local lab = Instance.new("Model")
	lab.Name = "VF_MovementLab"
	lab:SetAttribute("DEV_ONLY", true)
	local v = Vector3.new
	local gold = Color3.fromHex("FFBC56")
	local cyan = Color3.fromHex("60EFDD")
	local ink = Color3.fromHex("202936")
	local function part(name: string, pos: Vector3, size: Vector3, color: Color3, solid: boolean)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.Position = pos
		p.Color = color
		p.Material = if solid then Enum.Material.Concrete else Enum.Material.Neon
		p.CanCollide = solid
		p.CanTouch = false
		p.CanQuery = solid
		p.CastShadow = solid
		p.Parent = lab
		return p
	end
	local function sign(z: number, y: number, caption: string)
		local board = part("LabSign", v(-47.7, y, z), v(9, 2, 0.18), ink, false)
		board.Material = Enum.Material.SmoothPlastic
		local face = Instance.new("SurfaceGui")
		face.Face = Enum.NormalId.Back
		face.CanvasSize = Vector2.new(550, 100)
		face.LightInfluence = 0
		face.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = cyan
		label.Font = Enum.Font.GothamBold
		label.TextSize = 38
		label.Text = caption
		label.Parent = face
	end
	sign(-17, 8, "03   /   MOTION LAB")
	-- Keep the timed course and moving target range separate from the speed lane.
	part("Divider", v(-41.8, 3.3, -40), v(0.35, 6.2, 44), ink, true)
	part("DividerLight", v(-42.01, 4.6, -40), v(0.08, 0.12, 44), cyan, false)
	sign(-87, 8, "BRAKE    /    60")
	for _, s in { -1, 1 } do
		local x = -47 + 5 * s
		part("Line", v(x, 0.24, -37), v(0.1, 0.04, 40), cyan, false)
		part("SlideWall", v(x, 1.2, -41), v(0.45, 2, 18), ink, true)
		part("Rail", v(x, 2.22, -41), v(0.48, 0.06, 18), gold, false)
		for n = 0, 7 do
			part("Split", v(x - s, 0.25, -17 - n * 5), v(if n % 2 == 0 then 2 else 1, 0.04, 0.14), gold, false)
		end
	end
	for _, z in { -17, -32, -52 } do
		part("Mark", v(-47, 0.24, z), v(8, 0.04, 0.2), gold, false)
	end
	local ramp = part("Incline", v(-47, 1.32, -60), v(9, 0.4, math.sqrt(205)), Color3.fromHex("4B6373"), true)
	ramp.CFrame = CFrame.new(ramp.Position) * CFrame.Angles(math.atan2(3, 14), 0, 0)
	part("Roof", v(-47, 1.7, -71), v(9, 3, 8), ink, true)
	part("Lip", v(-47, 3.23, -74.7), v(9, 0.04, 0.26), cyan, false)
	part("Stop", v(-49, 1.9, -83), v(6, 3.4, 0.6), ink, true)
	part("Corner", v(-51.6, 1.9, -80), v(0.6, 3.4, 6), ink, true)
	lab.Parent = workspace
	return lab
end
