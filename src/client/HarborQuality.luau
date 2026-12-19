--!strict
-- DEV_ONLY. One place for the harbor art's client quality and comfort gates.
-- Safe to require on the server (LocalPlayer is nil there, so everything stays high).
local players = game:GetService("Players")
local quality = {}

local function localPlayer(): Player?
	return players.LocalPlayer
end

function quality.preset(): string
	local player = localPlayer()
	return if player then player:GetAttribute("VFGraphicsPreset") or "Medium" else "Medium"
end

function quality.low(): boolean
	return quality.preset() == "Low"
end

function quality.reduced(): boolean
	local player = localPlayer()
	return player ~= nil and player:GetAttribute("VFReducedMotion") == true
end

function quality.menuOpen(): boolean
	local player = localPlayer()
	return player ~= nil and player:GetAttribute("VFMenuOpen") == true
end

-- Emission rate for a decorative emitter: zero while hidden or reduced, lower on Low.
function quality.rate(base: number): number
	if quality.reduced() or quality.menuOpen() then
		return 0
	end
	return if quality.low() then base * 0.45 else base
end

-- Decorative point lights: off on Low and while the lobby covers the world.
function quality.lights(): boolean
	return not quality.low() and not quality.menuOpen()
end

-- Seconds between deferred solves for a subject `distance` studs away.
-- Zero means every frame. Offscreen subjects are refreshed least often, then
-- distance tiers, so nearby motion keeps its full rate.
function quality.solveInterval(distance: number, outside: boolean): number
	if outside then
		return 0.1
	elseif distance > 140 then
		return 0.05
	elseif distance > 90 then
		return 1 / 24
	elseif distance > 70 then
		return 1 / 30
	end
	return 0
end

-- Half-diagonal in studs of what a top-down camera at `height` can see. Used to
-- cull the minimap's viewport clones to the area the lens can actually render.
function quality.mapViewRadius(height: number, fieldOfView: number): number
	return height * math.tan(math.rad(fieldOfView) / 2) * math.sqrt(2)
end

return quality
