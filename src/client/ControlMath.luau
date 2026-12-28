--!strict
local M = {}
-- A held binding survives interruptions. Camera and prop resume together.
function M.canFocus(mode: string, stowed: boolean, refilling: boolean, mantling: boolean?): boolean
	return not mantling and not stowed and not refilling and mode ~= "Mantle" and mode ~= "Roll" and mode ~= "Dive"
end

function M.proneSwipe(dx: number, dy: number): boolean
	return dy >= 24 and dy > math.abs(dx) * 1.4
end
-- The server drops Aim presses during a climb and clears Aim on stow.
-- Only replay a still-held press on the first available frame.
function M.resumeAim(wasBlocked: boolean, blocked: boolean, held: boolean): boolean
	return wasBlocked and not blocked and held
end

-- Keyboard walk until Sprint is held. A full touch stick and a deliberate
-- forward gamepad stick may auto-run so phones and pads do not need an extra
-- button just to leave walk speed.
function M.wantsRun(sprintHeld: boolean, touchStick: boolean, gamepadStick: boolean?): boolean
	return sprintHeld or touchStick or gamepadStick == true
end

export type StickSprintLimits = {
	enter: number,
	release: number,
	forwardEnter: number,
	forwardRelease: number,
}

-- Gamepad left-stick sprint with hysteresis. Drift and partial tilts stay walk.
-- A deliberate forward push latches sprint until the stick eases back below the
-- release threshold or leaves the forward arc, so edge noise cannot flicker.
function M.stickSprint(latched: boolean, magnitude: number, forward: number, limits: StickSprintLimits): boolean
	if magnitude ~= magnitude or forward ~= forward then
		return false
	end
	if latched then
		return magnitude >= limits.release and forward >= limits.forwardRelease
	end
	return magnitude >= limits.enter and forward >= limits.forwardEnter
end

-- Round only a moving keyboard corner. Keep the first step, stop and
-- reversal native. A unit-length turn never changes the server speed cap.
function M.keyboardTurn(x: number, z: number, dx: number, dz: number, dt: number): (number, number)
	local dot = x * dx + z * dz
	if dot < -0.35 or dot > 0.9999 or x * x + z * z < 0.98 or dx * dx + dz * dz < 0.98 then
		return dx, dz
	end
	local remaining = math.atan2(dx * z - dz * x, dot) * math.exp(-32 * dt)
	local c, s = math.cos(remaining), math.sin(remaining)
	return dx * c - dz * s, dz * c + dx * s
end

-- A deliberate reversal can shed part of the old velocity. Never accelerate
-- into the requested heading or interfere with special movement.
function M.reverseBrake(mode: string, turn: number, against: number, speed: number, cap: number): number
	if mode ~= "Walk" and mode ~= "Sprint" and mode ~= "Tactical" then
		return 0
	end
	if turn >= -0.55 or against <= 8 or speed > cap + 1 then
		return 0
	end
	local weight = math.clamp((-turn - 0.55) / 0.35, 0, 1)
	return math.min(20, against * 0.7) * weight
end

-- Normalized support-hand reach, exchange and return on the server refill clock.
function M.exchange(phase: number): number
	local u = math.clamp(math.min((phase - 0.05) / 0.32, (0.94 - phase) / 0.29), 0, 1)
	return u * u * (3 - 2 * u)
end

-- The Roblox controls can load after the first layout pass.
-- Character facing yaw for a look direction, matching CFrame.Angles(0, yaw, 0).
-- Returns nil for a vertical or invalid view with no reliable heading.
function M.heading(x: number, z: number): number?
	if x ~= x or z ~= z or x * x + z * z < 0.0001 then
		return nil
	end
	return math.atan2(-x, -z)
end

function M.mapTop(originY: number, insetY: number): number
	return math.max(58, -originY, insetY)
end

function M.relayPoint(right: number, forward: number): (number, number)
	-- Match the 550-stud overhead lens and keep distant objectives inside the rim.
	local divisor = math.max(115.6, math.sqrt(right * right + forward * forward) / 0.37)
	return 0.5 + right / divisor, 0.5 - forward / divisor
end

function M.touchRadar(height: number, width: number, top: number): number
	return math.floor(math.max(56, math.min(142, height * 0.31, width * 0.19, height - top - 155)))
end

function M.mapSize(height: number, top: number): number
	local scale = math.clamp(height / 375, 0.8, 1.12)
	local available = height - 210 * scale - top - 24
	-- Short screens place RUN to the right of the map.
	if height < 340 then
		return math.min(52, math.floor(height * 0.2))
	end
	return math.clamp(math.floor(math.min(height * 0.26, available)), 58, 142)
end
-- Context cancellation bypasses this rule and always clears the latch.
function M.nextHeld(held: boolean, pressed: boolean, toggle: boolean): boolean
	if not toggle then
		return pressed
	end
	if pressed then
		return not held
	end
	return held
end
function M.look(before: number, after: number, gain: number): number
	local delta = (after - before + math.pi) % (math.pi * 2) - math.pi
	return if math.abs(delta) > 0.6 then after else after + delta * (gain - 1)
end
-- Accumulate the extra rotation a sensitivity gain adds. Native input is
-- measured between frames, so the presented frame never feeds back in.
function M.lead(lead: number, before: number, after: number, gain: number): number
	local delta = (after - before + math.pi) % (math.pi * 2) - math.pi
	if math.abs(delta) > 0.6 then
		return 0
	end
	return lead + (gain - 1) * delta
end
-- Shorten only the horizontal shoulder offset against a wall. The vertical
-- stance drop is not a wall probe and stays intact. distance is the ray hit.
function M.clearance(x: number, z: number, y: number, distance: number?): (number, number, number)
	local length = math.sqrt(x * x + z * z)
	if not distance or length < 0.0001 then
		return x, y, z
	end
	local reach = math.max(0, math.min(length, distance - 0.3))
	return x / length * reach, y, z / length * reach
end
function M.center(x: number, width: number, extent: number): number
	local edge = math.min(extent * 0.5, width * 0.5 + 4)
	return math.clamp(x, edge, extent - edge)
end
function M.intersects(dx: number, dy: number, w: number, h: number): boolean
	return math.abs(dx) < w * 0.5 + 2 and math.abs(dy) < h * 0.5 + 2
end
function M.impact(speed: number, elapsed: number): number
	local u = math.clamp(elapsed / 0.34, 0, 1)
	return math.clamp((speed - 10) / 44, 0, 1) * 0.34 * math.sin(math.pi * u) ^ 2 * (1 - u) * 1.65
end
-- Preview affects presentation only. Leave timed actions on their own clocks.
function M.preview(mode: string, low: boolean?, deadline: number, now: number, acknowledged: boolean): string
	if low == nil or acknowledged or now >= deadline then
		return mode
	end
	if
		mode == "Idle"
		or mode == "Walk"
		or mode == "Sprint"
		or mode == "Tactical"
		or mode == "Prone"
		or mode == "Crouch"
		or mode == "Focus"
	then
		if low then
			return "Prone"
		end
		if mode == "Prone" then
			return "Idle"
		end
	end
	return mode
end
-- Local responsiveness preview for fast locomotion transitions (slide/dive/roll/sprint)
-- while waiting for authoritative server VFMode replication.
function M.previewAction(mode: string, action: string?, deadline: number, now: number): string
	if not action or action == "" or now >= deadline then
		return mode
	end
	if mode == action or mode == "Mantle" or mode == "Airborne" then
		return mode
	end
	if action == "Crouch" and (mode == "Idle" or mode == "Walk" or mode == "Focus" or mode == "Prone") then
		return "Crouch"
	end
	if action == "Slide" or action == "Dive" or action == "Roll" then
		return action
	end
	if (action == "Sprint" or action == "Tactical") and (mode == "Idle" or mode == "Walk" or mode == "Sprint") then
		return action
	end
	return mode
end
function M.travel(distance: number, radius: number): number
	local t = math.clamp((distance - 5) / (radius - 5), 0, 1)
	return t * (0.72 + 0.28 * t)
end
-- Filter steering independently of the thumb's radial travel.
function M.stick(x: number, z: number, dx: number, dz: number, dt: number): (number, number)
	local mag = math.sqrt(dx * dx + dz * dz)
	if mag < 0.015 then
		return 0, 0
	end
	local speed = math.sqrt(x * x + z * z)
	local ux, uz = dx / mag, dz / mag
	local target = math.min(1, mag)
	if speed > 0.01 then
		local dot = (x * ux + z * uz) / speed
		if dot > -0.85 then
			local turn = math.atan2(x * uz - z * ux, speed * dot) * (1 - math.exp(-42 * dt))
			local c, s = math.cos(turn), math.sin(turn)
			ux, uz = (x * c - z * s) / speed, (z * c + x * s) / speed
		end
	end
	local nextSpeed = target + (speed - target) * math.exp(-(if target > speed then 32 else 48) * dt)
	return ux * nextSpeed, uz * nextSpeed
end
return M
