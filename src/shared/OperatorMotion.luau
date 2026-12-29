--!strict
-- ZERO contact solver owns the feet. Capture contributes weight and the free
-- limb only. No displacement is ever applied to the HumanoidRootPart.
local data = if script then require(script.Parent.MotionSamples) else require("./MotionSamples")
local function at(channel: {number}, t: number): number
	if t >= 1 then
		return channel[#channel]
	end
	local x = math.clamp(t, 0, 1) * (#channel - 1)
	local i = math.min(math.floor(x) + 1, #channel - 1)
	return channel[i] + (channel[i+1] - channel[i]) * (x - i + 1)
end

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function gait(t: number, run: number, crouch: number, swing: boolean): number
	if crouch >= 1 then
		return at(if swing then data.CrouchLift else data.Crouch, t)
	end
	local walk = at(if swing then data.WalkLift else data.Walk, t)
	if run <= 0 and crouch <= 0 then
		return walk
	end
	local jog = at(if swing then data.JogLift else data.Jog, t)
	local fast = at(if swing then data.SprintLift else data.Sprint, t)
	local value = if run < 0.5 then mix(walk, jog, run * 2) else mix(jog, fast, run * 2 - 1)
	return if crouch <= 0 then value else mix(value, at(if swing then data.CrouchLift else data.Crouch, t), crouch)
end

local function landing(speed: number, elapsed: number, airborne: number): number
	if airborne < 0.08 or elapsed <= 0 or elapsed >= 0.34 then
		return 0
	end
	return math.clamp((speed - 10) / 44, 0, 1) * 0.34 * at(data.Land, elapsed / 0.54)
end

local function jump(time: number, vertical: number): number
	local launch = at(data.Launch, time / 0.26)
	local float = 0.54 + 0.15 * at(data.Float, (time / 0.65) % 1)
	local tuck = mix(launch, float, math.clamp((time - 0.13) / 0.13, 0, 1))
	return tuck * math.clamp(1 + vertical / 40, 0, 1) * math.min(time / 0.07, 1)
end

local function climb(t: number): (number, number)
	local w = math.sin(math.pi * math.clamp(t, 0, 1))
	return w * (0.42 + 0.68 * at(data.Vault, t)), w * (0.63 + 0.55 * at(data.Knee, t))
end

local function crawl(t: number): (number, number)
	return at(data.Crawl, t) * 2 - 1, at(data.CrawlRise, t)
end

local function slide(t: number): number
	-- Both clips share endpoints, so reversing a cancelled slide is continuous.
	return mix(at(data.Drop, t), 1 - at(data.Stand, 1-t), 0.42)
end

return table.freeze({gait=gait, landing=landing, jump=jump, climb=climb, crawl=crawl, slide=slide})
