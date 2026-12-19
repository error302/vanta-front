--!strict
-- Provisional concept 02 from the project's vanta front logo.png.
-- Reuse one local texture across all menus. An approved cloud asset supersedes it.
local assets = require(script.Parent.Config.BrandAssets)
local texture: EditableImage? = nil
local attempted = false
local function localTexture(): EditableImage?
	if attempted then
		return texture
	end
	attempted = true
	local rows = require(script.Parent.VantaLogoPixels)
	local side = #rows
	local size = Vector2.new(side, side)
	local bytes = buffer.create(side * side * 4)
	local palette: { [number]: number } = {}
	for i = 0, 91 do
		local code = 35 + i
		if code >= 92 then
			code += 1
		end
		local red = if i >= 72 then math.round((i - 72) * 255 / 19) else math.round((i / 71) ^ 2 * 255)
		local green = if i >= 72 then math.round(red * 0.12) else red
		local blue = if i >= 72 then math.round(red * 0.08) else red
		palette[code] = 0xFF000000 + blue * 65536 + green * 256 + red
	end
	for y, row in rows do
		assert(#row == side, "Invalid VANTA logo row")
		for x = 1, side do
			buffer.writeu32(bytes, ((y - 1) * side + x - 1) * 4, palette[string.byte(row, x)])
		end
	end
	local image = game:GetService("AssetService"):CreateEditableImage({ Size = size })
	if image then
		image:WritePixelsBuffer(Vector2.zero, size, bytes)
		texture = image
	end
	return texture
end

-- Concept 02 reduced to its shield, operator profile, sight ticks and linked VF.
-- Coordinates use a 100-unit square so the same art fits the splash and header.
local function shield(tile: ImageLabel)
	local graphite, steel, silver = Color3.fromHex("11151B"), Color3.fromHex("77818B"), Color3.fromHex("E1DFDF")
	local red = Color3.fromHex("DD3728")
	local function bar(x: number, y: number, w: number, h: number, angle: number, color: Color3)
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
	local function line(x: number, y: number, u: number, v: number, width: number, color: Color3)
		local dx, dy = u - x, v - y
		bar((x + u) / 2, (y + v) / 2, math.sqrt(dx * dx + dy * dy) + 1, width, math.deg(math.atan2(dy, dx)), color)
	end
	bar(50, 35, 84, 30, 0, graphite)
	bar(50, 51, 68, 32, 0, graphite)
	for _, s in { -1, 1 } do
		bar(50 + 18 * s, 24, 39, 24, 21 * s, graphite)
		bar(50 + 26 * s, 54, 26, 19, 25 * s, graphite)
		bar(50 + 9 * s, 68, 40, 26, -35 * s, graphite)
	end
	for _, s in { -1, 1 } do
		local edge, knee = 50 + 42 * s, 50 + 34 * s
		line(50, 4, edge, 20, 3.4, silver)
		line(edge, 20, edge, 50, 3.4, steel)
		line(edge, 50, knee, 67, 3.4, steel)
		line(knee, 67, 50, 91, 3.4, steel)
		bar(50 + s * 25, 35, 11, 2.8, 0, red)
	end
	bar(50, 14, 2.8, 8, 0, red)
	bar(50, 79, 2.8, 13, 0, red)
	local helmet = bar(51, 31, 22, 21, 0, Color3.fromHex("424A52"))
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = helmet
	bar(57, 33, 14, 7, 8, graphite)
	bar(57, 30, 14, 2.2, 8, steel)
	line(32, 48, 48, 38, 8, Color3.fromHex("343B43"))
	line(15, 45, 25, 45, 7, silver)
	line(23, 44, 42, 74, 8, silver)
	line(41, 74, 59, 44, 8, silver)
	line(57, 45, 84, 45, 7, silver)
	line(61, 57, 76, 57, 7, silver)
	line(63, 55, 55, 68, 7, silver)
	line(55, 67, 55, 76, 7, silver)
end

return function(parent: Instance): ImageLabel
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
		local ready = pcall(function()
			local image = localTexture()
			if image then
				tile.ImageContent = Content.fromObject(image)
			end
		end)
		if not ready or not texture then
			-- Editable images may be unavailable or the device may have exhausted its budget.
			shield(tile)
		end
	end
	tile.Parent = parent
	return tile
end
