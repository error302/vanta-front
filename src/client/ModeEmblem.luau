--!strict
-- Baked color ramps for the original crests. Decode once on demand, without
-- image permissions or persistent scene objects. Every host owns its rows.
local modes = require(game.ReplicatedStorage.shared.GameModeConfig)
local data: buffer? = nil
type Strip = { color: ColorSequence, alpha: NumberSequence }
local cache: { [string]: { Strip } } = {}
local function ramps(mode: string): { Strip }
	if cache[mode] then
		return cache[mode]
	end
	if not data then
		local encoder = game:GetService("EncodingService")
		data = encoder:DecompressBuffer(
			encoder:Base64Decode(buffer.fromstring(require(script.Parent.ModePixels))),
			Enum.CompressionAlgorithm.Zstd
		)
	end
	local raw = data :: buffer
	local rows = {}
	local profile = mode == "AssaultProfile"
	local pos = if profile then 28800 else math.round(math.log(modes.Bits[mode], 2)) * 4800
	for y = 1, (if profile then 60 else 48) do
		local colors, alpha = {}, {}
		for i = 1, 20 do
			local time = buffer.readu8(raw, pos) / 95
			local color =
				Color3.fromRGB(buffer.readu8(raw, pos + 1), buffer.readu8(raw, pos + 2), buffer.readu8(raw, pos + 3))
			colors[i] = ColorSequenceKeypoint.new(time, color)
			alpha[i] = NumberSequenceKeypoint.new(time, 1 - buffer.readu8(raw, pos + 4) / 255)
			pos += 5
		end
		rows[y] = { color = ColorSequence.new(colors), alpha = NumberSequence.new(alpha) }
	end
	cache[mode] = rows
	return rows
end

return function(host: Instance, mode: string, size: number): Frame
	local image = host:FindFirstChild("ModeCrest") :: Frame?
	if not image then
		image = Instance.new("Frame")
		image.Name = "ModeCrest"
		image.BackgroundTransparency = 1
		image.Parent = host
	end
	local profile = mode == "AssaultProfile"
	image.Size = if profile then UDim2.fromScale(1, 1) else UDim2.fromOffset(size, size)
	image.Visible = profile or modes.Bits[mode] ~= nil
	if not image.Visible or image:GetAttribute("Mode") == mode then
		return image
	end
	image:SetAttribute("Mode", mode)
	image:ClearAllChildren()
	for i, ramp in ramps(mode) do
		local row = Instance.new("Frame")
		row.BorderSizePixel = 0
		row.BackgroundColor3 = Color3.new(1, 1, 1)
		if profile then
			row.Position = UDim2.fromScale(((i - 1) % 2) * 0.5, math.floor((i - 1) / 2) / 30)
			row.Size = UDim2.fromScale(0.5, 1 / 30)
		else
			row.Position = UDim2.fromScale(0, (i - 1) / 48)
			row.Size = UDim2.fromScale(1, 1 / 48)
		end
		local shade = Instance.new("UIGradient")
		shade.Color = ramp.color
		shade.Transparency = ramp.alpha
		shade.Parent = row
		row.Parent = image
	end
	return image
end
