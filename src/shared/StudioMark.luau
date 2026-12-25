--!strict
-- error302 Studios mark. Prefers the local splash emblem deck when EditableImage
-- is available. BrandAssets.LogoStudio stays 0 until an approved upload exists.
-- The procedural badge remains the last-resort fallback. Returned as a
-- CanvasGroup so the caller can fade the whole mark at once.

local assets = require(script.Parent.Config.BrandAssets)

local deckImage: EditableImage? = nil
local deckAttempted = false

local function localTexture(): EditableImage?
	if deckAttempted then
		return deckImage
	end
	deckAttempted = true
	local deck = require(script.Parent.StudioMarkPixels)
	local side = deck.side
	local bytes = buffer.create(side * side * 4)
	for y = 1, side do
		local row = deck.rows[y]
		if not row or #row < side * 8 then
			return nil
		end
		for x = 1, side do
			local offset = (x - 1) * 8 + 1
			local red = tonumber(string.sub(row, offset, offset + 1), 16) or 0
			local green = tonumber(string.sub(row, offset + 2, offset + 3), 16) or 0
			local blue = tonumber(string.sub(row, offset + 4, offset + 5), 16) or 0
			local alpha = tonumber(string.sub(row, offset + 6, offset + 7), 16) or 0
			local pixel = ((y - 1) * side + x - 1) * 4
			buffer.writeu8(bytes, pixel, red)
			buffer.writeu8(bytes, pixel + 1, green)
			buffer.writeu8(bytes, pixel + 2, blue)
			buffer.writeu8(bytes, pixel + 3, alpha)
		end
	end
	local image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(side, side) })
	if image then
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(side, side), bytes)
		deckImage = image
	end
	return deckImage
end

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

local function procedural(root: CanvasGroup)
	local silver = Color3.fromHex("E1DFDF")
	local steel = Color3.fromHex("77818B")
	local red = Color3.fromHex("DD3728")
	local graphite = Color3.fromHex("11151B")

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

	local shell = { { 50, 12 }, { 80, 30 }, { 80, 60 }, { 50, 84 }, { 20, 60 }, { 20, 30 } }
	for index = 1, #shell do
		local a, b = shell[index], shell[index % #shell + 1]
		line(root, a[1], a[2], b[1], b[2], 4.2, steel)
	end
	line(root, 20, 30, 50, 12, 2.4, silver)
	line(root, 50, 12, 80, 30, 2.4, silver)
	line(root, 20, 60, 50, 84, 2.4, silver)
	line(root, 50, 84, 80, 60, 2.4, silver)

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

	bar(root, 68, 24, 6, 6, 0, red)
	bar(root, 75, 18, 4, 4, 0, red)
	bar(root, 72, 30, 3, 3, 0, red)
	bar(root, 64, 30, 3, 3, 0, graphite)
end

return function(parent: Instance): CanvasGroup
	local root = Instance.new("CanvasGroup")
	root.Name = "StudioMark"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0

	local usedDeck = false
	if assets.LogoStudio > 0 then
		local image = Instance.new("ImageLabel")
		image.Name = "StudioImage"
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = "rbxassetid://" .. tostring(assets.LogoStudio)
		image.Parent = root
		usedDeck = true
	else
		local ready = pcall(function()
			local image = localTexture()
			if image then
				local tile = Instance.new("ImageLabel")
				tile.Name = "StudioDeck"
				tile.BackgroundTransparency = 1
				tile.Size = UDim2.fromScale(1, 1)
				tile.ScaleType = Enum.ScaleType.Fit
				tile.ImageContent = Content.fromObject(image)
				tile.Parent = root
				usedDeck = true
			end
		end)
		if not ready then
			usedDeck = false
		end
	end
	if not usedDeck then
		procedural(root)
	end

	root.Parent = parent
	return root
end
