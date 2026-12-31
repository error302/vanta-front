--!strict
-- The game icon already hosts the owner-supplied VANTA FRONT logo.
-- Map photographs verified in Studio are listed in MAP-09. Zero keeps the
-- fallback for unavailable artwork, studio branding or sound.
local BrandAssets = {
	LogoStudio = 0,
	LogoVanta = "rbxthumb://type=GameIcon&id=10787650062&w=150&h=150",
	MapImages = {
		TrainingFacility = 0,
		DeadHarbor = 116781062412309,
		Gridshift = 84858732551078,
		SectorZero = 113045935845677,
		TheGrid = 83607953473635,
		BlackoutPier = 122632237433175,
	},
	Audio = {
		intro = 0,
		menuMusic = 95697479932853, -- Undertow, owner-approved 72 s stereo master
		ambience = 0,
		hover = 0,
		confirm = 0,
		back = 0,
		queue = 0,
		deploy = 0,
	},
}

return table.freeze(BrandAssets)
