--!strict
-- Replaceable brand and audio placeholders. Zero means "not uploaded yet";
-- the client then draws an original procedural placeholder instead of an
-- image or plays no sound. Add approved Roblox asset IDs here only after the
-- files are uploaded under the production owner and listed in ASSET_REGISTER.csv.
local BrandAssets = {
	LogoStudio = 0,
	LogoVanta = 0,
	MapImages = {
		TrainingFacility = 0,
		DeadHarbor = 0,
		SectorZero = 0,
		TheGrid = 0,
	},
	Audio = {
		intro = 0,
		menuMusic = 0,
		ambience = 0,
		hover = 0,
		confirm = 0,
		back = 0,
		queue = 0,
		deploy = 0,
	},
}

return table.freeze(BrandAssets)
