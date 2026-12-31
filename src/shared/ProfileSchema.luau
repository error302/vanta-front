--!strict
-- M7-01 profile schema. Pure Luau: no Roblox APIs, so Lune can test every
-- migration and validation rule. The server DataStore adapter stores exactly
-- the sanitized table this module returns.
--
-- Truthful defaults: no invented level, credits or unlocks. Level is always
-- derived from XP by MenuData.Progress.
local Rewards = if script then require(script.Parent.RewardSelection) else require("./RewardSelection")
export type Profile = {
	version: number,
	xp: number,
	credits: number,
	matches: number,
	shots: number,
	hits: number,
	operator: string,
	primary: string,
	secondary: string,
	arcBuild: number,
	owned: { [string]: boolean },
	settings: { [string]: any },
	remaps: { [string]: string },
	equipped: { [string]: string },
	rewardSlots: { string },
	awarded: { [string]: boolean },
	matchAwards: { [string]: number },
}

local Schema: any = {}

-- FEEL-PASS-33: Reduce camera shake and Reduce flash levels. Kept literal
-- here for compatibility with saved profiles. effectLevels.spec checks
-- that they match src/shared/EffectLevels.luau.

Schema.Version = 2
-- DataStore name. Versioned so a future schema can migrate without mixing.
Schema.Key = "VF_Profiles_v2"

-- The eleven remappable actions from Inputs.defaults. Kept here so the server
-- can validate a remap table without loading any client module.
Schema.Actions = table.freeze({
	"Evade",
	"Prone",
	"Roll",
	"Reload",
	"Stow",
	"View",
	"Shoulder",
	"Sprint",
	"Crouch",
	"Aim",
	"Pulse",
})
local actionSet: { [string]: boolean } = {}
for _, action in Schema.Actions do
	actionSet[action] = true
end

-- Keys the movement system owns. Inputs.remap rejects them too.
Schema.ReservedKeys = table.freeze({ "W", "A", "S", "D" })

-- Session settings with their client defaults. MenuApp reads this table so the
-- client default and the saved default can never disagree.
Schema.DefaultSettings = table.freeze({
	VFQuickModes = 63,
	VFGraphicsPreset = "Medium",
	VFVolumeMaster = 100,
	VFVolumeWeapons = 100,
	VFVolumeFoley = 100,
	VFVolumeFootsteps = 100,
	VFVolumeMusic = 70,
	VFVolumeAmbience = 70,
	VFVolumeInterface = 80,
	VFReducedMotion = false,
	VFReducedFlash = false,
	VFReduceShake = "Low",
	VFReduceFlash = "Low",
	VFCameraMotion = 100,
	VFTextScale = 100,
	VFColorblind = false,
	VFFieldView = 80,
	VFMenuPerspective = "FPS",
	VFSensitivity = 100,
	VFAdsSensitivity = 100,
})

-- kind: "option" (values list), "toggle" (boolean) or "number" (min/max).
Schema.SettingRules = table.freeze({
	VFQuickModes = { kind = "number", min = 0, max = 63 },
	VFGraphicsPreset = { kind = "option", values = { "Low", "Medium", "High" } },
	VFMenuPerspective = { kind = "option", values = { "TPS", "FPS", "Fists" } },
	VFReducedMotion = { kind = "toggle" },
	VFReducedFlash = { kind = "toggle" },
	VFReduceShake = { kind = "option", values = { "Off", "Low", "Full" } },
	VFReduceFlash = { kind = "option", values = { "Off", "Low", "Full" } },
	VFColorblind = { kind = "toggle" },
	VFVolumeMaster = { kind = "number", min = 0, max = 100 },
	VFVolumeWeapons = { kind = "number", min = 0, max = 100 },
	VFVolumeFoley = { kind = "number", min = 0, max = 100 },
	VFVolumeFootsteps = { kind = "number", min = 0, max = 100 },
	VFVolumeMusic = { kind = "number", min = 0, max = 100 },
	VFVolumeAmbience = { kind = "number", min = 0, max = 100 },
	VFVolumeInterface = { kind = "number", min = 0, max = 100 },
	VFCameraMotion = { kind = "number", min = 0, max = 100 },
	VFTextScale = { kind = "number", min = 100, max = 130 },
	VFFieldView = { kind = "number", min = 65, max = 90 },
	VFSensitivity = { kind = "number", min = 25, max = 200 },
	VFAdsSensitivity = { kind = "number", min = 25, max = 200 },
})

local function finite(value: any): number?
	if type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
		return value
	end
	return nil
end

local function whole(value: any, fallback: number): number
	local number = finite(value)
	if number == nil then
		return fallback
	end
	return math.max(0, math.floor(number))
end

local function identifier(value: any, fallback: string): string
	if type(value) == "string" and #value > 0 and #value <= 48 and value:match("^[%w_%-]+$") then
		return value
	end
	return fallback
end

function Schema.New(): Profile
	local settings = table.clone(Schema.DefaultSettings)
	return {
		version = Schema.Version,
		xp = 0,
		credits = 0,
		matches = 0,
		shots = 0,
		hits = 0,
		operator = "op_zero",
		primary = "ar_01",
		secondary = "side_01",
		arcBuild = 0,
		owned = { op_zero = true, op_nova = true },
		settings = settings,
		remaps = {},
		equipped = {},
		rewardSlots = Rewards.Default(),
		awarded = {},
		matchAwards = {},
	}
end

-- One validated setting value. Unknown ids return nil so callers can ignore a
-- malformed patch instead of writing it.
function Schema.Setting(id: string, value: any): any?
	local rule = Schema.SettingRules[id]
	if not rule then
		return nil
	end
	if rule.kind == "option" then
		return if type(value) == "string" and table.find(rule.values, value) then value else nil
	elseif rule.kind == "toggle" then
		if type(value) == "boolean" then
			return value
		elseif value == 1 then
			return true
		elseif value == 0 then
			return false
		end
		return nil
	end
	local number = finite(value)
	if number == nil or (id == "VFQuickModes" and (number % 1 ~= 0 or number < 0 or number > 63)) then
		return nil
	end
	return math.clamp(math.floor(number + 0.5), rule.min, rule.max)
end

function Schema.Settings(raw: any): { [string]: any }
	local out = {}
	for id, default in Schema.DefaultSettings do
		local value = if type(raw) == "table" then raw[id] else nil
		local nextValue = Schema.Setting(id, value)
		-- Explicit nil check: a valid toggle can be false, which is not "unset".
		out[id] = if nextValue ~= nil then nextValue else default
	end
	return out
end

-- Applies one patch and returns whether anything was accepted. The profile is
-- mutated in place because MenuService owns the session copy.
function Schema.SetSetting(profile: Profile, id: string, value: any): boolean
	local nextValue = Schema.Setting(id, value)
	if nextValue == nil then
		return false
	end
	profile.settings[id] = nextValue
	return true
end

function Schema.Remaps(raw: any): { [string]: string }
	local out: { [string]: string } = {}
	if type(raw) ~= "table" then
		return out
	end
	local used: { [string]: boolean } = {}
	for action, key in raw do
		if type(action) ~= "string" or type(key) ~= "string" then
			continue
		end
		if not actionSet[action] or not key:match("^[%a][%w_]*$") then
			continue
		end
		if table.find(Schema.ReservedKeys, key) or used[key] then
			continue
		end
		out[action] = key
		used[key] = true
	end
	return out
end

function Schema.Owned(raw: any): { [string]: boolean }
	local out = { op_zero = true, op_nova = true }
	if type(raw) ~= "table" then
		return out
	end
	for id, value in raw do
		if type(id) == "string" and value == true and #id <= 48 then
			out[id] = true
		end
	end
	return out
end

-- Cosmetic slots are open-ended strings; the catalog validates them later.
function Schema.Equipped(raw: any): { [string]: string }
	local out: { [string]: string } = {}
	if type(raw) ~= "table" then
		return out
	end
	for slot, id in raw do
		if type(slot) == "string" and type(id) == "string" and #slot <= 32 and #id <= 48 then
			out[slot] = id
		end
	end
	return out
end

-- Match IDs are generated by the server, never provided via a remote.
local function validMatchKey(key: any): boolean
	return type(key) == "string" and #key <= 80 and key:match("^match_[%w%-]+$") ~= nil
end

local function matchAwardMap(raw: any): { [string]: number }
	local out: { [string]: number } = {}
	if type(raw) == "table" then
		for key, value in raw do
			local n = finite(value)
			if validMatchKey(key) and n and n >= 0 and n <= 325 and n == math.floor(n) then
				out[key] = n
			end
		end
	end
	return out
end

-- Fully validated copy. Never trusts saved data: a corrupt or old payload
-- degrades to the truthful defaults instead of crashing a join.
function Schema.Sanitize(raw: any): Profile
	local source = if type(raw) == "table" then raw else {}
	local awarded = {}
	if type(source.awarded) == "table" then
		for key, value in source.awarded do
			if type(key) == "string" and value == true and #key <= 80 then
				awarded[key] = true
			end
		end
	end
	local xp, matches = whole(source.xp, 0), whole(source.matches, 0)
	local receipts = matchAwardMap(source.matchAwards)
	local sum, count = 0, 0
	for _, value in receipts do
		sum += value
		count += 1
	end
	-- Corrupt receipt totals cannot create XP or matches from nothing.
	if sum > xp or count > matches then
		receipts = {}
	end
	return {
		version = Schema.Version,
		xp = xp,
		credits = whole(source.credits, 0),
		matches = matches,
		shots = whole(source.shots, 0),
		hits = math.min(whole(source.hits, 0), whole(source.shots, 0)),
		operator = identifier(source.operator, "op_zero"),
		primary = identifier(source.primary, "ar_01"),
		secondary = identifier(source.secondary, "side_01"),
		arcBuild = math.min(whole(source.arcBuild, 0), 1000000),
		owned = Schema.Owned(source.owned),
		settings = Schema.Settings(source.settings),
		remaps = Schema.Remaps(source.remaps),
		equipped = Schema.Equipped(source.equipped),
		rewardSlots = Rewards.MigrateStored(source.rewardSlots),
		awarded = awarded,
		matchAwards = receipts,
	}
end

-- v0 was the flat session shape (level, xp, credits, matches, shots, hits,
-- operator, primary, secondary, queue plus menu attributes). Level is derived,
-- queue is not profile data, and the settings attributes move under settings.
function Schema.Migrate(raw: any): Profile
	if type(raw) ~= "table" then
		return Schema.New()
	end
	local merged: any = table.clone(raw)
	local version = finite(raw.version) or 0
	if version < 1 then
		local settings = if type(raw.settings) == "table" then table.clone(raw.settings) else {}
		for id in Schema.DefaultSettings do
			if raw[id] ~= nil then
				settings[id] = raw[id]
			end
		end
		merged.settings = settings
		if raw.arcBuild == nil and raw.VFArcBuild ~= nil then
			merged.arcBuild = raw.VFArcBuild
		end
		-- FEEL-PASS-33: an old "Reduce flashes" toggle with no new level starts
		-- at Full, so the Reduce flash row shows the reduction the player had.
		if settings.VFReducedFlash == true and raw.VFReduceFlash == nil then
			settings.VFReduceFlash = "Full"
		end
	end
	return Schema.Sanitize(merged)
end

-- Idempotent match reward. The caller supplies a stable match key so a retry,
-- rematch or reconnect can never grant the same reward twice.
function Schema.Award(profile: Profile, key: string, xp: number, credits: number): boolean
	if type(key) ~= "string" or #key == 0 or #key > 80 or profile.awarded[key] or profile.matchAwards[key] ~= nil then
		return false
	end
	profile.awarded[key] = true
	profile.xp += math.max(0, math.floor(finite(xp) or 0))
	profile.credits += math.max(0, math.floor(finite(credits) or 0))
	profile.matches += 1
	return true
end

-- Original bounded account progression; distinct from in-match streak score.
-- A valid completion with no contribution still counts a match, but earns 0 XP.
local pvpModes = table.freeze({
	TDM = true,
	RELAY = true,
	DOMINATION = true,
	["KILL CONFIRMED"] = true,
	["SEARCH & DESTROY"] = true,
	["FREE FOR ALL"] = true,
})
function Schema.MatchBreakdown(
	mode: string,
	outcome: string,
	hits: number,
	eliminations: number,
	objectives: number
): any?
	local h, e, o = finite(hits), finite(eliminations), finite(objectives)
	if not h or not e or not o or h < 0 or e < 0 or o < 0 then
		return nil
	end
	h, e, o = math.floor(h), math.floor(e), math.floor(o)
	local completion, contribution, objective, bonus = 0, 0, 0, 0
	if mode == "SOLO RELAY" then
		if outcome ~= "Complete" and outcome ~= "Expired" then
			return nil
		end
		if o > 3 or (outcome == "Complete" and o ~= 3) or (outcome == "Expired" and o == 3) then
			return nil
		end
		if o > 0 then
			completion, objective = 35, o * 30
			bonus = if outcome == "Complete" then 35 else 0
		end
	elseif pvpModes[mode] and (outcome == "Win" or outcome == "Loss" or outcome == "Draw") then
		if h > 0 or e > 0 or o > 0 then
			completion = 60
			contribution = math.min(120, h * 3 + e * 12)
			objective = math.min(120, o * 10)
			bonus = if outcome == "Win" then 25 elseif outcome == "Draw" then 10 else 0
		end
	else
		return nil
	end
	return {
		completion = completion,
		participation = contribution,
		objective = objective,
		outcome = bonus,
		total = completion + contribution + objective + bonus,
	}
end

function Schema.ApplyMatchAward(profile: Profile, key: string, xp: number): boolean
	local n = finite(xp)
	if
		not validMatchKey(key)
		or not n
		or n < 0
		or n > 325
		or n ~= math.floor(n)
		or profile.matchAwards[key] ~= nil
		or profile.awarded[key]
	then
		return false
	end
	profile.matchAwards[key] = n
	profile.xp += n
	profile.matches += 1
	return true
end

-- Merge only monotonic account progression across two independently saved
-- sessions. The stored receipt wins if a duplicate disagrees. Legacy XP and
-- match totals (before receipts existed) are preserved, not re-awarded.
function Schema.MergeMatchProgress(target: Profile, old: any)
	local previous = Schema.Sanitize(old)
	local currentSum, currentCount, oldSum, oldCount = 0, 0, 0, 0
	for _, value in target.matchAwards do
		currentSum += value
		currentCount += 1
	end
	for _, value in previous.matchAwards do
		oldSum += value
		oldCount += 1
	end
	local baseXP = math.max(0, target.xp - currentSum, previous.xp - oldSum)
	local baseMatches = math.max(0, target.matches - currentCount, previous.matches - oldCount)
	for key, value in previous.matchAwards do
		target.matchAwards[key] = value
	end
	for key in previous.awarded do
		target.awarded[key] = true
	end
	for _, value in target.matchAwards do
		baseXP += value
		baseMatches += 1
	end
	target.xp, target.matches = baseXP, baseMatches
end

return table.freeze(Schema)
