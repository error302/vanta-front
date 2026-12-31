--!strict
-- DEV_ONLY. One place for the harbor art's client quality and comfort gates.
-- Safe to require on the server (LocalPlayer is nil there, so everything stays high).
local players = game:GetService("Players")
local quality = {}
local constrained = false

function quality.constrained(): boolean
	return constrained
end

-- One client-side budget for decorative work. Never change engine or player settings.
function quality.setConstrained(value: boolean)
	constrained = value
end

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

-- 0 = existing lightweight pavement, 1 = albedo, 2 = full surface detail.
function quality.quayTier(): number
	if quality.low() then
		return 0
	end
	return if quality.preset() == "High" and not constrained then 2 else 1
end

function quality.showFilm(sheen: boolean, touch: boolean): boolean
	return not constrained and not quality.low() and (not sheen or not touch or quality.preset() == "High")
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
	if constrained or quality.reduced() or quality.menuOpen() then
		return 0
	end
	return if quality.low() then base * 0.45 else base
end

-- Decorative point lights: off on Low and while the lobby covers the world.
function quality.lights(): boolean
	return not constrained and not quality.low() and not quality.menuOpen()
end

-- Distant stack vapour shares the weather budget. Keep the touch tier
-- sparse even when a high graphics preset has been selected.
function quality.steamRate(map: string, touch: boolean): number
	if map ~= "DeadHarbor" or quality.reduced() or not quality.lights() then
		return 0
	end
	return if touch then 2 else 4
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

-- Only the deployed solo arena uses these visual proxies. Player rigs have
-- their own observer path and authoritative collisions stay on the server.
function quality.showGuards(map: string?, menu: boolean?, pvp: boolean?): boolean
	return map == "DeadHarbor" and not menu and not pvp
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

-- Signed distance to the four side planes. Include the whole sign, a
-- strafe margin and the camera turn allowance supplied by the caller.
function quality.inView(x: number, y: number, z: number, radius: number,
	tx: number, ty: number, nx: number, ny: number): boolean
	local margin = radius + 5
	return math.abs(x) <= z * tx + margin * nx and math.abs(y) <= z * ty + margin * ny
end

-- Half-diagonal in studs of what a top-down camera at `height` can see. Used to
-- cull the minimap's viewport clones to the area the lens can actually render.
function quality.mapViewRadius(height: number, fieldOfView: number): number
	return height * math.tan(math.rad(fieldOfView) / 2) * math.sqrt(2)
end

-- Only the outside shoulder view can put the perimeter between the lens
-- and the player. Never hide the far side or an edge the player faces.
function quality.foregroundEdge(position: number, look: number, half: number): number
	if position > half - 0.65 and look < -0.05 then
		return 1
	elseif position < -half + 0.65 and look > 0.05 then
		return -1
	end
	return 0
end

-- Ignore individual loading stalls. Drop the volumetric layer only when
-- two windows are over budget. A preset change gives the GPU a fresh trial.
function quality.weatherPressure(previous: number, elapsed: number, frames: number): number
	if frames > 0 and elapsed > frames / 30 then
		return math.min(previous + 1, 2)
	end
	return 0
end

-- Keep Medium's lighting, rain and surface detail while shedding the two
-- screen-sized passes first. Once reduced, stay stable until a new deployment
-- or preset. Otherwise the frames we regain immediately undo the saving.
function quality.skyWindow(previous: number, elapsed: number, frames: number): number
	if previous >= 2 then
		return 2
	end
	return if frames > 0 and frames < 58 * elapsed then previous + 1 else 0
end

-- Require three further slow windows after the sky settles. A single
-- spawn, load or UI transition must not flatten the rest of the match.
function quality.shadowWindow(previous: number, elapsed: number, frames: number): number
	if previous >= 3 then
		return 3
	end
	return if frames > 0 and frames < 58 * elapsed then previous + 1 else 0
end

-- Only after cheaper fallbacks have settled. Keep a stable scene through the
-- rest of this deployment rather than pulsing the lights at the threshold.
function quality.detailWindow(previous: number, elapsed: number, frames: number): number
	if previous >= 3 then
		return 3
	end
	return if frames > 0 and elapsed >= 1.25 and frames < 58 * elapsed then previous + 1 else 0
end

-- Hysteresis avoids toggling every time the scene crosses 30 FPS.
function quality.weatherWindow(pressure: number, recovery: number, elapsed: number, frames: number): (number, number)
	if pressure < 2 then
		return quality.weatherPressure(pressure, elapsed, frames), 0
	end
	local good = if frames >= 42 * elapsed then recovery + 1 else 0
	if good >= 4 then
		return 0, 0
	end
	return 2, good
end

-- Bound the cumulative displacement at the edge of the circular minimap.
function quality.mapMoved(distance: number, angle: number, pixels: number, span: number): boolean
	return (distance / span + math.abs(math.sin(angle / 2))) * pixels >= 0.5
end

return quality
