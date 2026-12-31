--!strict
-- M7-01 Roblox adapter for the pure ProfileSchema. One session copy per
-- player, saved on leave, on a dirty autosave and at shutdown.
--
-- Failure policy: a failed load NEVER becomes a save. When DataStores are
-- unavailable (Studio without API access, outage) the game runs session-only
-- and leaves the stored profile untouched.
--
-- Match XP and match counts use a monotonic receipt union across servers.
-- Other profile fields still use last-write-wins; a full session lock is a
-- separate public release gate.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Schema = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ProfileSchema"))

type Session = {
	profile: Schema.Profile,
	loaded: boolean,
	revision: number,
	attempted: number,
	persisted: number,
	saving: boolean,
	persistedAwards: { [string]: number },
	failed: boolean,
}

local ProfileStore = {}

local sessions: { [Player]: Session } = {}
local store: DataStore? = nil

local function key(player: Player): string
	-- User id, never a display name, so a rename or data-subject request keeps
	-- the record addressable.
	return "u" .. player.UserId
end

local function setup()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Schema.Key)
	end)
	if ok then
		store = result
	else
		warn("[ProfileStore] DataStore unavailable, running session-only: " .. tostring(result))
	end
end
setup()

function ProfileStore.Available(): boolean
	return store ~= nil
end

function ProfileStore.Get(player: Player): Schema.Profile?
	local session = sessions[player]
	return if session then session.profile else nil
end

function ProfileStore.Load(player: Player): Schema.Profile
	local existing = sessions[player]
	if existing then
		return existing.profile
	end
	local profile = Schema.New()
	local loaded = false
	local migrated = false
	if store then
		local ok, result = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			-- A nil result is a genuinely new player, so saving is safe.
			loaded = true
			if result ~= nil then
				profile = Schema.Migrate(result)
				migrated = type(result) ~= "table" or result.version ~= Schema.Version
			end
		else
			warn("[ProfileStore] load failed for " .. player.Name .. ": " .. tostring(result))
		end
	end
	sessions[player] = {
		profile = profile,
		loaded = loaded,
		revision = if migrated then 1 else 0,
		attempted = 0,
		persisted = 0,
		saving = false,
		persistedAwards = table.clone(profile.matchAwards),
		failed = false,
	}
	return profile
end

-- Last result receipt state: data load failures never become writes.
function ProfileStore.AwardState(player: Player, receipt: string): string
	local session = sessions[player]
	if not session or not session.loaded or not store then
		return "SessionOnly"
	end
	if session.persistedAwards[receipt] ~= nil then
		return "Saved"
	end
	return if session.failed then "Unconfirmed" else "Pending"
end

function ProfileStore.MarkDirty(player: Player)
	local session = sessions[player]
	if session then
		session.revision += 1
	end
end

function ProfileStore.Save(player: Player): boolean
	local session = sessions[player]
	if not session or not store or not session.loaded or session.saving or session.persisted == session.revision then
		return false
	end
	-- Keep retries on one immutable snapshot. Any edit made while UpdateAsync
	-- yields belongs to a later revision and still needs a save.
	local snapshot = Schema.Sanitize(session.profile)
	session.attempted = session.revision
	session.saving = true
	local saved = false
	local confirmed: Schema.Profile? = nil
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function(previous)
				local merged = Schema.Sanitize(snapshot)
				Schema.MergeMatchProgress(merged, previous)
				confirmed = merged
				return merged
			end)
		end)
		if ok then
			saved = true
			break
		end
		warn(string.format("[ProfileStore] save attempt %d failed for %s: %s", attempt, player.Name, tostring(err)))
		task.wait(attempt)
	end
	session.saving = false
	session.failed = not saved
	if saved and confirmed then
		session.persisted = session.attempted
		session.persistedAwards = table.clone(confirmed.matchAwards)
		-- Preserve awards earned during the yielding write. Only confirmed
		-- receipts enter persistedAwards; a later revision remains dirty.
		Schema.MergeMatchProgress(session.profile, confirmed)
	end
	return saved
end

-- A leave or shutdown can race the periodic save. Join the single writer,
-- then flush only edits newer than its snapshot. A failed revision already
-- used its retry budget. Ordinary autosaves never loop on ongoing gameplay.
local function finishSave(player: Player, session: Session)
	while sessions[player] == session and session.loaded and session.attempted > 0 do
		if session.saving then
			task.wait()
		elseif session.attempted < session.revision then
			ProfileStore.Save(player)
		else
			break
		end
	end
end

-- The close deadline is shared across all players. A blocked request for one
-- profile must not delay the first attempt for everyone else. Each session
-- still has one writer, including when MenuService.Stop runs at the same time.
local function drain(player: Player, session: Session)
	if sessions[player] == session then
		ProfileStore.Save(player)
		finishSave(player, session)
	end
end

function ProfileStore.SaveAll()
	local pending = 0
	for player, session in sessions do
		if session.loaded and session.persisted ~= session.revision then
			pending += 1
			task.spawn(function()
				local ok, err = pcall(drain, player, session)
				pending -= 1
				if not ok then
					warn("[ProfileStore] close failed: " .. tostring(err))
				end
			end)
		end
	end
	while pending > 0 do
		task.wait()
	end
end

function ProfileStore.Release(player: Player)
	local session = sessions[player]
	if session then
		finishSave(player, session)
		if sessions[player] == session then
			sessions[player] = nil
		end
	end
end

-- Called once by MenuService so the shutdown path exists even if no menu
-- remote was ever created.
local shutdownBound = false
function ProfileStore.BindShutdown()
	if shutdownBound then
		return
	end
	shutdownBound = true
	game:BindToClose(function()
		ProfileStore.SaveAll()
	end)
end

return ProfileStore
