--!strict
-- Share immutable cutouts across the gallery, slots and HUD. Decode only requested
-- tiles. Roblox may deny EditableImage allocation, in which case HudArt falls back.
local assetService = game:GetService("AssetService")
local encoding = game:GetService("EncodingService")
local rewards = require(game.ReplicatedStorage.shared.RewardSelection)
local side = 240
local size = Vector2.new(side, side)
local sheets: { [number]: EditableImage } = {}
local offsets: { [number]: Vector2 } = {}
local unavailable: { [number]: boolean } = {}

local function fill(index: number, page: number): EditableImage
	local atlas = sheets[page]
	if not atlas then
		-- Up to two sheets, 960x960 and 720x480. Reuse the same Content on all surfaces.
		local bounds = if page == 1 then Vector2.new(960, 960) else Vector2.new(720, 480)
		local created = assetService:CreateEditableImage({ Size = bounds })
		assert(created, "Reward sheet allocation unavailable")
		atlas = created
		sheets[page] = atlas
	end
	if not offsets[index] then
		local pixels = script.Parent:FindFirstChild("RewardPixels")
		local file = pixels and pixels:FindFirstChild(rewards.Order[index])
		assert(file and file:IsA("ModuleScript"), "Missing reward cutout")
		local packed = encoding:Base64Decode(buffer.fromstring(require(file)))
		local rgba = encoding:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
		assert(buffer.len(rgba) == side * side * 4, "Invalid reward cutout dimensions")
		local tile = (index - 1) % 16
		local columns = if page == 1 then 4 else 3
		local offset = Vector2.new(tile % columns, math.floor(tile / columns)) * side
		atlas:WritePixelsBuffer(offset, size, rgba)
		offsets[index] = offset
	end
	return atlas
end

return function(frame: Frame, name: string): ImageLabel?
	local index = table.find(rewards.names, name)
	if not index or unavailable[index] then
		return nil
	end
	local page = if index <= 16 then 1 else 2
	local ok, result = pcall(function()
		local atlas = fill(index, page)
		local art = Instance.new("ImageLabel")
		art.Name = "ItemArt"
		art.BackgroundTransparency = 1
		art.Size = UDim2.fromScale(1, 1)
		art.ImageContent = Content.fromObject(atlas)
		art.ImageRectOffset = offsets[index]
		art.ImageRectSize = size
		art.ScaleType = Enum.ScaleType.Fit
		art.Parent = frame
		return art
	end)
	if ok then
		return result
	end
	unavailable[index] = true
	return nil
end
