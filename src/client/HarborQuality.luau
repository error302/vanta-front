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

-- The pause overlay can hide effects, but should never tear down a live arena.
function quality.sceneKey(deployed: string?, id: string, tier: number): string
	return if deployed == "DeadHarbor" then id .. tier else ""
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

-- Keep the fractional remainder for scheduling, separate from the time the
-- animation actually advances. A 24 Hz solver on a 40 Hz display would
-- otherwise fall to 20 Hz, then to 15 Hz at only 30 displayed frames/s.
function quality.solveDue(credit: number, dt: number, period: number): (boolean, number)
	if period == 0 then
		return true, 0
	end
	local nextCredit = credit + dt
	if nextCredit + 1e-7 < period then
		return false, nextCredit
	end
	return true, math.max(0, nextCredit - period) % period
end

-- Signed distances to the outward face and the plane behind the camera.
-- Leave room for a full strafe between visibility checks.
function quality.paintVisible(facing: number, depth: number, radius: number, distance: number, limit: number): boolean
	return facing >= -5 and depth >= -radius - 6 and (limit <= 0 or distance <= limit + radius + 6)
end

-- Half-diagonal in studs of what a top-down camera at `height` can see. Used to
-- cull the minimap's viewport clones to the area the lens can actually render.
function quality.mapViewRadius(height: number, fieldOfView: number): number
	return height * math.tan(math.rad(fieldOfView) / 2) * math.sqrt(2)
end

-- Ignore individual loading stalls. Drop the volumetric layer only when
-- two windows are over budget. A preset change gives the GPU a fresh trial.
function quality.weatherPressure(previous: number, elapsed: number, frames: number): number
	if frames > 0 and elapsed > frames / 30 then
		return math.min(previous + 1, 2)
	end
	return 0
end

return quality
