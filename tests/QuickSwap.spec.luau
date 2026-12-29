-- Exercise the production server inventory with a deterministic clock and body.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local catalog = require("../src/shared/TrialArsenal")
local shared = {
	TrialArsenal = catalog,
	FieldKit = require("../src/shared/FieldKit"),
	WeaponFeel = { Capacity = 30 },
}
local game = {
	ReplicatedStorage = { shared = shared },
	GameId = 10787650062,
	PlaceId = 85291622942077,
	GetService = function()
		return {
			IsStudio = function()
				return true
			end,
		}
	end,
}
local world = {
	GetAttribute = function()
		return false
	end,
	GetServerTimeNow = function()
		return 100
	end,
}
local factory =
	luau.load("return function(game,workspace,require)\n" .. fs.readFile("src/server/TrialInventory.luau") .. "\nend")()
local inventory = factory(game, world, function(m)
	return m
end)
local attributes = {}
local s = {
	state = { dodgeEnd = 0 },
	body = {
		SetAttribute = function(_, name, value)
			attributes[name] = value
		end,
	},
}
inventory.spawn({
	GetAttribute = function()
		return nil
	end,
}, s)
local primary = attributes.VFWeapon
assert(s.slot == "Gun")
s.ammo, s.reserve, s.refill, s.state.aim = 7, 52, 12, true
inventory.cycle(s, 10, "Gun")
inventory.cycle(s, 10, "invalid")
assert(s.refill == 12 and s.switchAt == nil and s.ammo == 7)
inventory.cycle(s, 10, "Secondary")
assert(s.slot == "Secondary" and s.state.aim and s.refill == 0 and attributes.VFWeapon ~= primary)
inventory.cycle(s, 10.1, "Gun")
assert(s.slot == "Secondary")
s.state.dodgeEnd = 11
inventory.cycle(s, 10.5, "Gun")
assert(s.slot == "Secondary")
inventory.cycle(s, 11.1, "Gun")
assert(s.ammo == 7 and s.reserve == 52 and attributes.VFWeapon == primary and s.state.aim)
inventory.cycle(s, 11.4, "Melee")
assert(not s.state.aim and attributes.VFStowed)
inventory.cycle(s, 11.8, nil)
assert(s.slot == "Gun" and not s.state.aim and s.ammo == 7)
s.ammo = 0
inventory.cycle(s, 12.1, "Secondary")
inventory.cycle(s, 12.4, "Gun")
assert(s.ammo == 0 and s.refill > 12.4 and attributes.VFRefill == 100)
print("QuickSwap: slots, ADS, cooldown, dodge, ammo and reload passed")
