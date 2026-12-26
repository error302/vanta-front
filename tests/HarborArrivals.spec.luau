--!strict
local map = require("../src/shared/DeadHarbor")
local patrol = require("../src/shared/HarborPatrol")
local arrivals = require("../src/shared/HarborArrivals")
local count = { [1] = 0, [-1] = 0 }
for _, entry in arrivals.entries do
	local free, obstacle = patrol.segmentClear(entry.x, entry.z, entry.x, entry.z - entry.side * 9, map, 2)
	assert(free, entry.name .. " blocked by " .. tostring(obstacle))
	assert(math.abs(entry.x) < map.width / 2 - 3 and math.abs(entry.z) < map.depth / 2 - 3, entry.name)
	for _, goal in map.relays do
		assert((entry.x - goal.x) ^ 2 + (entry.z - goal.z) ^ 2 > (map.radius + 4) ^ 2, entry.name)
	end
	count[entry.side] += 1
end
assert(count[1] >= 6 and count[-1] >= 6, "side capacity")
local score = arrivals.score
assert(score(48, 0, 80, 80) > score(90, 0, 0, 80), "repeat")
assert(score(48, 0, 80, 80) > score(75, 0, 80, 0), "ping pong")
assert(score(48, 0, 0, 80) > score(90, 1, 80, 80), "prefer cover")
assert(score(48, 1, 0, 80) > score(20, 0, 80, 80), "avoid close threats")
print("12 entries, 9-stud exits, radius, side capacity and safety priorities passed")
