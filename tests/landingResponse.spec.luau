-- Run the actual Footwork.advance state machine, separately from render timing.
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local reduced = false
local gui = { ReducedMotionEnabled = false }
local player = {
	GetAttribute = function(_, name)
		return name == "VFReducedMotion" and reduced
	end,
}
local shared = {
	ZeroMotion = require("../src/shared/ZeroMotion"),
	OperatorMotion = require("../src/shared/OperatorMotion"),
	AudioMixer = {},
}
local rig = luau.load(fs.readFile("src/client/Footwork.luau"), {
	injectGlobals = true,
	environment = {
		game = { ReplicatedStorage = { shared = shared }, Players = { LocalPlayer = player }, GuiService = gui },
		require = function(value)
			return value
		end,
		Vector3 = roblox.Vector3,
		RaycastParams = {
			new = function()
				return {}
			end,
		},
		script = { Parent = { GameAudio = {} } },
	},
})().localFeet

local function land(rate, speed)
	rig.resetBody()
	local dt = 1 / rate
	for _ = 1, math.floor(0.4 * rate) do
		rig.advance("Airborne", dt, -speed)
		assert(rig.absorption() == 0, "no ground impulse in the air")
	end
	local peak, hipAt, handsAt, highest = 0, 0, 0, 0
	for i = 1, rate do
		local _, impact = rig.advance("Walk", dt, 0)
		if impact > highest then
			highest, hipAt = impact, i
		end
		if rig.absorption() > peak then
			peak, handsAt = rig.absorption(), i
		end
	end
	assert(rig.absorption() == 0, "no residual arm offset")
	if peak > 0 then
		assert(handsAt > hipAt and (handsAt - hipAt) / rate < 0.12, "upper body trails ground contact")
	end
	return peak
end

for _, fps in { 30, 60, 120 } do
	local heavy = land(fps, 42)
	local light = land(fps, 21)
	assert(heavy > light and light > 0, "weight follows fall speed")
	assert(land(fps, 9) == 0, "steps stay quiet")
	reduced = true
	assert(land(fps, 42) == 0, "in-game reduced motion")
	reduced = false
	gui.ReducedMotionEnabled = true
	assert(land(fps, 42) == 0, "platform reduced motion")
	gui.ReducedMotionEnabled = false
	print(string.format("%d Hz light %.3f heavy %.3f", fps, light, heavy))
end
