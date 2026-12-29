-- Exercise the actual adapter and schema with deterministic yields. No Roblox storage.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local source = require("@lune/process").args[1] or "src/server/ProfileStore.luau"
local schema = require("../src/shared/ProfileSchema")
local create = luau.load("return function(game, require, task, warn)\n" .. fs.readFile(source) .. "\nend")()
local player = { Name = "Test", UserId = 42 }
local checks = 0
local function check(value, message)
	assert(value, message)
	checks += 1
end
local function resume(thread, expected)
	local ok, status = coroutine.resume(thread)
	assert(ok, tostring(status))
	check(status == expected, "expected " .. tostring(expected) .. ", got " .. tostring(status))
end

local function fixture(initial, failRead)
	local state = { writes = {}, attempts = 0, failures = 0, pause = false, warnings = 0, jobs = {} }
	function state.step()
		for job in state.jobs do
			local ok, err = coroutine.resume(job)
			assert(ok, tostring(err))
			if coroutine.status(job) == "dead" then
				state.jobs[job] = nil
			end
		end
	end
	local service = {}
	function service:GetDataStore(key)
		assert(key == schema.Key, "store changed")
		return self
	end
	function service:GetAsync(key)
		assert(key == "u42" or key == "u43", "wrong read key")
		if failRead then
			error("read unavailable")
		end
		return initial
	end
	function service:UpdateAsync(key, update)
		assert(key == "u42" or key == "u43", "wrong write key")
		state.attempts += 1
		if state.pause then
			state.pause = false
			coroutine.yield("writing")
		end
		if state.failures > 0 then
			state.failures -= 1
			error("write unavailable")
		end
		table.insert(state.writes, update(initial))
	end
	local storage = { WaitForChild = function(self, name)
		return if name == "ProfileSchema" then schema else self
	end }
	local adapter = create({
		GetService = function(_, name)
			return if name == "DataStoreService" then service else storage
		end,
		BindToClose = function(_, onClose)
			state.close = onClose
		end,
	}, function(module)
		return module
	end, {
		spawn = function(fn)
			local job = coroutine.create(fn)
			local ok, err = coroutine.resume(job)
			assert(ok, tostring(err))
			if coroutine.status(job) ~= "dead" then
				state.jobs[job] = true
			end
		end,
		wait = function(delay)
			if not delay then
				coroutine.yield("waiting")
			end
		end,
	}, function()
		state.warnings += 1
	end)
	return adapter, adapter.Load(player), state
end

-- No default save for failed loads, and no unnecessary save for a clean new profile.
do
	local store, profile, s = fixture(nil, true)
	profile.shots = 9
	store.MarkDirty(player)
	check(not store.Save(player), "failed load must reject save")
	store.SaveAll()
	store.Release(player)
	check(s.attempts == 0 and s.warnings == 1, "failed read must never become a write")
end
do
	local store, _, s = fixture({ version = 0, xp = 7 })
	check(store.Save(player) and not store.Save(player), "migration is persisted once")
	check(s.writes[1].version == schema.Version and s.writes[1].xp == 7, "migration payload")
end

do
	local store, profile, s = fixture({ version = 1, xp = 154, equipped = { Utility = "RepairPatch" } })
	check(table.concat(profile.rewardSlots, ",") == "signal_sweep,relay_drone,shield_relay", "legacy defaults")
	check(store.Save(player) and s.writes[1].version == 2 and s.writes[1].xp == 154, "version one migration")
	profile.rewardSlots = { "shield_relay", "signal_sweep", "relay_drone" }
	store.MarkDirty(player)
	check(store.Save(player), "ordered slots saved")
	local _, loaded = fixture(s.writes[2])
	check(loaded.rewardSlots[1] == "shield_relay" and loaded.equipped.Utility == "RepairPatch", "round trip")
	loaded.rewardSlots = { "glint_cloud", "echo_pack", "volt_bug" }
	check(table.concat(schema.Migrate(loaded).rewardSlots, ",") == "glint_cloud,echo_pack,volt_bug", "new rewards round trip")
	loaded.rewardSlots[2] = "invalid"
	check(schema.Migrate(loaded).rewardSlots[1] == "signal_sweep", "atomic fallback")
end

local function autosave(store, profile, s)
	profile.shots = 1
	profile.hits = 9
	store.MarkDirty(player)
	s.pause = true
	local worker = coroutine.create(function()
		store.Save(player)
	end)
	resume(worker, "writing")
	profile.shots = 7
	profile.settings.VFVolumeMaster = 25
	store.MarkDirty(player)
	return worker
end
do
	local store, profile, s = fixture()
	check(not store.Save(player) and s.attempts == 0, "clean session")
	local worker = autosave(store, profile, s)
	resume(worker)
	check(#s.writes == 1 and s.writes[1].hits == 1, "first save is an isolated sanitized snapshot")
	check(s.writes[1].settings.VFVolumeMaster ~= 25, "nested change leaked into first save")
	check(store.Save(player), "new edits must still be dirty after the old save")
	check(#s.writes == 2 and s.writes[2].shots == 7, "newer profile persisted")
	check(not store.Save(player), "do not replay a clean snapshot")
end

-- Leave and shutdown must both join an autosave and flush later edits before returning.
for _, shutdown in { false, true } do
	local store, profile, s = fixture()
	local worker = autosave(store, profile, s)
	store.BindShutdown()
	local close = coroutine.create(function()
		if shutdown then
			s.close()
		else
			store.Save(player)
			store.Release(player)
		end
	end)
	resume(close, "waiting")
	check(s.attempts == 1 and store.Get(player) == profile, "no overlapping write or premature release")
	resume(worker)
	s.step()
	resume(close)
	check(#s.writes == 2 and s.writes[2].settings.VFVolumeMaster == 25, "latest edit survives close")
	check((store.Get(player) ~= nil) == shutdown, "only leave releases the session")
end

-- The same revision still gets exactly three attempts. A later explicit save can recover.
do
	local store, _, s = fixture()
	s.failures = 3
	store.MarkDirty(player)
	store.SaveAll()
	check(s.attempts == 3 and s.warnings == 3 and #s.writes == 0, "retry budget respected")
	check(store.Save(player) and #s.writes == 1, "failed save must remain dirty")
end
do
	local store, profile, s = fixture()
	s.failures = 3
	local worker = autosave(store, profile, s)
	resume(worker)
	store.Release(player)
	check(s.attempts == 4 and #s.writes == 1 and s.writes[1].shots == 7, "failed old revision cannot hide a newer edit")
end
-- Delay whichever account enters storage first. The second dirty profile
-- must save before that request completes, regardless of table traversal.
do
	local store, profile, s = fixture()
	local peer = { Name = "Peer", UserId = 43 }
	profile.matches = 1
	store.MarkDirty(player)
	store.Load(peer).matches = 2
	store.MarkDirty(peer)
	store.BindShutdown()
	s.pause = true
	local close = coroutine.create(s.close)
	local ok, err = coroutine.resume(close)
	assert(ok, tostring(err))
	check(s.attempts == 2 and #s.writes == 1, "slow profile blocked its peer during shutdown")
	check(coroutine.status(close) == "suspended", "shutdown must join incomplete jobs")
	s.step()
	resume(close)
	check(#s.writes == 2 and s.writes[1].matches + s.writes[2].matches == 3, "both distinct profiles saved")
	check(not next(s.jobs) and not store.Save(player) and not store.Save(peer), "no pending or repeated saves")
end
print("ProfileStore race and retry checks", checks)
