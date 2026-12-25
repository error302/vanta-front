--!strict
local theme = require("../src/shared/Config/MenuTheme")
local brand = require("../src/shared/Config/BrandAssets")
local maps = require("../src/shared/MapRotationConfig").List()

local seen = {}
for _, map in maps do
	local id = brand.MapImages[map.id]
	assert(id and id > 0 and not seen[id], map.id)
	seen[id] = true
end
assert(brand.MapImages.TrainingFacility == 0, "Practice requires its own verified image")
assert(brand.LogoVanta:find("GameIcon&id=10787650062&", 1, true), "canonical brand")
for _, size in { { 280, 420 }, { 352, 560 }, { 560, 144 }, { 873, 484 }, { 1251, 484 }, { 1302, 552 } } do
	local w, h = size[1], size[2]
	local fit = theme.PlaylistLayout(w, h, #maps)
	local inner = w - 2 * fit.pad - 4
	assert(2 * fit.locationWidth + fit.locationGap <= inner, "direct play width")
	assert(fit.modeColumns * (fit.modeWidth + fit.modeGap) - fit.modeGap <= inner, "mode row width")
	assert(fit.galleryColumns * (fit.cardWidth + fit.galleryGap) - fit.galleryGap <= inner, "gallery row width")
	assert(fit.locationHeight >= 44 and fit.modeHeight >= 44 and fit.backHeight >= 44, "touch minimum")
	assert(fit.scrolls or fit.totalHeight + 16 <= fit.bodyHeight, "scroll contract")
	if w >= 873 then
		assert(fit.galleryColumns == #maps and not fit.scrolls, "desktop fit")
	end
end
print("Map picker layout, gallery IDs and icon passed")
