--!strict
-- Original procedural error302 Studios mark. PROVISIONAL: the owner has not
-- approved a final mark and BrandAssets.LogoStudio is 0. It follows the local
-- "Neon Emblem Splash" reference language (silver angular badge, red orbit,
-- glitch pixels) with a legible 302 monogram instead of the reference's emblem.
-- Returned as a CanvasGroup so the caller fades the whole mark at once.

local function bar(parent: GuiObject, x: number, y: number, w: number, h: number, angle: number, color: Color3): Frame
	local part = Instance.new("Frame")
	part.Name = "Mark"
	part.BorderSizePixel = 0
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.Position = UDim2.fromScale(x / 100, y / 100)
	part.Size = UDim2.fromScale(w / 100, h / 100)
	part.Rotation = angle
	part.BackgroundColor3 = color
	part.Parent = parent
	return part
end

local function line(parent: GuiObject, x: number, y: number, u: number, v: number, width: number, color: Color3)
	local dx, dy = u - x, v - y
	bar(parent, (x + u) / 2, (y + v) / 2, math.sqrt(dx * dx + dy * dy) + 1, width, math.deg(math.atan2(dy, dx)), color)
end

return function(parent: Instance): CanvasGroup
	local silver = Color3.fromHex("E1DFDF")
	local steel = Color3.fromHex("77818B")
	local red = Color3.fromHex("DD3728")
	local graphite = Color3.fromHex("11151B")

	local root = Instance.new("CanvasGroup")
	root.Name = "StudioMark"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0

	-- Red orbital ring, the signature accent of the studio emblem.
	local orbit = bar(root, 50, 54, 96, 34, -18, red)
	orbit.BackgroundTransparency = 1
	local orbitStroke = Instance.new("UIStroke")
	orbitStroke.Color = red
	orbitStroke.Thickness = 1.8
	orbitStroke.Transparency = 0.1
	orbitStroke.Parent = orbit
	local orbitRound = Instance.new("UICorner")
	orbitRound.CornerRadius = UDim.new(0.5, 0)
	orbitRound.Parent = orbit

	-- Silver hexagonal badge.
	local shell = { { 50, 12 }, { 80, 30 }, { 80, 60 }, { 50, 84 }, { 20, 60 }, { 20, 30 } }
	for index = 1, #shell do
		local a, b = shell[index], shell[index % #shell + 1]
		line(root, a[1], a[2], b[1], b[2], 4.2, steel)
	end
	line(root, 20, 30, 50, 12, 2.4, silver)
	line(root, 50, 12, 80, 30, 2.4, silver)
	line(root, 20, 60, 50, 84, 2.4, silver)
	line(root, 50, 84, 80, 60, 2.4, silver)

	-- Monogram: the studio number, the one element that must read at 32 px.
	local number = Instance.new("TextLabel")
	number.Name = "Monogram"
	number.AnchorPoint = Vector2.new(0.5, 0.5)
	number.Position = UDim2.fromScale(0.5, 0.475)
	number.Size = UDim2.fromScale(0.54, 0.3)
	number.BackgroundTransparency = 1
	number.Font = Enum.Font.GothamBlack
	number.Text = "302"
	number.TextColor3 = silver
	number.TextScaled = true
	number.Parent = root

	-- Glitch pixels escaping the upper-right corner.
	bar(root, 68, 24, 6, 6, 0, red)
	bar(root, 75, 18, 4, 4, 0, red)
	bar(root, 72, 30, 3, 3, 0, red)
	bar(root, 64, 30, 3, 3, 0, graphite)

	root.Parent = parent
	return root
end
