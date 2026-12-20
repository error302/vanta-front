--!strict
-- DEV_ONLY free session sidegrades. Five ternary digits, one choice per socket.
local Arc = {}
Arc.nodes = { "OPTIC", "BARREL", "MUZZLE", "UNDERBARREL", "MAGAZINE" }
Arc.names = { "PRISM", "VECTOR", "ECLIPSE", "DRIFT", "FLUX" }
-- Abstract rating changes: cadence, first-shot precision, burst stability.
local shifts = { { -2, 4, -2 }, { 3, -4, 1 }, { -2, -2, 4 }, { 1, 3, -4 }, { 4, -1, -3 } }
function Arc.valid(code: unknown): boolean
	return type(code) == "number" and code >= 0 and code < 243 and code % 1 == 0
end
function Arc.choice(code: number, slot: number): number
	return math.floor(code / 3 ^ (slot - 1)) % 3
end
function Arc.swap(code: number, slot: number, choice: number): number
	return code + (choice - Arc.choice(code, slot)) * 3 ^ (slot - 1)
end
local cache = {}
function Arc.stats(code: number)
	if cache[code] then
		return cache[code]
	end
	local rate, accuracy, control = 0, 0, 0
	for i, shift in shifts do
		local choice = Arc.choice(code, i)
		local sign = if choice == 2 then -1 else choice
		rate += sign * shift[1]
		accuracy += sign * shift[2]
		control += sign * shift[3]
	end
	cache[code] = {
		meters = { 20, 60 + rate, 65 + accuracy, 60 + control, 65 },
		interval = 60 / (60 + rate),
		spread = 1 - accuracy / 65,
		bloom = 1 - control / 60,
	}
	return cache[code]
end
return Arc
