--!strict
local catalog = require(game.ReplicatedStorage.shared.TrialArsenal)
local inventory = {}
local isStudio = game:GetService("RunService"):IsStudio()
local sessionKit = catalog.available(
	isStudio, game.PlaceId, game.GameId, workspace:GetAttribute("VFStandardKitOnly") == true
)
local field = require(game.ReplicatedStorage.shared.FieldKit)
local feel = require(game.ReplicatedStorage.shared.WeaponFeel)
inventory.enabled = field.available(game:GetService("RunService"):IsStudio(), game.PlaceId, game.GameId)

-- Preserve the live ARC magazine and automatic reserves. Sidearms and melee
-- have their own capacities. A zero-capacity slot never starts an auto reload.
local function capacity(s: any, id: string): number
	return if not s.customKit and id == "ar_01" then feel.Capacity else catalog.get(id).capacity
end

local function restock(s: any)
	for _, id in s.slots do
		local count = capacity(s, id)
		s.stock[id] = { count, count * 4 }
	end
end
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
	h:SetAttribute("VFReserve", if s.customKit then s.reserve else nil)
	h:SetAttribute("VFCapacity", capacity(s, id))
end
function inventory.spawn(p: Player, s: any)
	-- Players who never requested a session kit retain the existing live factory
	-- magazine and automatic reserve. An acknowledged lobby choice opts in.
	s.customKit = sessionKit and (isStudio or catalog.valid(p:GetAttribute("VFTrialPrimary")))
	local selection = catalog.spawn(
		s.customKit,
		p:GetAttribute("VFTrialPrimary"),
		p:GetAttribute("VFSide"),
		p:GetAttribute("VFMelee"),
		p:GetAttribute("VFStartSlot")
	)
	s.slots = {
		Gun = selection.primary,
		Secondary = selection.secondary,
		Melee = selection.melee,
		Fists = "Fists",
	}
	s.stock = {}
	restock(s)
	equip(s, selection.start)
end
function inventory.cycle(s: any, now: number, slot: string?)
	-- Re-selecting an equipped weapon must not cancel a reload or consume a switch.
	if not inventory.enabled or (slot and (slot == s.slot or not s.slots[slot])) then
		return
	end
	if now < (s.switchAt or 0) or now < s.state.dodgeEnd then
		return
	end
	s.switchAt = now + 0.16
	s.stock[s.slots[s.slot]] = { s.ammo, s.reserve }
	local nextSlot = if s.slot == "Gun" then "Secondary" elseif s.slot == "Secondary" then "Melee" else "Gun"
	local aiming = s.state.aim
	equip(s, slot or nextSlot)
	s.state.aim = aiming and s.weapon.kind ~= "MELEE"
	if s.ammo == 0 and s.reserve > 0 then
		s.refill = now + s.weapon.reload
		s.body:SetAttribute("VFRefill", workspace:GetServerTimeNow())
	end
end
function inventory.refill(s: any, resupply: boolean)
	if resupply then
		restock(s)
		local stock = s.stock[s.slots[s.slot]]
		s.ammo, s.reserve = stock[1], stock[2]
	else
		if s.customKit then
			s.ammo, s.reserve = catalog.refill(s.weapon, s.ammo, s.reserve)
		else
			s.ammo = capacity(s, s.slots[s.slot])
		end
	end
	s.refill = 0
	s.body:SetAttribute("VFCharge", s.ammo)
	s.body:SetAttribute("VFReserve", if s.customKit then s.reserve else nil)
	s.body:SetAttribute("VFRefill", nil)
end
return inventory
