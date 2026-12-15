--!strict
-- Development feature gates. Every flag defaults to false and is enabled only
-- by tested server-side configuration in a later ticket; clients never decide
-- these values.

export type FeatureName =
	"CombatEnabled"
	| "MatchmakingEnabled"
	| "GridshiftEnabled"
	| "StoreEnabled"
	| "RankedEnabled"
	| "ExtractionEnabled"

export type FeatureFlags = {
	CombatEnabled: boolean,
	MatchmakingEnabled: boolean,
	GridshiftEnabled: boolean,
	StoreEnabled: boolean,
	RankedEnabled: boolean,
	ExtractionEnabled: boolean,
}

local NAMES: { FeatureName } = {
	"CombatEnabled",
	"MatchmakingEnabled",
	"GridshiftEnabled",
	"StoreEnabled",
	"RankedEnabled",
	"ExtractionEnabled",
}

local VALID: { [string]: boolean } = {}
for _, name in NAMES do
	VALID[name] = true
end

local FeatureFlags = {}

function FeatureFlags.Names(): { FeatureName }
	return table.clone(NAMES)
end

function FeatureFlags.IsFeatureName(name: string): boolean
	return VALID[name] == true
end

function FeatureFlags.new(overrides: { [string]: boolean }?): FeatureFlags
	local flags: FeatureFlags = {
		CombatEnabled = false,
		MatchmakingEnabled = false,
		GridshiftEnabled = false,
		StoreEnabled = false,
		RankedEnabled = false,
		ExtractionEnabled = false,
	}

	if overrides ~= nil then
		for name, value in overrides do
			if not VALID[name] then
				error(`Unknown feature flag: {name}`, 2)
			end
			if type(value) ~= "boolean" then
				error(`Feature flag {name} must be boolean`, 2)
			end
			(flags :: any)[name] = value
		end
	end

	return flags
end

function FeatureFlags.IsEnabled(flags: FeatureFlags, name: FeatureName): boolean
	local raw: { [string]: boolean } = flags :: any
	return raw[name] == true
end

function FeatureFlags.With(flags: FeatureFlags, name: FeatureName, enabled: boolean): FeatureFlags
	local copy = table.clone(flags)
	local raw: { [string]: boolean } = copy :: any
	raw[name] = enabled
	return copy
end

return FeatureFlags
