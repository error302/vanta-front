--!strict
local catalog = require(game.ReplicatedStorage.shared.TrialArsenal)
local inventory = {}
local studio = catalog.available(game:GetService("RunService"):IsStudio(), game.PlaceId, game.GameId)
inventory.enabled = studio
local function equip(s: any, slot: string)
	local id = s.slots[slot]
	local w = catalog.get(id)
	s.slot = slot
	s.weapon = w
	s.ammo = s.stock[id][1]
	s.reserve = s.stock[id][2]
	s.refill = 0
	s.state.aim = false
	local h = s.body
	h:SetAttribute("VFWeapon", id)
	h:SetAttribute("VFSlot", if w.kind == "MELEE" then id else "Gun")
	h:SetAttribute("VFStowed", w.kind == "MELEE")
	h:SetAttribute("VFRefill", nil)
	h:SetAttribute("VFCharge", s.ammo)
	h:SetAttribute("VFReserve", if studio then s.reserve else nil)
	h:SetAttribute("VFCapacity", if studio then w.capacity else 24)
end
function inventory.spawn(p: Player, s: any)
	s.slots = {
		Gun = if studio then p:GetAttribute("VFTrialPrimary") or "ar_01" else "ar_01",
		Secondary = p:GetAttribute("VFSide") or "side_01",
		Melee = p:GetAttribute("VFMelee") or "Knife",
		Fists = "Fists",
	}
	s.stock = {}
	for _, id in s.slots do
		local w = catalog.get(id)
		s.stock[id] = if studio then { w.capacity, w.capacity * 4 } else { 24, 96 }
	end
	equip(s, if studio then p:GetAttribute("VFStartSlot") or "Gun" else "Gun")
end
function inventory.cycle(s: any, now: number, slot: string?)
	if not studio or now < (s.switchAt or 0) or now < s.state.dodgeEnd then
		return
	end
	s.switchAt = now + 0.16
	s.stock[s.slots[s.slot]] = { s.ammo, s.reserve }
	local nextSlot = if s.slot == "Gun" then "Secondary" elseif s.slot == "Secondary" then "Melee" else "Gun"
	equip(s, slot or nextSlot)
	if s.ammo == 0 and s.reserve > 0 then
		s.refill = now + s.weapon.reload
		s.body:SetAttribute("VFRefill", workspace:GetServerTimeNow())
	end
end
function inventory.refill(s: any, resupply: boolean)
	if resupply then
		for id in s.stock do
			local w = catalog.get(id)
			s.stock[id] = if studio then { w.capacity, w.capacity * 4 } else { 24, 96 }
		end
		s.ammo = if studio then s.weapon.capacity else 24
		s.reserve = s.ammo * 4
	else
		if studio then
			s.ammo, s.reserve = catalog.refill(s.weapon, s.ammo, s.reserve)
		else
			s.ammo = 24
		end
	end
	s.refill = 0
	s.body:SetAttribute("VFCharge", s.ammo)
	s.body:SetAttribute("VFReserve", if studio then s.reserve else nil)
	s.body:SetAttribute("VFRefill", nil)
end
return inventory
