--!strict
-- Provisional concept 02 from the project's vanta front logo.png.
-- Reuse one local texture across all menus. An approved cloud asset supersedes it.
-- The pixel deck is the full 288 px lockup (emblem + wordmark). Small icon slots
-- such as the 16-40 px menu header request the emblem-only crop instead, so the
-- wordmark never turns into an illegible smear beside the "VANTA FRONT" label.
local assets = require(script.Parent.Config.BrandAssets)

-- Emblem-only window inside the 288 px deck, measured from the source art.
-- It excludes the wordmark band (source rows ~208+) and keeps the hexagon.
local ICON_X, ICON_Y, ICON_SIDE = 49, 15, 190

local textures: { [string]: EditableImage? } = {}
local attempted: { [string]: boolean } = {}

local palette: { [number]: number }? = nil
local function colorPalette(): { [number]: number }
	if palette then
		return palette
	end
	local colors: { [number]: number } = {}
	for i = 0, 91 do
		local code = 35 + i
		if code >= 92 then
			code += 1
		end
		local red = if i >= 72 then math.round((i - 72) * 255 / 19) else math.round((i / 71) ^ 2 * 255)
		local green = if i >= 72 then math.round(red * 0.12) else red
		local blue = if i >= 72 then math.round(red * 0.08) else red
		colors[code] = 0xFF000000 + blue * 65536 + green * 256 + red
	end
	palette = colors
	return colors
end

-- variant "full" keeps the whole lockup; "icon" crops to the emblem.
local function localTexture(variant: string): EditableImage?
	if attempted[variant] then
		return textures[variant]
	end
	attempted[variant] = true
	local rows = require(script.Parent.VantaLogoPixels)
	local offsetX, offsetY, side = 1, 1, #rows
	if variant == "icon" then
		offsetX, offsetY, side = ICON_X, ICON_Y, ICON_SIDE
	end
	local colors = colorPalette()
	local bytes = buffer.create(side * side * 4)
	for y = 1, side do
		local row = rows[offsetY + y - 1]
		if not row then
			return nil
		end
		for x = 1, side do
			local code = string.byte(row, offsetX + x - 1)
			local color = if code then colors[code] else nil
			if color then
				buffer.writeu32(bytes, ((y - 1) * side + x - 1) * 4, color)
			end
		end
	end
	local image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(side, side) })
	if image then
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(side, side), bytes)
		textures[variant] = image
	end
	return textures[variant]
end

-- Concept 02 reduced to its emblem: hexagonal shield, red reticle, operator
-- profile and the linked VF monogram. Coordinates use a 100-unit square so the
-- same art fits the 16 px header, the splash and the large stage.
local function shield(tile: ImageLabel)
	local graphite, steel, silver = Color3.fromHex("11151B"), Color3.fromHex("77818B"), Color3.fromHex("E1DFDF")
	local red = Color3.fromHex("DD3728")
	local dark = Color3.fromHex("0B0E12")
	local helmet = Color3.fromHex("3A424B")
	local function bar(x: number, y: number, w: number, h: number, angle: number, color: Color3): Frame
		local part = Instance.new("Frame")
		part.Name = "Shield"
		part.BorderSizePixel = 0
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.Position = UDim2.fromScale(x / 100, y / 100)
		part.Size = UDim2.fromScale(w / 100, h / 100)
		part.Rotation = angle
		part.BackgroundColor3 = color
		part.Parent = tile
		return part
	end
	local function line(x: number, y: number, u: number, v: number, width: number, color: Color3): Frame
		local dx, dy = u - x, v - y
		return bar(
			(x + u) / 2,
			(y + v) / 2,
			math.sqrt(dx * dx + dy * dy) + 1,
			width,
			math.deg(math.atan2(dy, dx)),
			color
		)
	end

	-- Hexagonal shield: heavy steel ring with a silver top highlight.
	local outer = { { 50, 5 }, { 86, 26 }, { 86, 60 }, { 50, 94 }, { 14, 60 }, { 14, 26 } }
	for index = 1, #outer do
		local a, b = outer[index], outer[index % #outer + 1]
		line(a[1], a[2], b[1], b[2], 4.2, steel)
	end
	line(14, 26, 50, 5, 2.4, silver)
	line(50, 5, 86, 26, 2.4, silver)

	-- Red reticle: circle plus the three crosshair ticks.
	local ring = bar(52, 42, 48, 48, 0, red)
	ring.BackgroundTransparency = 1
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = red
	ringStroke.Thickness = 1.5
	ringStroke.Transparency = 0.15
	ringStroke.Parent = ring
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = ring
	bar(52, 16, 2, 7, 0, red)
	bar(28, 42, 7, 2, 0, red)
	bar(76, 42, 7, 2, 0, red)

	-- Operator profile: shoulders, torso, helmet, brim, NVG pod and antenna.
	bar(34, 63, 28, 13, -16, dark)
	bar(70, 63, 28, 13, 16, dark)
	bar(52, 66, 30, 20, 0, dark)
	bar(52, 56, 12, 8, 0, graphite)
	line(39, 58, 34, 40, 1.8, steel)
	local head = bar(52, 42, 16, 15, 0, helmet)
	local headRound = Instance.new("UICorner")
	headRound.CornerRadius = UDim.new(0.5, 0)
	headRound.Parent = head
	bar(54, 48, 18, 4, 4, graphite)
	bar(59, 36, 8, 5, 14, helmet)
	local lens = bar(64, 36, 5, 5, 0, silver)
	local lensRound = Instance.new("UICorner")
	lensRound.CornerRadius = UDim.new(0.5, 0)
	lensRound.Parent = lens

	-- Linked VF monogram with a steel shadow behind the silver face.
	line(18, 57, 42, 86, 8, steel)
	line(42, 86, 55, 57, 8, steel)
	line(19, 57, 42, 85, 4.6, silver)
	line(42, 85, 54, 57, 4.6, silver)
	bar(60, 70, 6, 28, 0, steel)
	bar(60, 70, 3.6, 26, 0, silver)
	bar(69, 58, 16, 6, 0, steel)
	bar(69, 58, 14, 3.6, 0, silver)
	bar(68, 68, 13, 5, 0, steel)
	bar(68, 68, 11, 3, 0, silver)

	-- Signal spine down the centre to the bottom point.
	bar(50, 62, 2, 30, 0, red)
end

local function wantsIconOnly(parent: Instance, options: { iconOnly: boolean? }?): boolean
	if options and options.iconOnly ~= nil then
		return options.iconOnly
	end
	if parent:IsA("GuiObject") then
		local height = parent.AbsoluteSize.Y
		if height <= 0 then
			-- Before the first layout pass, fall back to the declared offset height.
			height = parent.Size.Y.Offset
		end
		if height > 0 and height < 96 then
			return true
		end
	end
	return false
end

return function(parent: Instance, options: { iconOnly: boolean? }?): ImageLabel
	local tile = Instance.new("ImageLabel")
	tile.Name = "VantaLogo"
	tile.BackgroundTransparency = 1
	tile.ScaleType = Enum.ScaleType.Fit
	tile.Size = UDim2.fromOffset(48, 48)
	if assets.LogoVanta > 0 then
		tile.Image = "rbxassetid://" .. tostring(assets.LogoVanta)
	elseif game.GameId == 10787650062 then
		-- This experience uses native UI without requiring the editable image API.
		shield(tile)
	else
		local variant = if wantsIconOnly(parent, options) then "icon" else "full"
		local ready = pcall(function()
			local image = localTexture(variant)
			if image then
				tile.ImageContent = Content.fromObject(image)
			end
		end)
		if not ready or not textures[variant] then
			-- Editable images may be unavailable or the device may have exhausted its budget.
			shield(tile)
		end
	end
	tile.Parent = parent
	return tile
end
