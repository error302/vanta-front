--!strict
-- The canonical experience icon is the owner's vanta front logo.png.
-- Use the same Roblox thumbnail for all three views, even without EditableImage.
local source = require(script.Parent:WaitForChild("Config"):WaitForChild("BrandAssets")).LogoVanta

return function(parent: Instance, options: { iconOnly: boolean?, wordmark: boolean? }?): ImageLabel
	local tile = Instance.new("ImageLabel")
	tile.Name = "VantaLogo"
	tile.BackgroundTransparency = 1
	tile.ScaleType = Enum.ScaleType.Fit
	tile.Size = UDim2.fromOffset(48, 48)
	tile.Image = source
	if options and options.wordmark then
		tile.ImageRectOffset = Vector2.new(6, 108)
		tile.ImageRectSize = Vector2.new(138, 21)
	elseif options and options.iconOnly then
		tile.ImageRectOffset = Vector2.new(26, 9)
		tile.ImageRectSize = Vector2.new(98, 98)
	end
	tile.Parent = parent
	return tile
end
