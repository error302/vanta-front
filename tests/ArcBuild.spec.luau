local arc = require("../src/shared/ArcBuild")
local slots = arc.slots
assert(slots == 6, "expected six attachment sockets")
assert(arc.maxCode == 3 ^ slots, "code space must cover every socket")
for _, bad in { -1, arc.maxCode, 0.5, 0 / 0, math.huge, "1", {}, true } do
	assert(not arc.valid(bad), "invalid code accepted")
end
assert(not arc.valid(nil), "nil accepted")
for slot = 1, slots do
	assert(#arc.options[slot] == 3, "every socket needs three choices")
	for choice = 0, 2 do
		local option = arc.option(slot, choice)
		assert(option and option.name ~= "" and option.detail ~= "", "missing option text")
	end
end
assert(arc.option(slots + 1, 0) == nil, "unknown socket has no options")
for code = 0, arc.maxCode - 1 do
	assert(arc.valid(code), "valid code rejected")
	local s = arc.stats(code)
	assert(s.interval > 0.8 and s.interval < 1.3 and s.spread > 0.7 and s.bloom > 0.7, "handling out of bounds")
	assert(s.meters[2] + s.meters[3] + s.meters[4] == 185, "unbalanced rating")
	for slot = 1, slots do
		for choice = 0, 2 do
			local nextCode = arc.swap(code, slot, choice)
			assert(arc.valid(nextCode) and arc.choice(nextCode, slot) == choice, "wrong attachment")
			assert(arc.swap(nextCode, slot, arc.choice(code, slot)) == code, "other slot modified")
		end
	end
end
local stock = arc.stats(0)
assert(stock.interval == 1 and stock.spread == 1 and stock.bloom == 1, "stock tuning changed")
assert(arc.summary(0) == "FACTORY BUILD", "stock build name changed")
local tuned = arc.swap(arc.swap(0, 1, 1), 3, 1)
assert(arc.summary(tuned):find("PRISM REFLEX", 1, true) ~= nil, "summary omits optic")
assert(arc.summary(tuned):find("COMPENSATOR", 1, true) ~= nil, "summary omits muzzle")
print(string.format("%d ARC builds, %d swaps, invalid codes and stock verified", arc.maxCode, arc.maxCode * slots * 3))
