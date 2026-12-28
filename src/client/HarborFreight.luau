--!strict
-- DEV_ONLY. Surface finishes follow the original cover dimensions.
local v, rgb, cf = Vector3.new, Color3.fromHex, CFrame.new
local iron, seam, zinc = rgb("344044"), rgb("152027"), rgb("879496")
local amber, chalk = rgb("D5A446"), rgb("D5D5C6")
local rust = rgb("684732")
local warm = rgb("FFD39B")
local back, left, right = Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right

local function paint(p: BasePart, side: Enum.NormalId, distance: number): SurfaceGui
	local panel = Instance.new("SurfaceGui")
	panel.Face = side
	panel.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	panel.PixelsPerStud = 24
	panel.LightInfluence = 1
	panel.MaxDistance = distance
	panel.Parent = p
	return panel
end
local function stripe(panel: Instance, x: number, y: number, w: number, h: number, color: Color3): Frame
	local mark = Instance.new("Frame")
	mark.BorderSizePixel = 0
	mark.BackgroundColor3 = color
	mark.Position = UDim2.fromScale(x, y)
	mark.Size = UDim2.fromScale(w, h)
	mark.Parent = panel
	return mark
end
local function code(panel: Instance, x: number, y: number, w: number, h: number, caption: string)
	local label = Instance.new("TextLabel")
	label.Font = Enum.Font.Code
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextScaled = true
	label.TextColor3 = chalk
	label.TextTransparency = 0.18
	label.Text = caption
	label.Position = UDim2.fromScale(x, y)
	label.Size = UDim2.fromScale(w, h)
	label.BackgroundTransparency = 1
	label.Parent = panel
end

-- One cached gradient per four corrugations. Keep actual steel visible below it.
local profile = {}
for i = 0, 3 do
	for _, pair in { { 0, 1 }, { 0.08, 0.39 }, { 0.38, 0.72 }, { 0.46, 1 } } do
		table.insert(profile, NumberSequenceKeypoint.new((i + pair[1]) / 4, pair[2]))
	end
end
table.insert(profile, NumberSequenceKeypoint.new(1, 1))
local corrugation = NumberSequence.new(profile)
-- Narrow catches of sky between rolled channels. A broken salt line and a
-- damp lower seam replace uniform black bars. Reuse the existing gradients.
local rolled = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb("56636A")),
	ColorSequenceKeypoint.new(0.18, rgb("313E45")),
	ColorSequenceKeypoint.new(0.49, rgb("18272F")),
	ColorSequenceKeypoint.new(0.74, rgb("263337")),
	ColorSequenceKeypoint.new(1, rgb("485253")),
})
local runoff = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb("6F7E81")),
	ColorSequenceKeypoint.new(0.12, iron),
	ColorSequenceKeypoint.new(0.83, seam),
	ColorSequenceKeypoint.new(0.94, rgb("473A30")),
	ColorSequenceKeypoint.new(1, rgb("1B252B")),
})
local function sheet(panel: SurfaceGui, count: number)
	for n = 0, count - 1 do
		local grad = Instance.new("UIGradient")
		grad.Transparency = corrugation
		grad.Color = rolled
		grad.Parent = stripe(panel, n / count, 0, 1 / count, 1, rgb("FFFFFF"))
	end
end

return function(scene: Instance, map: Instance)
	local group = Instance.new("Model")
	group.Name = "FreightTrim"
	local function bar(name: string, pose: CFrame, size: Vector3, color: Color3, worn: boolean?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = pose
		p.Color = color
		p.Anchored = true
		p.CastShadow = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Material = if worn then Enum.Material.CorrodedMetal else Enum.Material.Metal
		p.Parent = group
		return p
	end
	local function cargo(p: BasePart)
		local index = p:GetAttribute("Serial") or 0
		local detailed = index >= 1 and index <= 4
		local w, h, d = p.Size.X, p.Size.Y, p.Size.Z
		local axis = p.CFrame
		local broad = w > d
		if broad then
			w, d = d, w
			axis *= CFrame.Angles(0, math.pi / 2, 0)
		end
		local layers = math.round(h / 11)
		local rib = p.Color:Lerp(iron, 0.38)
		local foot = axis * cf(0, -h / 2, 0)
		-- Perimeter rings and four vertical corner posts.
		for k = 0, layers do
			local y = math.clamp(11 * k, 0.17, h - 0.17)
			bar("Sill", foot * cf(0, y, 0), v(w + 0.17, 0.34, d + 0.18), if k == 0 then iron else rib, k == 0)
		end
		for _, s in { -1, 1 } do
			for _, t in { -1, 1 } do
				bar("Post", axis * cf(s * (w / 2 - 0.14), 0, t * (d / 2 - 0.14)), v(0.44, h, 0.44), rib)
			end
		end
		for _, side in (if broad then { back, Enum.NormalId.Front } else { left, right }) do
			local wall = paint(p, side, 118)
			sheet(wall, 4)
			-- Grade the edges of each bay like accumulated salt and grime.
			local edge = Instance.new("UIGradient")
			edge.Rotation = 90
			edge.Color = runoff
			edge.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.48),
				NumberSequenceKeypoint.new(0.14, 1),
				NumberSequenceKeypoint.new(0.73, 1),
				NumberSequenceKeypoint.new(1, 0.31),
			})
			edge.Parent = stripe(wall, 0, 0, 1, 1, rgb("FFFFFF"))
			if detailed then
				local number = stripe(wall, 0.56, 0.28 / layers, 0.32, 0.45 / layers, chalk)
				number.BackgroundTransparency = 1
				local stencil = Instance.new("TextLabel")
				stencil.Size = UDim2.fromScale(1, 1)
				stencil.BackgroundTransparency = 1
				stencil.Text = string.format("DH  %02d", index)
				stencil.TextScaled = true
				stencil.Font = Enum.Font.Oswald
				stencil.TextColor3 = chalk
				stencil.TextTransparency = 0.48
				stencil.Parent = number
			end
			code(wall, 0.065, 0.12 / layers, 0.223, 0.088 / layers, "VF   /   QUAY")
			if layers > 1 then
				stripe(wall, 0, 0.5, 1, 0.5, rgb("223331")).BackgroundTransparency = 0.68
			end
		end
		local doors = paint(p, if broad then right else back, 105)
		sheet(doors, 2)
		local other = paint(p, if broad then left else Enum.NormalId.Front, 67)
		sheet(other, 2)
		for k = 0, layers - 1 do
			local face = foot * cf(0, k * 11 + 5.5, d / 2)
			local top = (layers - k - 1) / layers
			local function mark(x: number, y: number, a: number, b: number, c: Color3)
				return stripe(doors, x, top + y / layers, a, b / layers, c)
			end
			mark(0.488, 0.025, 0.024, 0.95, seam)
			mark(0.07, 0.069, 0.86, 0.023, seam).BackgroundTransparency = 0.36
			mark(0.07, 0.903, 0.86, 0.028, seam).BackgroundTransparency = 0.36
			local serial = string.format("VFAU %06d", 302100 + index * 47 + k)
			code(doors, 0.618, top + 0.17 / layers, 0.263, 0.063 / layers, serial)
			code(doors, 0.618, top + 0.253 / layers, 0.237, 0.052 / layers, "DH / 22G1")
			code(doors, 0.618, top + 0.416 / layers, 0.241, 0.045 / layers, "PORT  07")
			for _, s in { -1, 1 } do
				local edge = if s < 0 then 0.034 else 0.884
				mark(edge, 0.033, 0.082, 0.048, seam)
				for i = 0, 2 do
					mark(edge + 0.007 + i * 0.026, 0.034, 0.013, 0.044, amber).Rotation = 24
				end
				local x = s * w * 0.396
				local function lock(xPos: number)
					local rod = bar(
						"Lock",
						face * cf(xPos, 0, 0.117) * CFrame.Angles(0, 0, math.pi / 2),
						v(10.24, 0.139, 0.139),
						zinc
					)
					rod.Shape = Enum.PartType.Cylinder
					if detailed then
						for _, t in { -1, 1 } do
							bar("Retainer", face * cf(xPos, t * 3.74, 0.122), v(0.47, 0.27, 0.29), iron)
						end
					end
					bar(
						"Handle",
						face * cf(xPos - s * 0.55, -2.19, 0.216) * CFrame.Angles(0, 0, s * 0.08),
						v(1.18, 0.16, 0.16),
						iron
					)
				end
				lock(x)
				if detailed then
					lock(s * w * 0.087)
					for _, t in { -1, 1 } do
						bar(
							"Casting",
							face * cf(s * (w / 2 - 0.261), t * 5.22, 0.089),
							v(0.59, 0.51, 0.214),
							seam,
							true
						)
					end
					local blot = mark(edge + 0.032, 0.74, 0.019, 0.204, rust)
					blot.BackgroundTransparency = 0.31
					local fade = Instance.new("UIGradient")
					fade.Rotation = 90
					fade.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.49, 0.81),
						NumberSequenceKeypoint.new(0.9, 0.23), NumberSequenceKeypoint.new(1, 0.94),
					})
					fade.Parent = blot
				end
			end
			if detailed then
				bar("Seal", face * cf(0, 0, 0.04), v(0.188, 10.73, 0.105), seam)
				-- Shadow lines along the two exposed flanks at the lane entrance.
				-- Leave a flat bay clear of flutes behind the painted code/serial stencils.
				for j = -5, 5 do
					local zLocal = -d / 2 + j * d / 12
					local norm = (zLocal + d / 2) / math.max(1, d)
					if norm < 0.05 or (norm > 0.30 and norm < 0.54) or norm > 0.90 then
						bar(
							"Flute",
							face * cf(if index == 1 or index == 2 then w / 2 else -w / 2, 0, zLocal),
							v(0.192, 10.64, 0.63),
							rib
						)
					end
				end
			end
		end
	end
	for _, p in map:GetChildren() do
		if not p:IsA("BasePart") then
			continue
		end
		local base, size = p.CFrame, p.Size
		if p.Name == "Cargo" then
			cargo(p)
		elseif p.Name == "Landing" then
			for _, s in { -1, 1 } do
				bar("Strap", base * cf(s * size.X * 0.33, 0, 0), v(0.172, size.Y + 0.041, size.Z + 0.07), iron)
				bar("Batten", base * cf(0, s * (size.Y / 2 - 0.23), 0), v(size.X + 0.056, 0.188, size.Z + 0.092), seam)
			end
			local label = paint(p, back, 50)
			code(label, 0.268, 0.31, 0.434, 0.155, "DH  302")
			stripe(label, 0.269, 0.512, 0.33, 0.067, amber)
		elseif p.Name == "Column" then
			local foot = bar("Boot", base * cf(0, 1.22 - size.Y / 2, 0), v(size.X + 0.13, 2.43, size.Z + 0.13), iron)
			for _, side in { back, Enum.NormalId.Front } do
				local label = paint(foot, side, 62)
				for i = 0, 2 do
					stripe(label, 0.04, 0.194 + i * 0.271, 0.92, 0.108, amber).Rotation = -24
				end
			end
		elseif p.Name == "Roof" then
			for _, s in { -1, 1 } do
				bar("Fascia", base * cf(0, 0, s * size.Z / 2), v(size.X, 0.83, 0.166), iron)
				bar("Gutter", base * cf(s * size.X / 2, 0, 0), v(0.166, 0.83, size.Z), rust, true)
				bar("Rafter", base * cf(s * size.X * 0.346, -0.44, 0), v(0.393, 0.35, size.Z), iron)
			end
			-- A service lamp under each shelter keeps the bays readable in the storm.
			bar("LampRod", base * cf(0, -size.Y / 2 - 0.34, 0), v(0.1, 0.68, 0.1), iron)
			local lamp = bar("BayLamp", base * cf(0, -size.Y / 2 - 0.75, 0), v(2.8, 0.14, 0.52), warm)
			lamp.Material = Enum.Material.Neon
			for _, s in { -1, 1 } do
				bar("LampBrace", base * cf(s * 1.2, -size.Y / 2 - 0.52, 0), v(0.08, 0.4, 0.08), iron)
			end
		elseif p.Name:match("^Relay%d+$") then
			local caption = p:GetAttribute("Label")
			if type(caption) == "string" then
				bar("SignFoot", base * cf(3.45, 0.11, 3.45), v(0.72, 0.22, 0.72), seam)
				bar("SignPost", base * cf(3.45, 1.3, 3.45), v(0.22, 2.6, 0.22), iron)
				local plate = bar("SignPlate", base * cf(3.45, 2.35, 3.45), v(3.3, 0.78, 0.16), seam, true)
				plate:SetAttribute("Label", caption)
				plate:SetAttribute("Detail", "RELAY  /  HOLD ZONE")
				local cap = bar("SignLamp", base * cf(3.45, 2.82, 3.45), v(0.34, 0.2, 0.34), amber)
				cap.Material = Enum.Material.Neon
			end
		end
	end
	group.Parent = scene
end
