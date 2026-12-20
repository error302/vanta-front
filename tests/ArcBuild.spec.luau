local arc = require("../src/shared/ArcBuild")
for _, bad in { -1, 243, 0.5, 0 / 0, math.huge, "1", {}, true } do
	assert(not arc.valid(bad), "invalid code accepted")
end
assert(not arc.valid(nil), "nil accepted")
for code = 0, 242 do
	assert(arc.valid(code), "valid code rejected")
	local s = arc.stats(code)
	assert(s.interval > 0.8 and s.interval < 1.3 and s.spread > 0.7 and s.bloom > 0.7, "handling out of bounds")
	assert(s.meters[2] + s.meters[3] + s.meters[4] == 185, "unbalanced rating")
	for slot = 1, 5 do
		for choice = 0, 2 do
			local nextCode = arc.swap(code, slot, choice)
			assert(arc.valid(nextCode) and arc.choice(nextCode, slot) == choice, "wrong attachment")
			assert(arc.swap(nextCode, slot, arc.choice(code, slot)) == code, "other slot modified")
		end
	end
end
local stock = arc.stats(0)
assert(stock.interval == 1 and stock.spread == 1 and stock.bloom == 1, "stock tuning changed")
print("243 ARC builds, 3645 swaps, invalid codes and stock verified")
