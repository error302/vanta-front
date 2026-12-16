--!strict
local m = require("../src/shared/PracticeMath")
local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end
local function near(actual: number, expected: number): boolean
	return math.abs(actual - expected) < 1e-9
end

check(near(m.laneX(0, 8, 40, 7), 24), "lane starts at centre")
local quarter = math.pi * 16 / 7 / 2
check(near(m.laneX(quarter, 8, 40, 7), 40), "lane reaches max")
check(near(m.laneX(quarter * 3, 8, 40, 7), 8), "lane reaches min")
check(near(m.laneX(quarter * 4, 8, 40, 7), 24), "lane returns to centre")
local inside = true
for t = 0, 100, 1 do
	local x = m.laneX(t, 8, 40, 7)
	if x < 8 - 1e-9 or x > 40 + 1e-9 then
		inside = false
	end
end
check(inside, "lane stays in range")
check(near(m.laneX(5, 20, 20, 7), 20), "fixed lane centre")
check(m.health(100, 20) == 80, "damage reduces health")
check(m.health(10, 20) == 0, "health clamps at zero")
check(m.health(80, -5) == 80, "negative damage ignored")
check(m.health(120, 10) == 100, "health caps at max")
print(`practice.spec.luau: {count} checks passed`)
