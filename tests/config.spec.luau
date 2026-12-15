--!strict
-- Lune-runnable tests for shared config / feature flags / remote registry.
-- Run: lune run tests/config.spec.luau

local FeatureFlags = require("../src/shared/Config/FeatureFlags")
local Ids = require("../src/shared/Config/Ids")
local RemoteRegistry = require("../src/shared/Net/RemoteRegistry")

local passed = 0

local function check(condition: boolean, message: string)
	if not condition then
		error(`FAIL: {message}`, 2)
	end
	passed += 1
end

local function checkEqual<T>(actual: T, expected: T, message: string)
	check(actual == expected, `{message} (expected {tostring(expected)}, got {tostring(actual)})`)
end

local function checkErrors(fn: () -> (), message: string)
	local ok = pcall(fn)
	check(not ok, message)
end

-- Feature flags default off and cannot be enabled by typo.
do
	local flags = FeatureFlags.new()
	for _, name in FeatureFlags.Names() do
		check(not FeatureFlags.IsEnabled(flags, name), `{name} defaults to false`)
	end
	checkEqual(#FeatureFlags.Names(), 6, "six launch feature flags")

	local overridden = FeatureFlags.With(flags, "CombatEnabled", true)
	check(FeatureFlags.IsEnabled(overridden, "CombatEnabled"), "With enables CombatEnabled")
	check(not FeatureFlags.IsEnabled(flags, "CombatEnabled"), "With does not mutate the original flags")
	check(FeatureFlags.IsFeatureName("GridshiftEnabled"), "IsFeatureName accepts a real flag")
	check(not FeatureFlags.IsFeatureName("NopeEnabled"), "IsFeatureName rejects an unknown flag")

	local fromOverrides = FeatureFlags.new({ StoreEnabled = true })
	check(FeatureFlags.IsEnabled(fromOverrides, "StoreEnabled"), "new() applies boolean overrides")
	checkErrors(function()
		FeatureFlags.new({ NopeEnabled = true })
	end, "new() rejects unknown override keys")
end

-- Stable IDs.
do
	checkEqual(Ids.ProjectKey, "vf", "project key stays vf")
	checkEqual(Ids.ConfigVersion, 1, "config version")
	checkEqual(Ids.RemoteRegistryVersion, 1, "remote registry version constant")
end

-- Remote registry: empty by default (no remotes are created in M0-04).
do
	local registry = RemoteRegistry.new()
	checkEqual(registry:Count(), 0, "default registry is empty")
	checkEqual(registry:Version(), Ids.RemoteRegistryVersion, "registry version matches Ids")
	checkEqual(registry:GetById("missing"), nil, "GetById misses cleanly")

	registry:Register({
		Id = "combat_fire",
		Name = "CombatFire",
		Direction = "ClientToServer",
		ClassName = "RemoteEvent",
		SchemaVersion = 1,
		Feature = "CombatEnabled",
	})
	registry:Register({
		Id = "announce_match_phase",
		Name = "AnnounceMatchPhase",
		Direction = "ServerToClient",
		ClassName = "RemoteEvent",
		SchemaVersion = 1,
	})

	checkEqual(registry:Count(), 2, "registry counts definitions")
	local byId = registry:GetById("combat_fire")
	check(byId ~= nil and byId.Name == "CombatFire", "GetById finds a definition")

	-- Returned definitions are clones; mutating one must not corrupt the registry.
	if byId ~= nil then
		byId.Name = "Mutated"
	end
	local byName = registry:GetByName("CombatFire")
	check(byName ~= nil and byName.Id == "combat_fire", "GetByName finds a definition")
	checkEqual(registry:GetByName("Mutated"), nil, "returned-definition mutation does not leak")

	local list = registry:List()
	checkEqual(#list, 2, "List length")
	checkEqual(list[1].Id, "announce_match_phase", "List is sorted by Id (first)")
	checkEqual(list[2].Id, "combat_fire", "List is sorted by Id (second)")

	checkErrors(function()
		registry:Register({
			Id = "combat_fire",
			Name = "CombatFireAgain",
			Direction = "ClientToServer",
			ClassName = "RemoteEvent",
			SchemaVersion = 1,
		})
	end, "duplicate Id is rejected")

	checkErrors(function()
		registry:Register({
			Id = "combat_other",
			Name = "CombatFire",
			Direction = "ClientToServer",
			ClassName = "RemoteEvent",
			SchemaVersion = 1,
		})
	end, "duplicate Name is rejected")

	checkErrors(function()
		registry:Register({
			Id = "Bad Id!",
			Name = "BadId",
			Direction = "ClientToServer",
			ClassName = "RemoteEvent",
			SchemaVersion = 1,
		} :: any)
	end, "invalid Id characters are rejected")

	checkErrors(function()
		registry:Register({
			Id = "bad_direction",
			Name = "BadDirection",
			Direction = "Sideways",
			ClassName = "RemoteEvent",
			SchemaVersion = 1,
		} :: any)
	end, "invalid Direction is rejected")

	checkErrors(function()
		registry:Register({
			Id = "bad_schema",
			Name = "BadSchema",
			Direction = "ClientToServer",
			ClassName = "RemoteEvent",
			SchemaVersion = 0,
		})
	end, "non-positive SchemaVersion is rejected")

	checkErrors(function()
		registry:Register({
			Id = "bad_feature",
			Name = "BadFeature",
			Direction = "ClientToServer",
			ClassName = "RemoteEvent",
			SchemaVersion = 1,
			Feature = "NopeEnabled",
		})
	end, "unknown Feature is rejected")
end

print(`config.spec.luau: {passed} checks passed`)
