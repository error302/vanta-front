--!strict
-- Shared cinematic layer and VANTA insignia for both end-of-match surfaces.
local hex = Color3.fromHex
local white, muted, gold = hex("F7FAFC"), hex("C0D2DC"), hex("FFCB74")
local center = Enum.TextXAlignment.Center
local function frame(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3?)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color or white
	f.BackgroundTransparency = if color then 0 else 1
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.Parent = parent
	return f
end

local function gradient(item: GuiObject, a: Color3, b: Color3, angle: number)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = angle
	g.Parent = item
	return g
end

local function create(owner: ScreenGui, screenName: string, rootName: string)
	local screen = Instance.new("ScreenGui")
	screen.Name = screenName
	screen.DisplayOrder = 24
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screen.ClipToDeviceSafeArea = false
	screen.Enabled = false
	screen.Parent = owner.Parent
	local root = frame(screen, rootName, 0, 0, 0, 0, hex("102637"))
	root.Size = UDim2.fromScale(1, 1)
	root.Visible = false
	local vista = Instance.new("ImageLabel")
	vista.Name = "MapVista"
	vista.Size = root.Size
	vista.BackgroundTransparency = 1
	vista.ScaleType = Enum.ScaleType.Crop
	vista.ImageColor3 = hex("93BACC")
	vista.Parent = root
	local veil = frame(root, "Atmosphere", 0, 0, 0, 0, Color3.new(1, 1, 1))
	veil.Size = root.Size
	local shade = gradient(veil, hex("040911"), hex("0A1D2A"), -25)
	shade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.01),
		NumberSequenceKeypoint.new(0.49, 0.1),
		NumberSequenceKeypoint.new(0.84, 0.38),
		NumberSequenceKeypoint.new(1, 0.14),
	})
	local canvas = frame(root, "SafeContent", 0, 0, 1000, 420)
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.52)
	local scale = Instance.new("UIScale")
	scale.Parent = canvas
	local caps: { [UITextSizeConstraint]: number } = {}
	local function label(
		parent: Instance,
		name: string,
		value: string,
		x: number,
		y: number,
		w: number,
		h: number,
		size: number,
		color: Color3,
		align: Enum.TextXAlignment?
	)
		local l = Instance.new("TextLabel")
		l.Name, l.Text, l.TextColor3 = name, value, color
		l.BackgroundTransparency = 1
		l.Position, l.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		l.TextXAlignment = align or Enum.TextXAlignment.Left
		local face = Font.fromEnum(if size >= 30 then Enum.Font.Oswald else Enum.Font.RobotoCondensed)
		if size >= 30 or name == "Mode" then
			face.Weight = Enum.FontWeight.Bold
		end
		l.FontFace = face
		l.TextSize = size
		l.TextScaled = true
		local cap = Instance.new("UITextSizeConstraint")
		cap.MinTextSize, cap.MaxTextSize = 1, size
		cap.Parent = l
		caps[cap] = size
		l.Parent = parent
		return l
	end

	return screen, root, vista, canvas, scale, caps, label
end

local function insignia(career: Frame, label: any)
	-- Faceted VANTA mark with a level in the cutout. The rank supplies its metal tint.
	local crest = frame(career, "Insignia", 230, 104, 0, 0)
	local facets = {}
	for _, sign in { -1, 1 } do
		for i = 0, 2 do
			local wing = frame(crest, "Wing", sign * (108 - 14 * i), -18 + i * 16, 68 - i * 6, 8, white)
			wing.AnchorPoint = Vector2.new(0.5, 0.5)
			wing.Rotation = -sign * 18
			gradient(wing, hex("476C82"), white, if sign < 0 then 0 else 180)
		end
		local blade = frame(crest, "Blade", sign * 46, 0, 19, 158, white)
		blade.AnchorPoint = Vector2.new(0.5, 0.5)
		blade.Rotation = sign * 34
		table.insert(facets, gradient(blade, white, muted, 90))
		local edge = frame(crest, "Edge", sign * 38, -5, 3, 141, gold)
		edge.AnchorPoint, edge.Rotation = Vector2.new(0.5, 0.5), sign * 34
	end
	frame(crest, "Point", -6, 74, 12, 12, gold).Rotation = 45
	local levelTitle = label(crest, "LevelLabel", "LEVEL", -47, -70, 94, 25, 18, gold, center)
	local level = label(crest, "Level", "", -42, -50, 84, 62, 51, white, center)

	local function tint(accent: string)
		for _, g in facets do
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, white),
				ColorSequenceKeypoint.new(0.42, hex(accent)),
				ColorSequenceKeypoint.new(0.52, hex("4F667B")),
				ColorSequenceKeypoint.new(1, white),
			})
		end
	end
	return crest, levelTitle, level, tint
end

return table.freeze({ frame = frame, gradient = gradient, create = create, insignia = insignia })
