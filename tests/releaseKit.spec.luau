-- Run the real server modules with Studio off and a deterministic world.
-- Only Roblox services, physics contacts and the remote boundary are simulated.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local kit = require("../src/shared/FieldKit")
local catalog = require("../src/shared/TrialArsenal")
local feel = require("../src/shared/WeaponFeel")
local V = rb.Vector3
local t, phase, pvp = 100, "Active", true
local players, sessions, parent, effects, effectObjects = {}, {}, {}, {}, {}
local tick, contact
local function instance(class)
	local node = { attrs = {}, ClassName = class }
	function node:IsA(name)
		return self.ClassName == name
	end
	function node:SetAttribute(k, v)
		self.attrs[k] = v
	end
	function node:GetAttribute(k)
		return self.attrs[k]
	end
	function node:GetChildren()
		return {}
	end
	function node:FindFirstChildOfClass(k)
		return self[k]
	end
	function node:FindFirstChild(k)
		return self[k]
	end
	function node:Destroy()
		self.Parent = nil
	end
	return node
end
local world = instance("Workspace")
world:SetAttribute("VFStandardKitOnly", true)
function world:GetServerTimeNow()
	return t
end
function world:Raycast()
	return contact
end
function world:GetPartBoundsInRadius()
	return { contact.Instance, contact.Instance }
end
local store = instance("ReplicatedStorage")
store.shared = {
	FieldKit = kit,
	TrialArsenal = catalog,
	WeaponFeel = feel,
	UtilityCatalog = require("../src/shared/UtilityCatalog"),
}
local game = {
	PlaceId = 85291622942077,
	GameId = 10787650062,
	ReplicatedStorage = store,
	RunService = {
		IsStudio = function()
			return false
		end,
		Heartbeat = {
			Connect = function(_, fn)
				tick = fn
				return {
					Disconnect = function()
						tick = nil
					end,
				}
			end,
		},
	},
	Players = {
		GetPlayers = function()
			return players
		end,
		GetPlayerFromCharacter = function(_, c)
			for _, p in players do
				if p.Character == c then
					return p
				end
			end
			return nil
		end,
	},
	Debris = {
		AddItem = function(_, item, seconds)
			effects[item.Name] = seconds
			effectObjects[item.Name] = item
		end,
	},
	TweenService = {
		Create = function()
			return { Play = function() end }
		end,
	},
}
function game:GetService(service)
	return assert(self[service], service)
end
local timers = {}
local clock = {
	delay = function(seconds, fn)
		table.insert(timers, { at = t + seconds, fn = fn })
	end,
}
local function advance(seconds)
	local stop = t + seconds
	while #timers > 0 do
		table.sort(timers, function(x, y)
			return x.at > y.at
		end)
		if timers[#timers].at > stop then
			break
		end
		local item = table.remove(timers)
		t = item.at
		item.fn()
	end
	t = stop
end
local function loadServer(name)
	local src = fs.readFile("src/server/" .. name .. ".luau")
	local fn = luau.load(
		"return function(game, require, script, workspace, Vector3, Instance, Enum, Color3, RaycastParams, TweenInfo, task)\n"
			.. src
			.. "\nend"
	)()
	parent[name] = fn(
		game,
		function(m)
			return assert(m)
		end,
		{ Parent = parent },
		world,
		V,
		{ new = instance },
		rb.Enum,
		rb.Color3,
		{ new = instance },
		{ new = instance },
		clock
	)
	return parent[name]
end
local inv = loadServer("TrialInventory")
loadServer("FieldImpact")
store.shared.RewardSelection = require("../src/shared/RewardSelection")
local gear = loadServer("FieldEquipment")
local damage = loadServer("DuelDamage")
assert(not catalog.available(true, game.PlaceId, game.GameId, true))
assert(catalog.available(true, game.PlaceId, game.GameId, false))
assert(gear.enabled and inv.enabled and catalog.available(false, game.PlaceId, game.GameId))
assert(not catalog.available(false, game.PlaceId, game.GameId, true))
assert(not kit.available(false, 0, 0) and not kit.available(false, game.PlaceId, 99))
assert(not kit.available(false, 1, game.GameId) and kit.available(true, game.PlaceId, game.GameId))
local function spawn(p, team)
	local c, h, head = instance("Model"), instance("Humanoid"), instance("BasePart")
	h.Parent, h.Health, h.MaxHealth, head.Parent = c, 100, 100, c
	function h:TakeDamage(amount)
		self.Health = math.max(0, self.Health - amount)
	end
	head.Position, head.CFrame = V.zero, rb.CFrame.new()
	head.CanQuery = true
	function head:IsDescendantOf(node)
		return self.Parent == node
	end
	c.Head, h.RootPart, p.Character = head, head, c
	p:SetAttribute("VFDeployReady", "DeadHarbor")
	p:SetAttribute("VFTeam", team)
	p:SetAttribute("VFTrialPrimary", "sr_01")
	p:SetAttribute("VFSide", "side_02")
	p:SetAttribute("VFMelee", "Baton")
	p:SetAttribute("VFStartSlot", "Melee")
	local s = { body = h, inHarbor = true, round = 5, state = { dodgeEnd = 0 }, nextPulse = 0, shieldUntil = 0 }
	sessions[p] = s
	gear.spawn(c, h, p:GetAttribute("VFUtility"), p:GetAttribute("VFRewardSlots"))
	h:SetAttribute("VFFrag", 1)
	h:SetAttribute("VFSmoke", 1)
	inv.spawn(p, s)
	return s
end
local a, b, enemy = instance("Player"), instance("Player"), instance("Player")
players = { a, b, enemy }
local s, ally, victim = spawn(a, "Vanta"), spawn(b, "Vanta"), spawn(enemy, "Lumen")
local h, c = s.body, a.Character
local eliminations = 0
local match = {
	CanDamage = function(u, v)
		return u.attrs.VFTeam ~= v.attrs.VFTeam
	end,
	Round = function()
		return 5
	end,
	State = function()
		return { Phase = phase }
	end,
	IsPvP = function()
		return pvp
	end,
	Elimination = function()
		eliminations += 1
	end,
}
assert(s.slots.Gun == "ar_01" and s.slots.Secondary == "side_01" and s.slots.Melee == "Knife")
assert(h.attrs.VFWeapon == "ar_01" and s.ammo == 24 and h.attrs.VFCapacity == 24)
s.ammo = 9
inv.cycle(s, 1)
assert(h.attrs.VFWeapon == "side_01" and not h.attrs.VFStowed and s.ammo == 12)
inv.cycle(s, 1.02)
assert(s.slot == "Secondary")
s.ammo = 2
inv.refill(s, false)
assert(s.ammo == 12)
inv.cycle(s, 2)
assert(h.attrs.VFWeapon == "Knife" and h.attrs.VFStowed and s.refill == 0)
contact = { Instance = victim.body.RootPart, Position = V.zero, Normal = V.yAxis, Distance = 1 }
local function use(id, look)
	s.nextPulse = 0
	gear.use(a, s, id, look or c.Head.CFrame.LookVector, function()
		return sessions[a] == s
	end, function(ray, amount, melee)
		damage(game.Players, match, sessions, a, ray.Instance, t, amount, melee)
	end, function(part)
		return part == contact.Instance
	end)
end
use("Strike")
assert(victim.body.Health == 0 and eliminations == 1 and kit.points(c) == 100)
inv.cycle(s, 3)
assert(s.ammo == 9 and s.slot == "Gun" and not h.attrs.VFStowed)
victim.body.Health = 100
use("Strike")
assert(victim.body.Health == 100)
use("Frag", V.zero)
assert(not tick and h.attrs.VFFrag == 1)
use("Smoke")
tick(0.1)
assert(h.attrs.VFSmoke == 0 and effects.VF_Smoke == 7 and not tick)
use("Smoke")
assert(not tick)
use("Frag")
tick(0.1)
assert(h.attrs.VFFrag == 0 and victim.body.Health == 0 and eliminations == 2 and kit.points(c) == 200)
assert(effects.VF_Burst == 2.4, "replicated cosmetic marker remains available after the short fallback glow")
local marker = effectObjects.VF_Burst
assert(
	marker.attrs.VFImpactAt == t and marker.Parent == world and marker.CanQuery == false and marker.CanCollide == false,
	"the accepted burst creates a timestamped inert presentation marker"
)
local function streak(i)
	gear.streak(a, s, sessions, match, i)
end
streak(1)
assert(not h.attrs.VFTier1)
c:SetAttribute("VFPracticeDowns", 3)
phase = "Results"
streak(1)
phase = "Active"
a:SetAttribute("VFOut", true)
streak(1)
a:SetAttribute("VFOut", false)
streak("1")
pvp = false
streak(1)
assert(not h.attrs.VFTier1)
store:SetAttribute("RelayIndex", 1)
streak(1)
pvp = true
assert(h.attrs.VFTier1 == 109 and ally.body.attrs.VFSweep == 109 and not victim.body.attrs.VFSweep)
c:SetAttribute("VFPracticeDowns", 5)
c:SetAttribute("VFRelayCaptures", 1)
streak(2)
assert(not h.attrs.VFTier2 and kit.points(c) == 550)
t = 101
inv.cycle(s, 4)
inv.cycle(s, 5)
streak(2)
assert(h.attrs.VFDrone == 115 and h.attrs.VFSmoke == 1 and h.attrs.VFFrag == 1)
assert(s.ammo == 0 and s.refill == 0 and ally.body.attrs.VFDrone == 115)
inv.cycle(s, 6)
assert(s.ammo == 24)
victim.body.Health = 100
t = 117
streak(1)
streak(2)
assert(h.attrs.VFUsed == 2 and kit.state(550, 1, h.attrs.VFTier1, t) == "USED")
c:SetAttribute("VFPracticeDowns", 8)
streak(3)
assert(kit.points(c) == 850 and c.attrs.VFShield == 125 and b.Character.attrs.VFShield == 125)
assert(not enemy.Character.attrs.VFShield and h.attrs.VFUsed == 3)
use("Frag")
local fresh = spawn(a, "Vanta")
tick(0.1)
assert(victim.body.Health == 100 and not tick)
assert(fresh.body.attrs.VFFrag == 1 and kit.points(a.Character) == 0 and not fresh.body.attrs.VFTier1)
-- The utility choice is snapshotted from the server at spawn. Full-health
-- and rejected requests do not consume a charge, and repair never targets others.
a:SetAttribute("VFUtility", "RepairPatch")
local repair = spawn(a, "Vanta")
assert(repair.body.attrs.VFUtility == "RepairPatch" and repair.body.attrs.VFSmoke == 1)
local function useRepair(valid)
	repair.nextPulse = 0
	gear.use(a, repair, "Smoke", a.Character.Head.CFrame.LookVector, function()
		return valid
	end, function()
		error("repair must not affect a target")
	end, function()
		return false
	end)
end
useRepair(true)
assert(repair.body.attrs.VFSmoke == 1 and repair.body.Health == 100 and not tick)
repair.body.Health = 50
useRepair(false)
assert(repair.body.attrs.VFSmoke == 1 and repair.body.Health == 50)
useRepair(true)
assert(repair.body.attrs.VFSmoke == 0 and repair.body.Health == 80 and not tick)
useRepair(true)
assert(repair.body.Health == 80, "spent utility cannot restore twice")
local freshRepair = spawn(a, "Vanta")
assert(freshRepair.body.attrs.VFUtility == "RepairPatch" and freshRepair.body.attrs.VFSmoke == 1)
a:SetAttribute("VFUtility", "Smoke")
-- Test real inventory in the canonical session with owner kit selection enabled.
world:SetAttribute("VFStandardKitOnly", false)
inv = loadServer("TrialInventory")
local unselected = spawn(a, "Vanta")
a:SetAttribute("VFTrialPrimary", nil)
a:SetAttribute("VFSide", nil)
a:SetAttribute("VFMelee", nil)
a:SetAttribute("VFStartSlot", nil)
inv.spawn(a, unselected)
assert(unselected.body.attrs.VFWeapon == "ar_01" and unselected.body.attrs.VFCapacity == 24)
assert(unselected.body.attrs.VFReserve == nil, "factory behavior without an accepted kit")
local chosen = spawn(a, "Vanta")
a:SetAttribute("VFStartSlot", "Gun")
inv.spawn(a, chosen)
assert(chosen.slots.Gun == "sr_01" and chosen.body.attrs.VFWeapon == "sr_01")
assert(chosen.body.attrs.VFCapacity == catalog.get("sr_01").capacity)
inv.cycle(chosen, 200)
assert(chosen.body.attrs.VFWeapon == "side_02")
inv.cycle(chosen, 201)
assert(chosen.body.attrs.VFWeapon == "Baton")
inv.spawn(a, chosen)
assert(chosen.body.attrs.VFWeapon == "sr_01", "respawn must restore chosen primary")
-- Swapping activation slots never changes cost, effect, bonus or time.
local swapped = "shield_relay,signal_sweep,relay_drone"
for _, mode in require("../src/shared/GameModeConfig").Order do
	t += 30
	match.State = function()
		return { Phase = "Active", mode = { id = mode } }
	end
	a:SetAttribute("VFRewardSlots", swapped)
	s = spawn(a, "Vanta")
	c, h = a.Character, s.body
	a:SetAttribute("VFRewardSlots", nil)
	assert(h.attrs.VFRewardSlots == swapped and not h.attrs.VFTier1, "fixed spawn order")
	c:SetAttribute("VFPracticeDowns", 3)
	streak(1)
	streak(3)
	assert(not h.attrs.VFTier1 and not h.attrs.VFTier3, "price gate")
	streak(2)
	assert(h.attrs.VFTier2 == t + 9 and h.attrs.VFSweep == t + 9, "signal timer")
	t += 1
	c:SetAttribute("VFPracticeDowns", 6)
	streak(3)
	assert(h.attrs.VFTier3 == t + 14 and h.attrs.VFDrone == t + 14, "drone bonus")
	t += 1
	c:SetAttribute("VFPracticeDowns", 9)
	streak(1)
	assert(h.attrs.VFTier1 == t + 8 and c.attrs.VFShield == t + 8, "shield duration")
	t += 20
	streak(1)
	streak(2)
	streak(3)
	assert(h.attrs.VFUsed == 3, "one token per life")
	local reset = spawn(a, "Vanta")
	assert(
		reset.body.attrs.VFRewardSlots == "signal_sweep,relay_drone,shield_relay" and kit.points(a.Character) == 0,
		"reset slots"
	)
end
-- Exercise the exact production dispatch through the same three numeric bindings.
local rewards = store.shared.RewardSelection
local guard = instance("Model")
local guardHealth = 100
parent.HarborOpponents = {
	Contacts = function(visit)
		if guardHealth > 0 then
			visit(guard, victim.body.RootPart.Position)
		end
	end,
	Pulse = function(model, amount)
		assert(model == guard, "solo guard selected")
		guardHealth = math.max(0, guardHealth - amount)
	end,
}
store.shared.FieldKit =
	luau.load("return function(workspace)\n" .. fs.readFile("src/shared/FieldKit.luau") .. "\nend")()(world)
loadServer("StreakEffects")
local range = { [4] = 46, [7] = 36, [8] = 32, [9] = 27, [13] = 42, [17] = 24, [19] = 54 }
local function prepare(i)
	t += 30
	contact = nil
	guardHealth = 100
	guard.attrs = {}
	local ids = rewards.Move(nil, i, 1)
	a:SetAttribute("VFRewardSlots", table.concat(ids, ","))
	s = spawn(a, "Vanta")
	c, h = a.Character, s.body
	ally = spawn(b, "Vanta")
	victim = spawn(enemy, "Lumen")
	victim.body.RootPart.Position = V.new(0, 0, -(range[i] or 12))
	b:SetAttribute("VFStartSlot", "Gun")
	inv.spawn(b, ally)
	ally.body.Health = 50
	ally.ammo = 0
	h.Health = 70
	c:SetAttribute("VFTagPoints", rewards.cost[i] - 1)
	streak(1)
	assert(not h.attrs.VFTier1, "below price")
	c:SetAttribute("VFTagPoints", rewards.cost[i])
end
store:SetAttribute("RelayIndex", 1)
for _, duel in { true, false } do
	pvp = duel
	for i, id in rewards.Order do
		prepare(i)
		if i == 18 then
			enemy.Character:SetAttribute("VFShield", t + 10)
			victim.body.attrs.VFSweep = t + 10
		end
		streak(1)
		assert(h.attrs.VFTier1 == t + rewards.duration[i] + (if i == 2 then 2 else 0), id)
		if i == 1 then
			assert(ally.body.attrs.VFSweep > t, "squad sweep")
		elseif i == 2 then
			assert(ally.ammo > 0 and ally.body.attrs.VFDrone > t, "relay resupply")
		elseif i == 3 then
			assert(b.Character.attrs.VFShield > t, "shield active")
		elseif i == 6 or i == 18 then
			assert(
				(if duel then victim.body else guard).attrs.VFBlackout > t and not h.attrs.VFBlackout,
				"rival disruption"
			)
			if duel and i == 18 then
				assert(not enemy.Character.attrs.VFShield and not victim.body.attrs.VFSweep, "dispel shields and scans")
			end
		elseif i == 15 then
			assert(ally.body.attrs.VFTrueSight > t, "squad true sight")
		elseif i == 16 then
			assert(ally.body.Health == 62 and b.Character.attrs.VFShield > t, "healing and shielding")
		elseif i == 20 then
			assert(ally.body.Health == 62 and ally.ammo > 0, "station repair and supply")
		elseif i == 14 then
			assert(h.attrs.VFCloak > t, "cloak active")
		elseif i == 12 then
			assert(h.attrs.VFSweep > t, "wisp scanning")
		end
		advance(20)
		if i >= 4 and i ~= 6 and i ~= 15 and i ~= 16 and i ~= 18 then
			assert((if duel then victim.body.Health else guardHealth) < 100, id .. " missing impact")
		end
		assert(
			ally.body.Health >= 50 and h.Health >= 70 and kit.points(c) == rewards.cost[i],
			id .. " friendly or chain"
		)
		streak(1)
		assert(h.attrs.VFUsed == 1 and #timers == 0, id .. " token or timer leak")
	end
end
pvp = true
for _, reason in { "protected", "paused", "cover", "round", "respawn", "out", "forcefield", "death", "phase" } do
	prepare(5)
	streak(1)
	if reason == "protected" then
		victim.shieldUntil = math.huge
	elseif reason == "paused" then
		s.paused = true
	elseif reason == "cover" then
		contact = { Instance = ally.body.RootPart }
	elseif reason == "round" then
		s.round += 1
	elseif reason == "out" then
		enemy.attrs.VFOut = true
	elseif reason == "forcefield" then
		enemy.Character.ForceField = true
	elseif reason == "death" then
		h.Health = 0
	elseif reason == "phase" then
		match.State = function()
			return { Phase = "Results" }
		end
	else
		spawn(a, "Vanta")
	end
	advance(4)
	enemy.attrs.VFOut = nil
	assert(victim.body.Health == 100, reason)
end
print(
	"22 production dispatches in each of PvP and solo, effect outcomes, one-use, no chain and 9 cancellation/protection checks passed"
)
game.GameId = 1
assert(not loadServer("TrialInventory").enabled and not loadServer("FieldEquipment").enabled)
print(
	"Release kit (non-Studio simulation): standard slots, melee, both items, health, squad, three rewards, respawn and restrictions passed"
)
