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

check(m.impact(9, 0.1) == 0, "gentle fall ignored")
check(m.impact(10, 0.1) == 0, "threshold ignored")
check(m.impact(60, 0) == 0 and m.impact(60, 0.34) < 1e-9, "impact ends")
check(m.impact(60, -1) == 0, "negative elapsed ignored")
check(m.impact(50, 0.12) > m.impact(20, 0.12), "faster fall has more dip")
check(near(m.impact(90, 0.12), m.impact(54, 0.12)), "impact speed is capped")
print(`controls.spec.luau: {count} checks passed`)
