--!strict
-- DEV_ONLY. Pure deterministic solo encounter brain. No Roblox services are touched
-- here, so headless tests can step the exact production decision loop.
-- Movement always follows the authored route loop or its fallback link.
local Encounter = {}
Encounter.__index = Encounter

Encounter.Tuning = table.freeze({
	telegraph = 0.55,
	burstShots = 2,
	burstInterval = 0.20,
	pause = 1.6,
	search = 2.4,
	warmup = 1.2,
	turnRate = 2.4,
	aimTolerance = 0.18,
	noticeRange = 52,
	repositionMax = 2.6,
	disengageHold = 0.9,
	searchScanRate = 1.5,
	damage = 7,
	health = 100,
	revive = 9,
	grace = 4,
	safeReviveRadius = 12,
})

local function wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

local function angleTo(dx: number, dz: number): number
	return math.atan2(dx, dz)
end

local function distanceSq(ax: number, az: number, bx: number, bz: number): number
	return (ax - bx) ^ 2 + (az - bz) ^ 2
end

local function segmentLength(a: any, b: any): number
	return math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
end

function Encounter.new(lane: any, seed: number?): any
	local self = setmetatable({}, Encounter)
	self.lane = lane
	self.route = lane.route
	self.fallback = lane.fallback
	self.patrolSpeed = lane.patrolSpeed or 3.6
	self.repositionSpeed = lane.repositionSpeed or 5.2
	self.noticeRange = lane.noticeRange or Encounter.Tuning.noticeRange
	self.burstShots = lane.burstShots or Encounter.Tuning.burstShots
	self.advanceCover = lane.advanceCover == true
	-- React once per approach, with hysteresis around the pad.
	self.commitRadius = lane.commitRadius
	self.recoveryWindow = lane.recoveryWindow
	self.initialSeed = seed or 1301
	self.seed = self.initialSeed
	-- Authored fallback link joins the route waypoint nearest to the fallback.
	local nearest, best = 1, math.huge
	for i, point in self.route do
		local d = distanceSq(point.x, point.z, self.fallback.x, self.fallback.z)
		if d < best then
			nearest, best = i, d
		end
	end
	self.fallbackIndex = nearest
	self:reset(0, nil, nil)
	return self
end

function Encounter:reset(_now: number, x: number?, z: number?): ()
	local T = Encounter.Tuning
	local n = #self.route
	self.seed = self.initialSeed
	local startX = if x then x else self.route[1].x
	local startZ = if z then z else self.route[1].z
	-- Snap to the nearest authored point so every later move stays on a verified path.
	local nearest, best = 1, math.huge
	for i, point in self.route do
		local d = distanceSq(point.x, point.z, startX, startZ)
		if d < best then
			nearest, best = i, d
		end
	end
	local fallbackD = distanceSq(self.fallback.x, self.fallback.z, startX, startZ)
	if fallbackD < best then
		self.x, self.z = self.fallback.x, self.fallback.z
		self.patrolFromFallback = true
		self.routeIndex = self.fallbackIndex
		self.segFrom = self.fallbackIndex
		self.segTo = self.fallbackIndex % n + 1
		local point = self.route[self.fallbackIndex]
		local dx, dz = point.x - self.x, point.z - self.z
		self.yaw = if dx * dx + dz * dz > 1e-6 then angleTo(dx, dz) else 0
	else
		local point = self.route[nearest]
		self.x, self.z = point.x, point.z
		self.patrolFromFallback = false
		self.segFrom = nearest
		self.segTo = nearest % n + 1
		self.routeIndex = self.segTo
		local target = self.route[self.routeIndex]
		local dx, dz = target.x - self.x, target.z - self.z
		self.yaw = if dx * dx + dz * dz > 1e-6 then angleTo(dx, dz) else 0
	end
	self.state = "warmup"
	self.timer = T.warmup
	self.lastSeen = nil
	self.visible = false
	self.shotsLeft = 0
	self.shotTimer = 0
	self.navGoal = nil
	self.navDir = 1
	self.navMode = nil
	self.navDone = false
	self.committed = false
	self.searchArrived = false
	self.fallbackMoving = false
	self.disengageArrived = false
end

function Encounter:isAttacking(): boolean
	return self.state == "telegraph" or self.state == "burst"
end

function Encounter:isEngaged(): boolean
	local s = self.state
	return s ~= "warmup" and s ~= "patrol"
end

-- Called when the bot is downed or the solo round is suspended.
function Encounter:cancel(): ()
	self.state = "warmup"
	self.timer = math.huge
	self.shotsLeft = 0
	self.shotTimer = 0
	self.navGoal = nil
	self.navMode = nil
	self.navDone = false
	self.lastSeen = nil
end

function Encounter:_random(): number
	self.seed = (self.seed * 1664525 + 1013904223) % 4294967296
	return self.seed / 4294967296
end

function Encounter:_jitter(): (number, number, number)
	local function range(lo: number, hi: number): number
		return lo + (hi - lo) * self:_random()
	end
	return range(-1.5, 1.5), range(-1.15, 1.15), range(-1.5, 1.5)
end

function Encounter:_turn(current: number, target: number, maxDelta: number): number
	local diff = wrap(target - current)
	if math.abs(diff) <= maxDelta then
		return wrap(target)
	end
	return wrap(current + (if diff > 0 then maxDelta else -maxDelta))
end

function Encounter:_turnToPlayer(px: number, pz: number, dt: number): ()
	local desired = angleTo(px - self.x, pz - self.z)
	self.yaw = self:_turn(self.yaw, desired, Encounter.Tuning.turnRate * dt)
end

function Encounter:_aimed(px: number, pz: number): boolean
	local desired = angleTo(px - self.x, pz - self.z)
	return math.abs(wrap(desired - self.yaw)) <= Encounter.Tuning.aimTolerance
end

-- Crossing the entry radius breaks aim and frees the attack slot. Require
-- a real withdrawal before rearming so the boundary cannot be spammed.
function Encounter:_crossedLane(px: number, pz: number): boolean
	if not self.commitRadius then
		return false
	end
	local center = self.lane.center
	local d = distanceSq(px, pz, center.x, center.z)
	if d > (self.commitRadius + 5) ^ 2 then
		self.committed = false
	end
	if self.committed or d > self.commitRadius ^ 2 then
		return false
	end
	self.committed = true
	return true
end

-- Moves along an authored straight segment at a fixed ground speed.
function Encounter:_moveToward(point: any, speed: number, dt: number): boolean
	local T = Encounter.Tuning
	local dx, dz = point.x - self.x, point.z - self.z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist <= 1e-6 then
		return true
	end
	self.yaw = self:_turn(self.yaw, angleTo(dx, dz), T.turnRate * dt)
	local step = speed * dt
	if step >= dist then
		self.x, self.z = point.x, point.z
		return true
	end
	local u = step / dist
	self.x += dx * u
	self.z += dz * u
	return false
end

-- Distance walking forward around the closed route loop from waypoint `from` to `to`.
function Encounter:_forwardDistance(from: number, to: number): number
	local n = #self.route
	local i = from
	local total = 0
	while i ~= to do
		local nextIndex = i % n + 1
		total += segmentLength(self.route[i], self.route[nextIndex])
		i = nextIndex
	end
	return total
end

-- Starts graph navigation to a route waypoint, choosing the shorter direction
-- from the bot's current position on segment segFrom->segTo.
function Encounter:_startNav(goalIndex: number, mode: string): ()
	local a, b = self.route[self.segFrom], self.route[self.segTo]
	local dx, dz = b.x - a.x, b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	local t = 0
	if len > 1e-9 then
		t = math.clamp(((self.x - a.x) * dx + (self.z - a.z) * dz) / (len * len), 0, 1)
	end
	local toFrom = t * len
	local toTo = (1 - t) * len
	local forwardTotal = toTo + self:_forwardDistance(self.segTo, goalIndex)
	local backwardTotal = toFrom + self:_forwardDistance(goalIndex, self.segFrom)
	self.navGoal = goalIndex
	self.navMode = mode
	self.navDone = false
	self.navDir = if forwardTotal <= backwardTotal then 1 else -1
	if self.patrolFromFallback then
		-- The fallback has just one safe link back to the circuit.
		self.navDir = -1
	end
end

-- Steps along verified route edges. Returns true when navGoal is reached.
function Encounter:_navStep(speed: number, dt: number): boolean
	if not self.navGoal then
		return true
	end
	local n = #self.route
	local targetIndex = if self.navDir > 0 then self.segTo else self.segFrom
	local target = self.route[targetIndex]
	if self:_moveToward(target, speed, dt) then
		self.patrolFromFallback = false
		if targetIndex == self.navGoal then
			-- Canonical forward invariant at the reached waypoint.
			self.segFrom = targetIndex
			self.segTo = targetIndex % n + 1
			self.navGoal = nil
			self.navMode = nil
			self.navDone = true
			return true
		end
		if self.navDir > 0 then
			self.segFrom = targetIndex
			self.segTo = targetIndex % n + 1
		else
			self.segFrom = (targetIndex - 2) % n + 1
			self.segTo = targetIndex
		end
	end
	return false
end

function Encounter:_beginTelegraph(px: number, pz: number): ()
	self.state = "telegraph"
	self.timer = Encounter.Tuning.telegraph
	self.shotsLeft = 0
	self.shotTimer = 0
	self.navGoal = nil
	self.navMode = nil
	self.navDone = false
	self.lastSeen = { x = px, z = pz }
end

function Encounter:_beginReposition(px: number, pz: number): ()
	local bestIndex, best = 1, -math.huge
	local dx, dz = px - self.x, pz - self.z
	for i, point in self.route do
		local d = distanceSq(point.x, point.z, px, pz)
		if self.recoveryWindow or self.commitRadius then
			-- Prefer lateral movement to retreating straight away from the player.
			local lateral = math.abs(dx * (point.z - self.z) - dz * (point.x - self.x))
			d = lateral + 0.15 * d
		elseif self.advanceCover then
			-- Advance toward cover away from the player along the authored route.
			local toFallback = distanceSq(point.x, point.z, self.fallback.x, self.fallback.z)
			d -= 0.1 * toFallback
		end
		if d > best then
			best, bestIndex = d, i
		end
	end
	self.state = "reposition"
	self.timer = Encounter.Tuning.repositionMax
	self:_startNav(bestIndex, "reposition")
end

function Encounter:_beginSearch(): ()
	local T = Encounter.Tuning
	self.state = "search"
	self.timer = T.search
	self.shotsLeft = 0
	self.shotTimer = 0
	self.searchArrived = false
	local target = self.lastSeen
	if not target then
		self.navGoal = nil
		self.navMode = nil
		self.searchArrived = true
		return
	end
	local bestIndex, best = 1, math.huge
	for i, point in self.route do
		local d = distanceSq(point.x, point.z, target.x, target.z)
		if d < best then
			best, bestIndex = d, i
		end
	end
	self:_startNav(bestIndex, "search")
	-- Already at the target waypoint: skip straight to scanning.
	local point = self.route[bestIndex]
	if distanceSq(point.x, point.z, self.x, self.z) <= 1e-6 then
		self.segFrom = bestIndex
		self.segTo = bestIndex % #self.route + 1
		self.navGoal = nil
		self.navMode = nil
		self.searchArrived = true
	end
end

function Encounter:_beginDisengage(): ()
	self.state = "disengage"
	self.timer = Encounter.Tuning.disengageHold
	self.shotsLeft = 0
	self.shotTimer = 0
	self.fallbackMoving = false
	self.disengageArrived = false
	self:_startNav(self.fallbackIndex, "fallback")
	if distanceSq(self.route[self.fallbackIndex].x, self.route[self.fallbackIndex].z, self.x, self.z) <= 1e-6 then
		self.segFrom = self.fallbackIndex
		self.segTo = self.fallbackIndex % #self.route + 1
		self.navGoal = nil
		self.navMode = nil
		self.fallbackMoving = true
	end
end

-- Returns the brain to patrol once a recovery window expires.
function Encounter:_endRecovery()
	self.state = "patrol"
	self.timer = 0
end

function Encounter:_stepBurst(
	dt: number,
	px: number,
	pz: number,
	visible: boolean,
	canAttack: boolean,
	events: { any }
): ()
	local T = Encounter.Tuning
	if not visible then
		self:_beginSearch()
		return
	end
	if not canAttack then
		return
	end
	self:_turnToPlayer(px, pz, dt)
	self.shotTimer -= dt
	if self.shotTimer <= 0 and self.shotsLeft > 0 and self:_aimed(px, pz) then
		local jx, jy, jz = self:_jitter()
		table.insert(events, { kind = "fire", jx = jx, jy = jy, jz = jz })
		self.shotsLeft -= 1
		self.shotTimer = T.burstInterval
		if self.shotsLeft <= 0 then
			self.state = "pause"
			self.timer = T.pause
			self.shotTimer = 0
		end
	end
end

-- step: sense: visible (server line-of-sight, smoke and spawn-grace filtered), alive,
-- px/pz/py (player root), canAttack (attacker cap). Returns fire events only.
function Encounter:step(dt: number, _now: number, sense: any?): { any }
	local T = Encounter.Tuning
	local events: { any } = {}
	local step = if dt > 0 then dt else 0
	local px = if sense and typeof(sense.px) == "number" then sense.px else self.x
	local pz = if sense and typeof(sense.pz) == "number" then sense.pz else self.z
	local canAttack = not sense or sense.canAttack ~= false
	local active = sense ~= nil and sense.visible == true and sense.alive ~= false and sense.grace ~= true
	local visible = false
	if active then
		local range = self.noticeRange
		visible = distanceSq(px, pz, self.x, self.z) <= range * range
	end
	self.visible = visible
	if visible and self.state ~= "warmup" and self.state ~= "disengage" then
		if self.lastSeen then
			self.lastSeen.x, self.lastSeen.z = px, pz
		else
			self.lastSeen = { x = px, z = pz }
		end
	end

	local state = self.state
	if visible and (state == "patrol" or state == "telegraph" or state == "search") and self:_crossedLane(px, pz) then
		self:_beginReposition(px, pz)
		self.timer = self.lane.commitTime
		return events
	end
	if state == "warmup" then
		self.timer -= step
		if self.timer <= 0 then
			self.state = "patrol"
			self.timer = 0
		end
	elseif state == "patrol" then
		if visible and canAttack then
			self:_beginTelegraph(px, pz)
			self:_turnToPlayer(px, pz, step)
		else
			local target = self.route[self.routeIndex]
			if self:_moveToward(target, self.patrolSpeed, step) then
				if self.patrolFromFallback then
					self.patrolFromFallback = false
					self.segFrom = self.routeIndex
					self.segTo = self.routeIndex % #self.route + 1
					self.routeIndex = self.segTo
				else
					local k = self.routeIndex
					self.segFrom = k
					self.segTo = k % #self.route + 1
					self.routeIndex = self.segTo
				end
			end
		end
	elseif state == "telegraph" then
		if not visible then
			self:_beginSearch()
		else
			self:_turnToPlayer(px, pz, step)
			self.timer -= step
			if self.timer <= 0 and canAttack and self:_aimed(px, pz) then
				self.state = "burst"
				self.shotsLeft = self.burstShots
				self.shotTimer = 0
				self.timer = 0
				-- Already turned this tick; fire the first shot without turning twice.
				self:_stepBurst(0, px, pz, visible, canAttack, events)
			end
		end
	elseif state == "burst" then
		self:_stepBurst(step, px, pz, visible, canAttack, events)
	elseif state == "pause" then
		if visible then
			self:_turnToPlayer(px, pz, step)
		end
		self.timer -= step
		if self.timer <= 0 then
			if visible and canAttack then
				self:_beginReposition(px, pz)
			elseif self.lastSeen then
				self:_beginSearch()
			else
				self.state = "patrol"
				self.timer = 0
				self.routeIndex = self.segTo
				self.patrolFromFallback = false
			end
		end
	elseif state == "reposition" then
		self.timer -= step
		local arrived = self:_navStep(self.repositionSpeed, step)
		if arrived or self.timer <= 0 then
			if not arrived then
				self.navGoal = nil
				self.navMode = nil
			end
			self.routeIndex = if self.patrolFromFallback then self.fallbackIndex else self.segTo
			if self.recoveryWindow then
				self.state = "recovery"
				self.timer = self.recoveryWindow
			elseif visible and canAttack then
				self:_beginTelegraph(px, pz)
			elseif self.lastSeen then
				self:_beginSearch()
			else
				self.state = "patrol"
			end
		end
	elseif state == "recovery" then
		self.timer -= step
		if self.timer <= 0 then
			self:_endRecovery()
		end
	elseif state == "search" then
		if visible and canAttack then
			self:_beginTelegraph(px, pz)
		else
			self.timer -= step
			if not self.searchArrived then
				if self:_navStep(self.repositionSpeed, step) then
					self.searchArrived = true
				end
			else
				self.yaw = wrap(self.yaw + T.searchScanRate * step)
			end
			if self.timer <= 0 then
				self:_beginDisengage()
			end
		end
	elseif state == "disengage" then
		if not self.disengageArrived then
			if not self.fallbackMoving then
				if self:_navStep(self.repositionSpeed, step) then
					self.fallbackMoving = true
				end
			elseif self:_moveToward(self.fallback, self.repositionSpeed, step) then
				self.disengageArrived = true
			end
		else
			self.timer -= step
			if self.timer <= 0 then
				self.state = "patrol"
				self.timer = 0
				self.patrolFromFallback = true
				self.routeIndex = self.fallbackIndex
				self.segFrom = self.fallbackIndex
				self.segTo = self.fallbackIndex % #self.route + 1
				local target = self.route[self.fallbackIndex]
				self.yaw = self:_turn(self.yaw, angleTo(target.x - self.x, target.z - self.z), T.turnRate * step)
			end
		end
	end
	return events
end

return Encounter
