local patrol = require("../src/shared/HarborPatrol")
local map = require("../src/shared/DeadHarbor")
local roster = require("../src/shared/MenuData")
local seen = {}
for i, lane in patrol.lanes do
	assert(not seen[lane.id] and roster.Operator(lane.id), "Lane id must be unique and in the roster")
	seen[lane.id] = true
	for frame = 0, 900 do
		local x, z = patrol.position(i, frame / 10)
		for _, box in map.cargo do
			assert(math.abs(x - box[1]) > box[3] / 2 + 1.1 or math.abs(z - box[2]) > box[4] / 2 + 1.1, lane.id)
		end
		for _, box in map.crates do
			assert(math.abs(x - box[1]) > 3.6 or math.abs(z - box[2]) > 3.35, lane.id)
		end
	end
end
assert(#patrol.lanes == 3, "Expected three patrol lanes")
print("Harbor roster and 3 x 901 patrol samples clear of cargo and crates")
