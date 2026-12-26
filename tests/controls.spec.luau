--!strict
-- Lune-runnable checks for HUD clamping, overlap and camera/landing math.
local m = require("../src/client/ControlMath")
local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end
local function near(actual: number, expected: number): boolean
	return math.abs(actual - expected) < 1e-9
end

for _, mode in { "Slide", "Dive", "Roll", "Mantle", "Airborne", "Crouch", "Prone", "Focus", "Idle" } do
	check(m.reverseBrake(mode, -1, 31, 31, 31) == 0, "protect " .. mode)
end
for _, mode in { "Walk", "Sprint", "Tactical" } do
	check(m.reverseBrake(mode, -1, 31, 31, 31) == 20, "bounded reversal")
	check(m.reverseBrake(mode, 0, 20, 31, 31) == 0, "no corner brake")
	check(m.reverseBrake(mode, -1, 31, 35, 31) == 0, "leave external velocity alone")
	for along = -31, 31 do
		local nextSpeed = along + m.reverseBrake(mode, -0.82, -along, 31, 31)
		check(math.abs(nextSpeed) <= math.abs(along) and along * nextSpeed >= 0, "only dissipate")
	end
end
check(m.proneSwipe(8, 24), "intentional downward swipe")
check(not m.proneSwipe(0, 23), "ignore small movement")
check(not m.proneSwipe(19, 25), "ignore diagonal")
check(not m.proneSwipe(0, -32), "ignore upward swipe")
check(m.center(-4, 40, 300) == 24, "left edge clamp")
check(m.center(310, 40, 300) == 276, "right edge clamp")
check(m.center(60, 40, 300) == 60, "inside bounds")
check(m.center(150, 41, 301) == 150, "odd extent keeps a centered control")
check(m.center(10, 40, 20) == 10, "extent narrower than the control centers it")

check(m.intersects(9, -8, 40, 40), "overlap")
check(m.intersects(21.9, 0, 40, 40), "touching margin")
check(not m.intersects(22, 4, 40, 40), "horizontal separation")
check(not m.intersects(0, 22, 40, 40), "vertical separation")

check(m.look(0.4, 0.4, 2) == 0.4, "zero delta stays fixed")
check(near(m.look(0, 0.1, 1.5), 0.15), "gain scales delta")
check(near(m.look(0.2, 0.5, 0), 0.2), "zero gain keeps the prior angle")
check(near(m.look(math.pi - 0.1, -math.pi + 0.1, 0.5), -math.pi), "angle wrap")
check(m.look(0, 1, 2) == 1, "large camera jump is not scaled")
local lead = 0
for _ = 1, 10 do
	lead = m.lead(lead, 0, 0.1, 2)
end
check(near(lead, 1), "gain accumulates a steady delta without feedback")
check(near(m.lead(0, 0, 0.1, 2), 0.1) and near(m.lead(0.1, 0, 0.1, 2), 0.2), "gain two does not alternate")
check(m.lead(lead, 0, 0.1, 1) == lead, "gain one keeps the accumulated lead")
check(m.lead(lead, 0, 1, 2) == 0, "large camera jump clears the lead")
check(near(m.lead(0, 0, -0.1, 2), -0.1), "negative delta")
check(near(m.lead(0, math.pi - 0.1, -math.pi + 0.1, 2), 0.2), "wrapped delta")
local cx, cy, cz = m.clearance(1.72, 0, -3.32, nil)
check(cx == 1.72 and cy == -3.32 and cz == 0, "no wall keeps the full offset")
cx, cy, cz = m.clearance(1.72, 0, -3.32, 1)
check(near(cx, 0.7) and cy == -3.32 and cz == 0, "wall shortens only the shoulder")
cx, cy, cz = m.clearance(1.72, 0, -3.32, 0.2)
check(cx == 0 and cy == -3.32, "near wall clears the shoulder but keeps the drop")
cx, cy, cz = m.clearance(0, 0, -3.32, 1)
check(cx == 0 and cz == 0 and cy == -3.32, "vertical offset ignores walls")

check(m.impact(9, 0.1) == 0, "gentle fall ignored")
check(m.impact(10, 0.1) == 0, "threshold ignored")
check(m.impact(60, 0) == 0 and m.impact(60, 0.34) < 1e-9, "impact ends")
check(m.impact(60, -1) == 0, "negative elapsed ignored")
check(m.impact(50, 0.12) > m.impact(20, 0.12), "faster fall has more dip")
check(near(m.impact(90, 0.12), m.impact(54, 0.12)), "impact speed is capped")
check(m.preview("Idle", true, 1, 0, false) == "Prone", "immediate descent")
check(m.preview("Prone", false, 1, 0, false) == "Idle", "immediate rise")
check(m.preview("Walk", true, 1, 0, true) == "Walk", "authority corrects rejection")
check(m.preview("Idle", true, 1, 1, false) == "Idle", "timeout")
for _, mode in { "Dive", "Roll", "Slide", "Mantle", "Airborne" } do
	check(m.preview(mode, true, 1, 0, false) == mode, "respect " .. mode)
end
for _, fps in { 30, 60, 120 } do
	local x, z = m.stick(0, -1, 1, 0, 1 / fps)
	check(near(x * x + z * z, 1) and x > 0 and z < 0, "corner preserves speed")
	x, z = m.stick(0, -1, 0, 1, 1 / fps)
	check(z == 1 and x == 0, "reverse without sideways drift")
	x, z = m.stick(x, z, 0, 0, 1 / fps)
	check(x == 0 and z == 0, "release")
	for _ = 1, fps / 2 do
		x, z = m.stick(x, z, 0.3, 0.4, 1 / fps)
	end
	check(math.abs(x - 0.3) < 0.001 and math.abs(z - 0.4) < 0.001, "partial diagonal")
end
check(m.travel(5, 55) == 0, "thumb rest")
check(m.travel(12, 55) < 0.2, "small walk")
check(m.travel(30, 55) > 0.4 and m.travel(30, 55) < 0.6, "half walk")
check(m.travel(48, 55) < 0.9 and m.travel(53, 55) > 0.9, "sprint threshold")
check(m.travel(120, 55) == 1, "bounded overtravel")
check(m.heading(0, -1) == 0, "forward heading")
check(near(m.heading(1, 0), -math.pi / 2), "right heading")
local back = m.heading(0, 1)
check(back ~= nil and near(math.abs(back), math.pi), "reverse heading")
check(m.heading(0, 0) == nil and m.heading(0 / 0, 1) == nil, "vertical or invalid view has no heading")
local heading = m.heading(-math.sin(0.75), -math.cos(0.75))
check(heading ~= nil and near(heading, 0.75), "heading points the root along the view")
check(m.mapTop(0, 0) == 58, "reserve controls during startup")
check(m.mapTop(-58, 58) == 58, "avoid double inset")
check(m.mapTop(0, 74) == 74 and m.mapTop(-80, 58) == 80, "respect taller top bars")
local rx, ry = m.relayPoint(0, 0)
check(rx == 0.5 and ry == 0.5, "on relay")
rx, ry = m.relayPoint(11.56, 23.12)
check(near(rx, 0.6) and near(ry, 0.3), "right and ahead")
rx, ry = m.relayPoint(-300, -400)
check(near(rx, 0.278) and near(ry, 0.796), "distant relay stays on bearing within rim")
check(m.mapSize(381, 58) == 85, "keep map clear of run below top bar")
check(m.mapSize(270, 58) <= 52, "compact map stays left of run")
check(m.mapSize(1080, 58) == 142, "cap desktop map")
for _, active in { false, true } do
	check(m.nextHeld(active, true, false), "hold starts")
	check(not m.nextHeld(active, false, false), "hold ends")
	check(m.nextHeld(active, true, true) ~= active, "press flips toggle")
	check(m.nextHeld(active, false, true) == active, "release preserves toggle")
end
for _, mode in { "Mantle", "Roll", "Dive" } do
	check(not m.canFocus(mode, false, false), mode .. " interrupts focus")
end
check(not m.canFocus("Idle", true, false), "stow interrupts focus")
check(not m.canFocus("Focus", false, true), "refill interrupts focus")
check(m.canFocus("Crouch", false, false), "crouched focus resumes")
check(not m.canFocus("Idle", false, false, true), "mantle timestamp arrives before mode")
check(not m.canFocus("Mantle", false, false, false), "mode outlasts mantle timestamp")
local blocked = false
local resumes = 0
for _, frame in { { true, true }, { true, true }, { false, true }, { false, true }, { true, true }, { false, false } } do
	if m.resumeAim(blocked, frame[1], frame[2]) then
		resumes += 1
	end
	blocked = frame[1]
end
check(resumes == 1, "one held aim resumes and released aim stays off")
check(m.exchange(0) == 0 and m.exchange(1) == 0, "support starts and ends on grip")
check(m.wantsRun(false, false) == false, "keyboard walk does not auto-run")
check(m.wantsRun(true, false) == true, "held sprint starts a run")
check(m.wantsRun(false, true) == true, "full touch stick may auto-run")
check(m.wantsRun(true, true) == true, "touch sprint still runs")
check(m.exchange(0.4) == 1 and m.exchange(0.6) == 1, "support at exchange")
for _, hz in { 30, 60, 120 } do
	local previous = 0
	for frame = 1, hz do
		local current = m.exchange(frame / hz)
		assert(
			current >= 0 and current <= 1 and math.abs(current - previous) <= 5.2 / hz,
			"Support reach exceeded its rate or bounds"
		)
		previous = current
	end
	check(previous == 0, "bounded return at " .. hz)
end
print(`controls.spec.luau: {count} checks passed`)
