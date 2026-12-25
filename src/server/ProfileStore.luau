--!strict
-- M7-01 Roblox adapter for the pure ProfileSchema. One session copy per
-- player, saved on leave, on a dirty autosave and at shutdown.
--
-- Failure policy: a failed load NEVER becomes a save. When DataStores are
-- unavailable (Studio without API access, outage) the game runs session-only
-- and leaves the stored profile untouched.
--
-- Known limitation: this is last-write-wins across servers, not a full
-- ProfileStore-style session lock. A player who hops servers while an old
-- session is still saving can lose the later write. Fix before public release.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Schema = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("ProfileSchema"))

type Session = {
	profile: Schema.Profile,
	loaded: boolean,
	dirty: boolean,
	saving: boolean,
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
	sessions[player] = { profile = profile, loaded = loaded, dirty = migrated, saving = false }
	return profile
end

function ProfileStore.MarkDirty(player: Player)
	local session = sessions[player]
	if session then
		session.dirty = true
	end
end

function ProfileStore.Save(player: Player): boolean
	local session = sessions[player]
	if not session or not store or not session.loaded or session.saving or not session.dirty then
		return false
	end
	session.saving = true
	local snapshot = Schema.Sanitize(session.profile)
	local saved = false
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function()
				return snapshot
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
	if saved then
		session.dirty = false
	end
	return saved
end

function ProfileStore.SaveAll()
	for player in sessions do
		ProfileStore.Save(player)
	end
end

function ProfileStore.Release(player: Player)
	sessions[player] = nil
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
		-- Give UpdateAsync a moment to finish; Roblox allows up to 30 s.
		task.wait(2)
	end)
end

return ProfileStore
