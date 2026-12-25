--!strict
-- Source file paths for the CC0 tracks under assets/audio/cc0.
-- These files are source-only: no Roblox asset IDs exist yet, so the
-- runtime stays silent until the owner uploads and registers them.
local Cc0Audio = {}

Cc0Audio.Sources = table.freeze({
	menuMusic = { "assets/audio/cc0/vf_cc0_title.mp3" },
	ambience = { "assets/audio/cc0/vf_cc0_airy.mp3" },
	hover = { "assets/audio/cc0/vf_cc0_hover.mp3" },
	victory = { "assets/audio/cc0/vf_cc0_victory.mp3" },
	gameplayBed = {
		"assets/audio/cc0/vf_cc0_sector.mp3",
		"assets/audio/cc0/vf_cc0_pulse.mp3",
		"assets/audio/cc0/vf_cc0_urgent.mp3",
		"assets/audio/cc0/vf_cc0_transmission.mp3",
	},
})

return table.freeze(Cc0Audio)
