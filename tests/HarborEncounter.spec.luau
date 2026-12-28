-- Pure deterministic encounter-brain tests for the Quay/NOVA loop.
local Encounter = require("../src/shared/HarborEncounter")
local patrol = require("../src/shared/HarborPatrol")
local T = Encounter.Tuning
local lane = patrol.lanes[1]
local DT = 1 / 60

local function near(a, b, eps)
	return math.abs(a - b) <= (eps or 0.06)
end

local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end

local function sense(px, pz, visible, canAttack, alive)
	return {
		visible = visible ~= false,
		alive = alive ~= false,
		canAttack = canAttack ~= false,
		px = px,
		pz = pz,
		py = 3,
	}
end

local function segmentDistance(px, pz, a, b)
	local dx, dz = b.x - a.x, b.z - a.z
	local len2 = dx * dx + dz * dz
	if len2 <= 1e-9 then
		return math.sqrt((px - a.x) ^ 2 + (pz - a.z) ^ 2)
	end
	local u = math.max(0, math.min(1, ((px - a.x) * dx + (pz - a.z) * dz) / len2))
	local qx, qz = a.x + dx * u, a.z + dz * u
	return math.sqrt((px - qx) ^ 2 + (pz - qz) ^ 2)
end

local function onAuthoredPath(x, z)
	local route = lane.route
	local n = #route
	for i = 1, n do
		if segmentDistance(x, z, route[i], route[i % n + 1]) <= 0.08 then
			return true
		end
	end
	local nearest, best = route[1], math.huge
	for _, point in route do
		local d = (point.x - lane.fallback.x) ^ 2 + (point.z - lane.fallback.z) ^ 2
		if d < best then
			nearest, best = point, d
		end
	end
	return segmentDistance(x, z, lane.fallback, nearest) <= 0.08
end

-- 1. Warmup -> patrol -> telegraph -> 2-shot burst -> punishable pause.
do
	local b = Encounter.new(lane, 7)
	b:reset(0, 55, 25.5)
	b.yaw = 0
	local px, pz = 55, 42
	local t = 0
	local fires = {}
	local transitions = {}
	local last = b.state
	local warmupFire = false
	while t < 9.5 do
		t += DT
		local events = b:step(DT, t, sense(px, pz, true, true, true))
		if t < T.warmup and #events > 0 then
			warmupFire = true
		end
		for _, e in events do
			assert(e.kind == "fire", "Only fire events are emitted")
			table.insert(fires, { t = t, jx = e.jx, jy = e.jy, jz = e.jz })
		end
		if b.state ~= last then
			table.insert(transitions, { t = t, state = b.state })
			last = b.state
		end
	end
	assert(not warmupFire, "Warmup must never fire")
	assert(#fires >= 4, "Expected two complete bursts, got " .. #fires)
	local first = fires[1].t
	assert(near(first, T.warmup + T.telegraph, 0.12), "First shot timing " .. first)
	assert(near(fires[2].t - fires[1].t, T.burstInterval, 0.05), "Burst interval " .. (fires[2].t - fires[1].t))
	-- Agile bots complete reposition faster; three bursts is the ceiling in 9.5s.
	local burstLimit = (lane.burstShots or T.burstShots) * 3
	assert(#fires <= burstLimit, "Pause and reposition must bound shots in 9.5s: " .. #fires)
	assert(b.lastSeen and near(b.lastSeen.x, px, 0.01), "Last seen position tracked")
	local seenStates = {}
	for _, tr in transitions do
		seenStates[tr.state] = true
	end
	for _, required in { "patrol", "telegraph", "burst", "pause", "reposition" } do
		assert(seenStates[required], "Missing state " .. required)
	end
	-- Pause is a readable recovery window: no shot for pause + at least interval.
	local pauseAt, pauseEnd
	for _, tr in transitions do
		if tr.state == "pause" and not pauseAt then
			pauseAt = tr.t
		elseif pauseAt and tr.state == "reposition" and not pauseEnd then
			pauseEnd = tr.t
		end
	end
	assert(
		pauseAt and pauseEnd and near(pauseEnd - pauseAt, T.pause, 0.1),
		"Pause duration " .. tostring(pauseAt) .. "->" .. tostring(pauseEnd)
	)
	for _, shot in fires do
		assert(not (shot.t > pauseAt + 0.03 and shot.t < pauseEnd), "Fired during punishable pause")
	end
end

-- 2. No instant 180-degree pivot: turn rate bounded, shot waits for aim.
do
	local b = Encounter.new(lane, 11)
	b:reset(0, 55, 25.5)
	b.yaw = 0
	local t = 0
	while t < T.warmup + DT do
		t += DT
		b:step(DT, t, sense(55, 42, false, true, true))
	end
	local behindX, behindZ = 55, 8
	local desired = math.atan2(behindX - b.x, behindZ - b.z)
	local noticeAt, firstFireAt = nil, nil
	local maxDelta = 0
	local priorYaw = b.yaw
	while t < 8 and not firstFireAt do
		t += DT
		local events = b:step(DT, t, sense(behindX, behindZ, true, true, true))
		local delta = math.abs(wrap(b.yaw - priorYaw))
		priorYaw = b.yaw
		maxDelta = math.max(maxDelta, delta)
		if b.state == "telegraph" and not noticeAt then
			noticeAt = t
		end
		if #events > 0 then
			assert(b.state == "burst", "Fire must come from burst")
			assert(
				math.abs(wrap(math.atan2(behindX - b.x, behindZ - b.z) - b.yaw)) <= T.aimTolerance + 1e-6,
				"Fired off aim"
			)
			firstFireAt = t
			break
		end
	end
	assert(noticeAt and firstFireAt, "Expected an eventual burst")
	assert(maxDelta <= T.turnRate * DT + 1e-4, "Turn rate exceeded " .. maxDelta)
	assert(firstFireAt - noticeAt >= (math.pi - T.aimTolerance) / T.turnRate - 0.05, "Half turn was instant")
	assert(math.abs(wrap(desired - b.yaw)) <= T.aimTolerance + 1e-6, "Final yaw did not settle on player")
end

-- 3. Lost sight during telegraph -> search last seen -> disengage -> patrol, no shots.
do
	local b = Encounter.new(lane, 13)
	b:reset(0, 55, 25.5)
	b.yaw = 0
	local t = 0
	local fires = 0
	local lostAt, searchAt, disengageAt, patrolAt = nil, nil, nil, nil
	local visitedSearch = false
	while t < T.warmup + 0.2 do
		t += DT
		local events = b:step(DT, t, sense(55, 42, true, true, true))
		fires += #events
	end
	assert(b.state == "telegraph", "Expected telegraph before hiding")
	local hideX, hideZ = 58, 36
	lostAt = t
	while t < T.warmup + 10 do
		t += DT
		local events = b:step(DT, t, sense(hideX, hideZ, false, true, true))
		fires += #events
		if b.state == "search" and not searchAt then
			searchAt = t
		end
		if disengageAt == nil and b.state == "search" then
			if not visitedSearch and math.sqrt((b.x - b.lastSeen.x) ^ 2 + (b.z - b.lastSeen.z) ^ 2) <= 0.6 then
				visitedSearch = true
			end
		end
		if b.state == "disengage" and not disengageAt then
			disengageAt = t
		end
		if disengageAt and b.state == "patrol" and not patrolAt then
			patrolAt = t
			break
		end
	end
	assert(fires == 0, "Bot fired after losing sight: " .. fires)
	assert(searchAt and near(searchAt - lostAt, 0, 0.06), "Search should start promptly")
	assert(
		disengageAt and near(disengageAt - searchAt, T.search, 0.12),
		"Search duration " .. tostring((disengageAt or 0) - (searchAt or 0))
	)
	assert(patrolAt, "Bot did not return to patrol")
	assert(onAuthoredPath(b.x, b.z), "Bot left authored path")
end

-- 3b. Reacquiring during search resumes telegraph and burst.
do
	local b = Encounter.new(lane, 17)
	b:reset(0, 55, 25.5)
	b.yaw = 0
	local t = 0
	while t < T.warmup + 0.2 do
		t += DT
		b:step(DT, t, sense(55, 42, true, true, true))
	end
	while t < T.warmup + 0.8 do
		t += DT
		b:step(DT, t, sense(55, 42, false, true, true))
	end
	assert(b.state == "search", "Expected search after hiding")
	local fires = 0
	while t < T.warmup + 4 and fires == 0 do
		t += DT
		fires += #b:step(DT, t, sense(55, 42, true, true, true))
	end
	assert(fires > 0, "Bot failed to re-engage visible player during search")
end

-- 4. Player death behaves like lost sight: no shots, search then disengage.
do
	local b = Encounter.new(lane, 19)
	b:reset(0, 55, 25.5)
	b.yaw = 0
	local t = 0
	while t < T.warmup + 0.6 do
		t += DT
		local events = b:step(DT, t, sense(55, 42, true, true, true))
		assert(#events == 0 or b.state == "burst", "Unexpected early shot")
		-- Stop just before first burst completes (first shot expected at 1.75).
		if t >= T.warmup + 0.50 then
			break
		end
	end
	local firesAfterDeath = 0
	local searchSeen = false
	while t < T.warmup + 10.5 do
		t += DT
		local events = b:step(DT, t, sense(55, 42, false, true, false))
		firesAfterDeath += #events
		if b.state == "search" then
			searchSeen = true
		end
	end
	assert(firesAfterDeath == 0, "Fired at dead player")
	assert(searchSeen, "Expected search after target death")
	assert(b.state == "patrol", "Expected patrol after disengage, got " .. b.state)
end

-- 5. Attacker cap: canAttack=false blocks engagement until released.
do
	local b = Encounter.new(lane, 23)
	b:reset(0, 55, 25.5)
	b.yaw = 0
	local t = 0
	local firesEarly = 0
	while t < T.warmup + 3 do
		t += DT
		firesEarly += #b:step(DT, t, sense(55, 42, true, false, true))
		assert(b.state ~= "telegraph" and b.state ~= "burst", "Engaged while attacker cap held")
	end
	assert(firesEarly == 0, "Attacker cap fired")
	local firesLate = 0
	while t < T.warmup + 5 and firesLate == 0 do
		t += DT
		firesLate += #b:step(DT, t, sense(55, 42, true, true, true))
	end
	assert(firesLate > 0, "Bot did not engage after cap released")
end

-- 6. Notice range gate.
do
	local b = Encounter.new(lane, 29)
	b:reset(0, 55, 25.5)
	b.yaw = 0
	local t = 0
	while t < T.warmup + 2 do
		t += DT
		local events = b:step(DT, t, sense(55, 25.5 + 60, true, true, true))
		assert(#events == 0 and b.state ~= "telegraph" and b.state ~= "burst", "Engaged beyond notice range")
	end
	local fired = false
	local targetX, targetZ = b.x, b.z + 40
	while t < T.warmup + 4 and not fired do
		t += DT
		fired = #b:step(DT, t, sense(targetX, targetZ, true, true, true)) > 0
	end
	assert(fired, "Did not engage inside notice range")
end

-- 7. Reposition picks a different route point for two approach lanes.
local function repositionTarget(playerX, playerZ)
	local b = Encounter.new(lane, 31)
	b:reset(0, 55, 25.5)
	b.yaw = math.atan2(playerX - b.x, playerZ - b.z)
	local t = 0
	while t < T.warmup + 5 do
		t += DT
		b:step(DT, t, sense(playerX, playerZ, true, true, true))
		if b.state == "reposition" then
			local goal = lane.route[b.navGoal]
			assert(goal, "Reposition needs a route goal")
			return goal.x, goal.z
		end
	end
	error("Never reached reposition")
end
local northX, northZ = repositionTarget(55, 42)
local southX, southZ = repositionTarget(55, 4)
assert(northX ~= southX or northZ ~= southZ, "Reposition did not change with approach lane")
assert(northZ < 15, "North approach should relocate to the far side of the pad")
assert(southZ > 20, "South approach should relocate to the north side")
assert(onAuthoredPath(northX, northZ) and onAuthoredPath(southX, southZ), "Relocation target off route")

-- 8. Determinism: same seed and inputs give identical shots and positions.
local function scripted(seed)
	local b = Encounter.new(lane, seed)
	local t = 0
	local out = {}
	while t < 14 do
		t += DT
		local phase = t % 5.5
		local visible = phase > 0.4 and phase < 3.1
		local px, pz = (if phase > 3 then 48 else 55), (if phase > 3 then 10 else 40)
		local events = b:step(DT, t, sense(px, pz, visible, true, true))
		for _, e in events do
			table.insert(out, { t = math.floor(t * 1000), jx = e.jx, jy = e.jy, jz = e.jz, state = b.state })
		end
	end
	table.insert(out, { t = 99999, x = b.x, z = b.z, yaw = b.yaw, state = b.state, seed = b.seed })
	return out
end
local runA, runB = scripted(4242), scripted(4242)
assert(#runA == #runB and #runA > 1, "Deterministic runs differ in length")
for i = 1, #runA do
	for k, value in runA[i] do
		assert(runB[i][k] == value, "Determinism mismatch at event " .. i .. " field " .. k)
	end
end

-- 9. Long mixed-stimulus walk stays on authored path and within speed budgets.
do
	local b = Encounter.new(lane, 37)
	local t = 0
	local px, pz = 55, 42
	local prevX, prevZ = b.x, b.z
	while t < 45 do
		t += DT
		local phase = t % 7
		if phase < 2 then
			px, pz = 55, 42
		elseif phase < 4 then
			px, pz = 49, 10
		else
			px, pz = 61, 30
		end
		local visible = phase < 1.2 or (phase > 3 and phase < 5.5)
		local events = b:step(DT, t, sense(px, pz, visible, true, true))
		assert(onAuthoredPath(b.x, b.z), "Left authored path at t=" .. string.format("%.2f", t) .. " " .. b.state)
		local moved = math.sqrt((b.x - prevX) ^ 2 + (b.z - prevZ) ^ 2)
		assert(moved <= lane.repositionSpeed * DT + 1e-4, "Movement speed exceeded at t=" .. t)
		prevX, prevZ = b.x, b.z
		for _, e in events do
			assert(math.abs(e.jx) <= 1.5 and math.abs(e.jy) <= 1.15 and math.abs(e.jz) <= 1.5, "Jitter out of bounds")
		end
	end
end

-- 10. Crossing into Exchange releases the attack slot, but camping
-- the pad or oscillating at its boundary cannot freeze KIFARU.
for _, dt in { 0.05, 0.1, DT } do
	local b = Encounter.new(patrol.lanes[2], 41)
	for i = 1, math.ceil(T.warmup / dt) + 2 do
		b:step(dt, i * dt, sense(18, 0))
	end
	assert(b.state == "telegraph", "Missing approach warning")
	local startX, startZ = b.x, b.z
	b:step(dt, 0, sense(15, 0))
	assert(b.state == "reposition" and not b:isAttacking(), "Commit must free attack slot")
	local warned, first
	for i = 1, math.ceil(5 / dt) do
		local t = i * dt
		local events = b:step(dt, t, sense(if i % 2 == 0 then 15 else 17, 0))
		if b.state == "telegraph" and not warned then
			warned = t
		end
		if #events > 0 then
			first = t
			break
		end
	end
	assert((b.x - startX) ^ 2 + (b.z - startZ) ^ 2 > 9, "Commit requires movement")
	assert(first and warned and first - warned >= T.telegraph - 0.001, "Must reacquire after lane entry")
end

-- 11. ECHO recovery window: the pause after a burst is the plain pause,
-- and after a reposition the bot holds the lane recovery window before
-- returning to patrol.
do
	local e = patrol.lanes[3]
	local b = Encounter.new(e, 43)
	b:reset(0, e.route[1].x, e.route[1].z)
	local t = 0
	local seenPause = false
	local seenRecovery = false
	local pauseMax, recoveryMax
	local recoveryStart, recoveryEnd
	while t < T.warmup + 14 do
		t += DT
		b:step(DT, t, sense(e.route[1].x, e.route[1].z + 30, true, true, true))
		if b.state == "pause" then
			seenPause = true
			if not pauseMax or b.timer > pauseMax then
				pauseMax = b.timer
			end
		end
		if b.state == "recovery" and not seenRecovery then
			seenRecovery = true
			recoveryStart = t
			if not recoveryMax or b.timer > recoveryMax then
				recoveryMax = b.timer
			end
		end
		if seenRecovery and b.state ~= "recovery" and not recoveryEnd then
			recoveryEnd = t
		end
		if seenRecovery and recoveryEnd and near(recoveryEnd - recoveryStart, e.recoveryWindow, 0.3) then
			break
		end
	end
	assert(seenPause, "ECHO never reached the pause after a burst")
	assert(seenRecovery, "ECHO never reached the recovery window after a reposition")
	assert(pauseMax and near(pauseMax, T.pause, 0.1), "ECHO pause should be the plain pause: " .. tostring(pauseMax))
	assert(
		recoveryMax and near(recoveryMax, e.recoveryWindow, 0.1),
		"recovery timer should be the lane recovery window: " .. tostring(recoveryMax)
	)
end

assert(patrol.lanes[2].commitRadius == 16, "KIFARU commit radius must be authored")
assert(patrol.lanes[3].recoveryWindow == 1.6, "ECHO recovery window must be authored")
assert(patrol.lanes[1].commitRadius == nil, "NOVA has no commit radius")
print(
	string.format(
		"Harbor encounter passed warmup/telegraph/burst/pause, turn rate, lost sight search/disengage, cap, range, relocation, determinism and authored-path checks (turn %.1f rad/s, telegraph %.2fs, burst %d x %.2fs, pause %.1fs, search %.1fs)",
		T.turnRate,
		T.telegraph,
		T.burstShots,
		T.burstInterval,
		T.pause,
		T.search
	)
)
