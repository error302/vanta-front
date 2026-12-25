--!strict
-- DEV_ONLY free session sidegrades. One ternary digit per socket, so every
-- socket has three choices: the factory part and two sidegrades.
-- Codes are positional: adding a socket at the end keeps older codes valid.
local Arc = {}

Arc.nodes = { "OPTIC", "BARREL", "MUZZLE", "UNDERBARREL", "MAGAZINE", "STOCK" }
Arc.names = { "PRISM", "VECTOR", "ECLIPSE", "DRIFT", "FLUX", "ANCHOR" }
Arc.slots = #Arc.nodes
Arc.maxCode = 3 ^ Arc.slots

-- Abstract rating changes per socket: cadence, first-shot precision, burst
-- stability. Each triple sums to zero so no socket is strictly better.
local shifts = {
	{ -2, 4, -2 }, -- optic
	{ 3, -4, 1 }, -- barrel
	{ -2, -2, 4 }, -- muzzle
	{ 1, 3, -4 }, -- underbarrel
	{ 4, -1, -3 }, -- magazine
	{ 1, 0, -1 }, -- stock
}

-- Player-facing names and honest one-line effects. Index 1 is the factory
-- part; indexes 2 and 3 are the two sidegrades for that socket.
Arc.options = {
	{
		{ name = "FACTORY IRONS", detail = "No change. Open sight picture." },
		{ name = "PRISM REFLEX", detail = "Sharper first shot, slower follow-up." },
		{ name = "WIDE FRAME", detail = "Faster follow-up, wider group." },
	},
	{
		{ name = "FACTORY BARREL", detail = "No change. Balanced length." },
		{ name = "LIGHT BARREL", detail = "Faster cycling, less precise, steadier." },
		{ name = "HEAVY BARREL", detail = "Slower cycling, more precise, heavier." },
	},
	{
		{ name = "FACTORY MUZZLE", detail = "No change. Open muzzle." },
		{ name = "COMPENSATOR", detail = "Less climb, slower and less precise." },
		{ name = "BOOSTER", detail = "Faster and sharper, more climb." },
	},
	{
		{ name = "FACTORY GUARD", detail = "No change. Plain handguard." },
		{ name = "SPEED GRIP", detail = "Faster handling, tighter group, less stable." },
		{ name = "HEAVY GRIP", detail = "Slower handling, wider group, more stable." },
	},
	{
		{ name = "FACTORY MAG", detail = "No change. Standard capacity." },
		{ name = "QUICK MAG", detail = "Faster reload, less precise, less stable." },
		{ name = "EXTENDED MAG", detail = "Slower reload, more precise and stable." },
	},
	{
		{ name = "FACTORY STOCK", detail = "No change. Fixed stock." },
		{ name = "SKELETON STOCK", detail = "Faster handling, less stable." },
		{ name = "HEAVY STOCK", detail = "Slower handling, more stable." },
	},
}

function Arc.valid(code: unknown): boolean
	return type(code) == "number" and code >= 0 and code < Arc.maxCode and code % 1 == 0
end

function Arc.choice(code: number, slot: number): number
	return math.floor(code / 3 ^ (slot - 1)) % 3
end

function Arc.swap(code: number, slot: number, choice: number): number
	return code + (choice - Arc.choice(code, slot)) * 3 ^ (slot - 1)
end

-- The option table for one socket choice, or nil outside the range.
function Arc.option(slot: number, choice: number): { name: string, detail: string }?
	local slotOptions = Arc.options[slot]
	return if slotOptions then slotOptions[choice + 1] else nil
end

-- Short name of what is mounted in one socket.
function Arc.label(code: number, slot: number): string
	local option = Arc.option(slot, Arc.choice(code, slot))
	return if option then option.name else "UNKNOWN"
end

-- Full build name, e.g. "PRISM REFLEX / COMPENSATOR / QUICK MAG".
function Arc.summary(code: number): string
	local parts: { string } = {}
	for slot = 1, Arc.slots do
		local choice = Arc.choice(code, slot)
		if choice ~= 0 then
			table.insert(parts, Arc.label(code, slot))
		end
	end
	return if #parts > 0 then table.concat(parts, " / ") else "FACTORY BUILD"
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
