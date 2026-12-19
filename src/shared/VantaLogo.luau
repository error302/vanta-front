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

return function(parent: Instance): ImageLabel
	local tile = Instance.new("ImageLabel")
	tile.Name = "VantaLogo"
	tile.BackgroundTransparency = 1
	tile.ScaleType = Enum.ScaleType.Fit
	tile.Size = UDim2.fromOffset(48, 48)
	if assets.LogoVanta > 0 then
		tile.Image = "rbxassetid://" .. tostring(assets.LogoVanta)
	else
		local ready = pcall(function()
			local image = localTexture()
			if image then
				tile.ImageContent = Content.fromObject(image)
			end
		end)
		if not ready or not texture then
			-- Editable images may be unavailable or the device may have exhausted its budget.
			local typeMark = Instance.new("TextLabel")
			typeMark.Name = "TypeMark"
			typeMark.BackgroundTransparency = 1
			typeMark.Size = UDim2.fromScale(1, 0.58)
			typeMark.Position = UDim2.fromScale(0, 0.19)
			typeMark.TextScaled = true
			typeMark.TextColor3 = Color3.fromHex("E1DFDF")
			typeMark.Font = Enum.Font.GothamBlack
			typeMark.Text = "VF"
			typeMark.Parent = tile
			local rule = Instance.new("Frame")
			rule.BorderSizePixel = 0
			rule.Size = UDim2.fromScale(0.7, 0.025)
			rule.Position = UDim2.fromScale(0.15, 0.78)
			rule.BackgroundColor3 = Color3.fromHex("D33327")
			rule.Parent = tile
		end
	end
	tile.Parent = parent
	return tile
end
