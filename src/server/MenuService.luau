--!strict
-- Lobby and persistent profile service. Published rank and match receipt
-- attributes are server-owned; menu requests cannot award progression.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local shared = ReplicatedStorage:WaitForChild("shared")
local FeatureFlags = require(shared:WaitForChild("Config"):WaitForChild("FeatureFlags"))
local Arc = require(shared.ArcBuild)
local MenuData = require(shared:WaitForChild("MenuData"))
local TrialArsenal = require(shared:WaitForChild("TrialArsenal"))
local Schema = require(shared.ProfileSchema)
local Utilities = require(shared.UtilityCatalog)
local FieldKit = require(shared.FieldKit)
local Rewards = require(shared.RewardSelection)
local utilityAvailable = FieldKit.available(game:GetService("RunService"):IsStudio(), game.PlaceId, game.GameId)
local ProfileStore = require(script.Parent.ProfileStore)

type Session = {
	profile: Schema.Profile,
	activeSlot: string,
	cameraMode: Enum.DevTouchCameraMovementMode?,
	cameraWatch: RBXScriptConnection?,
}

local MenuService = {}
local sessions: { [Player]: Session } = {}
-- Bumped on Start/Stop so a stale autosave loop exits.
local generation = 0
local connections: { RBXScriptConnection } = {}
local remote: RemoteEvent? = nil
local flags = FeatureFlags.new()

-- Publishes the sanitized profile to the client. Level is always derived from
-- XP, and an unknown attachment code falls back to the factory build.
local function publishProgress(player: Player, session: Session)
	local profile = session.profile
	player:SetAttribute("VFLevel", MenuData.Progress(profile.xp).level)
	player:SetAttribute("VFXP", profile.xp)
	player:SetAttribute("VFCredits", profile.credits)
	player:SetAttribute("VFMatches", profile.matches)
end

local function saveProfile(player: Player)
	ProfileStore.Save(player)
	local session = sessions[player]
	if session then
		publishProgress(player, session)
		local receipt = player:GetAttribute("VFLastAwardId")
		if type(receipt) == "string" then
			player:SetAttribute("VFLastAwardSaveState", ProfileStore.AwardState(player, receipt))
		end
	end
end

local function publish(player: Player, session: Session)
	local profile = session.profile
	publishProgress(player, session)
	player:SetAttribute("VFShots", profile.shots)
	player:SetAttribute("VFHits", profile.hits)
	local equipped, earned = MenuData.OperatorSnapshot(profile.operator, profile.owned)
	-- The outfit is public. Keep the rest of the roster on the owner's PlayerGui.
	task.defer(function()
		local gui = player:WaitForChild("PlayerGui", 10)
		if gui and sessions[player] == session then
			gui:SetAttribute("VFOwnedOperators", earned)
		end
	end)
	player:SetAttribute("VFOperator", equipped)
	player:SetAttribute("VFPrimary", profile.primary)
	player:SetAttribute("VFSecondary", profile.secondary)
	player:SetAttribute("VFUtility", Utilities.Sanitize(profile.equipped.Utility))
	player:SetAttribute("VFRewardSlots", table.concat(profile.rewardSlots, ","))
	player:SetAttribute("VFArcBuild", if Arc.valid(profile.arcBuild) then profile.arcBuild else 0)
	for id, value in profile.settings do
		player:SetAttribute(id, value)
	end
	-- Clearing every action first removes a stale binding after a reset.
	for _, name in Schema.Actions do
		player:SetAttribute("VFBind_" .. name, profile.remaps[name])
	end
end

-- Same-server pairing is independent of the cross-server feature gate.
local localQueue = game:GetService("RunService"):IsStudio()
	or (game.PlaceId == 85291622942077 and game.GameId == 10787650062)
local loading: { [Player]: boolean } = {}
local function join(player: Player)
	if loading[player] or sessions[player] or player.Parent ~= Players then
		return
	end
	loading[player] = true
	local token = generation
	local session: Session = { profile = ProfileStore.Load(player), activeSlot = "Primary" }
	loading[player] = nil
	if player.Parent ~= Players or generation ~= token then
		ProfileStore.Release(player)
		return
	end
	sessions[player] = session
	player:SetAttribute("VFDeployReady", nil)
	-- Native touch Follow steers into the shoulder offset. This feeds back
	-- into the operator yaw, even with both thumbs off the screen. Keep
	-- native drag and collision, and restore the lobby setting on either exit.
	session.cameraWatch = player:GetAttributeChangedSignal("VFDeployReady"):Connect(function()
		if player:GetAttribute("VFDeployReady") then
			session.cameraMode = session.cameraMode or player.DevTouchCameraMode
			player.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Classic
		elseif session.cameraMode then
			player.DevTouchCameraMode = session.cameraMode
			session.cameraMode = nil
		end
	end)
	publish(player, session)
	-- The client treats this last attribute as confirmation it can send input.
	player:SetAttribute("VFQueue", if localQueue then "idle" else "unavailable")
end

local function releaseCamera(player: Player)
	local session = sessions[player]
	if session and session.cameraWatch then
		session.cameraWatch:Disconnect()
		if session.cameraMode and player.Parent == Players then
			player.DevTouchCameraMode = session.cameraMode
		end
	end
end

local function leave(player: Player)
	releaseCamera(player)
	-- Save before dropping the session copy. A failed load stays unsaved.
	saveProfile(player)
	ProfileStore.Release(player)
	sessions[player] = nil
end

-- Called by TrainingSession after the server accepts a Pulse request.
function MenuService.RecordShot(player: Player, hit: boolean): ()
	local session = sessions[player]
	if not session then
		return
	end
	session.profile.shots += 1
	if hit then
		session.profile.hits += 1
	end
	ProfileStore.MarkDirty(player)
	player:SetAttribute("VFShots", session.profile.shots)
	player:SetAttribute("VFHits", session.profile.hits)
end

local function activeMap(): string
	local value = ReplicatedStorage:GetAttribute("VFMap")
	return if typeof(value) == "string" and value ~= "" then value else "TrainingFacility"
end

-- Server authority: a deploy is accepted only for the runtime map staged in
-- this server session. The client selector is a convenience, never the check.
local function allowedMap(mapId: string): boolean
	local map = MenuData.Map(mapId)
	if not map or not map.playable then
		return false
	end
	if not MenuData.InBuild(mapId, activeMap(), ReplicatedStorage:GetAttribute("VFPracticeAvailable")) then
		return false
	end
	if mapId == "TrainingFacility" then
		return true
	end
	if mapId == "DeadHarbor" then
		local mapRoot = workspace:FindFirstChild("VF_Training")
		return mapRoot ~= nil and mapRoot:GetAttribute("MapId") == "DeadHarbor"
	end
	return false
end

local rotation = require(ReplicatedStorage.shared.MapRotationConfig)
local modes = require(ReplicatedStorage.shared.GameModeConfig)
local Ballot = require(script.Parent.MapBallot)
local ballot = Ballot.new()
local recent: { [string]: number } = {}
local played = 0
local options: { string } = {}
local function commonMask(): number
	local mask = modes.All
	for _, peer in Players:GetPlayers() do
		if ballot.members[peer.UserId] then
			mask = bit32.band(mask, peer:GetAttribute("VFQuickActive") or modes.Bits[ballot.mode])
		end
	end
	return mask
end

local function partyId(peer: Player): string?
	local ok, id = pcall(function()
		return peer.PartyId
	end)
	return if ok and id ~= "" then id else nil
end
local function partyReady(): boolean
	local pending = {}
	for _, peer in Players:GetPlayers() do
		local id = partyId(peer)
		if id and id ~= "" and ballot.members[peer.UserId] and peer:GetAttribute("VFQuickActive") then
			pending[id] = true
		end
	end
	for _, peer in Players:GetPlayers() do
		local id = partyId(peer)
		if id and pending[id] and not ballot.members[peer.UserId] then
			return false
		end
	end
	return true
end

local function refreshParty(now: number)
	if #options == 0 or ballot.count < 2 then
		return
	end
	if not partyReady() then
		ballot.ends = nil
		ballot.expires = ballot.expires or now + 90
	elseif not ballot.ends then
		ballot.ends = now + 12
		ballot.expires = nil
	end
end

local function publishBallot()
	ReplicatedStorage:SetAttribute("VFVoteA", options[1])
	ReplicatedStorage:SetAttribute("VFVoteB", options[2])
	ReplicatedStorage:SetAttribute("VFVoteMask", if ballot.count > 0 then commonMask() else nil)
	ReplicatedStorage:SetAttribute("VFVoteMode", ballot.mode)
	ReplicatedStorage:SetAttribute("VFVoteEnd", ballot.ends)
	ReplicatedStorage:SetAttribute("VFVotePlayers", ballot.count)
	local counts = Ballot.tally(ballot)
	ReplicatedStorage:SetAttribute("VFVotes_Random", counts.Random or 0)
	for _, entry in rotation.List() do
		ReplicatedStorage:SetAttribute("VFVotes_" .. entry.id, counts[entry.id] or 0)
	end
end

local function unqueue(p: Player)
	if not ballot.members[p.UserId] then
		return
	end
	Ballot.leave(ballot, p.UserId, workspace:GetServerTimeNow())
	if ballot.count == 0 then
		table.clear(options)
	end
	p:SetAttribute("VFVoteChoice", nil)
	p:SetAttribute("VFVoteId", nil)
	p:SetAttribute("VFQueue", "idle")
	publishBallot()
end

local function enqueue(p: Player, mask: number, now: number, agreed: number?): boolean
	if not modes.ValidFilter(mask) or ballot.members[p.UserId] or ballot.count >= 12 then
		return false
	end
	local sharedMask = bit32.band(mask, commonMask(), agreed or modes.All)
	if sharedMask == 0 or (ballot.count > 0 and not options[1]) then
		return false
	end
	local selected = ballot.mode
	if ballot.count < 2 or (not ballot.ends and not partyReady()) then
		selected = modes.Draw(sharedMask, recent)
	end
	if not selected or not bit32.btest(sharedMask, modes.Bits[selected]) then
		return false
	end
	local previous = ballot.mode
	ballot.mode = selected
	if not Ballot.join(ballot, p.UserId, selected, now) then
		ballot.mode = previous
		return false
	end
	if ballot.count == 1 then
		local current = ReplicatedStorage:GetAttribute("VFRotationMap")
		local pool = {}
		for _, entry in rotation.List() do
			if entry.id ~= current or played == 0 then
				table.insert(pool, entry.id)
			end
		end
		options[1] = table.remove(pool, math.random(#pool))
		options[2] = table.remove(pool, math.random(#pool))
	end
	p:SetAttribute("VFQuickActive", mask)
	p:SetAttribute("VFVoteId", ballot.id)
	p:SetAttribute("VFQueue", "queued")
	refreshParty(now)
	publishBallot()
	return true
end

-- Called only by MatchService after the server has settled the result.
function MenuService.Continue(roster: { Player }, completed: string)
	played += 1
	recent[completed] = played
	local now = workspace:GetServerTimeNow()
	local agreed = modes.All
	for _, p in roster do
		if sessions[p] and p.Parent == Players then
			agreed = bit32.band(agreed, p:GetAttribute("VFQuickActive") or modes.All)
		end
	end
	for _, p in roster do
		local mask = p:GetAttribute("VFQuickActive")
		if mask and sessions[p] and p.Parent == Players and not p:GetAttribute("VFDeployReady") then
			if not enqueue(p, mask, now, agreed) then
				p:SetAttribute("VFQuickActive", nil)
			end
		end
	end
end

local function admit(p: Player, mapId: string, explore: string?)
	p:SetAttribute("VFLoadedId", nil)
	-- Do not show an older result during the next deployment.
	for _, key in
		{ "Id", "XP", "CompletionXP", "ParticipationXP", "ObjectiveXP", "OutcomeXP", "Mode", "Result", "SaveState" }
	do
		p:SetAttribute("VFLastAward" .. key, nil)
	end
	p:SetAttribute("VFExploreMap", explore)
	-- Admission identity survives avatar respawns. VFDeployedAt is also used
	-- by TrainingSession as a spawn-grace timestamp and changes on respawn.
	p:SetAttribute("VFDeploymentId", HttpService:GenerateGUID(false))
	p:SetAttribute("VFDeployedAt", workspace:GetServerTimeNow())
	p:SetAttribute("VFDeployReady", mapId)
end

local function finishBallot(now: number)
	local prior = ballot.ends
	refreshParty(now)
	if prior ~= ballot.ends then
		publishBallot()
	end
	local winner = Ballot.winner(
		ballot,
		now,
		rotation,
		ReplicatedStorage:GetAttribute("VFRotationMap"),
		ReplicatedStorage:GetAttribute("VFNextMap")
	)
	local expired = ballot.expires and now >= ballot.expires
	if not winner and not expired then
		return
	end
	local participants = {}
	local busy = false
	for _, p in Players:GetPlayers() do
		if ballot.members[p.UserId] and sessions[p] and not p:GetAttribute("VFDeployReady") then
			table.insert(participants, p)
		elseif p:GetAttribute("VFDeployReady") == "DeadHarbor" then
			busy = true
		end
	end
	local start = winner
		and not busy
		and #participants == ballot.count
		and allowedMap("DeadHarbor")
		and ReplicatedStorage:GetAttribute("VFMatchPhase") ~= "Results"
	if start then
		if options[1] then
			local totals = Ballot.tally(ballot)
			local high, tied = 0, {}
			for _, id in { options[1], options[2], "Random" } do
				local votes = totals[id] or 0
				if votes > high then
					table.clear(tied)
					high = votes
				end
				if votes == high then
					table.insert(tied, id)
				end
			end
			local chosen = tied[math.random(#tied)]
			winner = if chosen == "Random" then options[math.random(2)] else chosen
		end
		ReplicatedStorage:SetAttribute("VFRotationMap", winner)
		for _, p in participants do
			p:SetAttribute("VFPlaylist", ballot.mode)
		end
	end
	for _, p in participants do
		unqueue(p)
		if start then
			admit(p, "DeadHarbor")
		elseif remote then
			p:SetAttribute("VFQuickActive", nil)
			remote:FireClient(p, if expired then "VoteTimeout" else "Unavailable")
		end
	end
end

local function rotate(completed: string?)
	local current = completed or ReplicatedStorage:GetAttribute("VFRotationMap")
	ReplicatedStorage:SetAttribute("VFNextMap", rotation.Next(current).id)
end
function MenuService.Start()
	generation += 1
	local token = generation
	ReplicatedStorage:SetAttribute("VFRotationMap", "DeadHarbor")
	ReplicatedStorage:SetAttribute("VFNextMap", "DeadHarbor")
	flags = FeatureFlags.new()
	ReplicatedStorage:SetAttribute("VFLocalQueue", localQueue)
	ReplicatedStorage:SetAttribute("VFMatchmakingEnabled", flags.MatchmakingEnabled)
	ReplicatedStorage:SetAttribute("VFStoreEnabled", flags.StoreEnabled)
	local r = Instance.new("RemoteEvent")
	r.Name = "VF_Menu"
	r.Parent = ReplicatedStorage
	remote = r
	table.insert(connections, Players.PlayerAdded:Connect(join))
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(p)
			unqueue(p)
			leave(p)
		end)
	)
	publishBallot()
	if localQueue then
		task.spawn(function()
			while generation == token do
				task.wait(0.25)
				if generation == token and ballot.count > 0 then
					finishBallot(workspace:GetServerTimeNow())
				end
			end
		end)
	end
	ProfileStore.BindShutdown()
	task.spawn(function()
		while generation == token do
			task.wait(120)
			for player in sessions do
				saveProfile(player)
			end
		end
	end)
	table.insert(
		connections,
		r.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
			if type(action) ~= "string" then
				return
			end
			-- Trial preset selection is one atomic request with an explicit
			-- acknowledgement. A dropped request can no longer leave the UI
			-- claiming a weapon the server never equipped.
			if action == "TrialWeapon" then
				local current = TrialArsenal.resolve(
					player:GetAttribute("VFTrialPrimary"),
					player:GetAttribute("VFSide"),
					player:GetAttribute("VFMelee"),
					player:GetAttribute("VFStartSlot")
				)
				local result = TrialArsenal.request(value, current, {
					available = TrialArsenal.available(
						game:GetService("RunService"):IsStudio(),
						game.PlaceId,
						game.GameId,
						workspace:GetAttribute("VFStandardKitOnly") == true
					),
					ready = sessions[player] ~= nil,
					deployReady = player:GetAttribute("VFDeployReady") ~= nil,
				})
				if result.ok then
					player:SetAttribute("VFTrialPrimary", result.selection.primary)
					player:SetAttribute("VFSide", result.selection.secondary)
					player:SetAttribute("VFMelee", result.selection.melee)
					player:SetAttribute("VFStartSlot", result.selection.start)
				end
				local ackToken: number? = nil
				if type(value) == "table" then
					local raw = (value :: any).token
					if type(raw) == "number" then
						ackToken = raw
					end
				end
				r:FireClient(player, "TrialWeapon", {
					ok = result.ok,
					reason = result.reason,
					requested = result.requested,
					token = ackToken,
					selection = result.selection,
				})
				return
			end
			local session = sessions[player]
			if not session then
				return
			end
			if
				action == "Playlist"
				and not ballot.members[player.UserId]
				and not player:GetAttribute("VFDeployReady")
				and type(value) == "string"
				and table.find(modes.Order, value)
			then
				player:SetAttribute("VFPlaylist", value)
			elseif action == "SetOperator" then
				if
					typeof(value) == "string"
					and session.profile.owned[value] == true
					and MenuData.Operator(value)
					and not player:GetAttribute("VFDeployReady")
				then
					session.profile.operator = value
					player:SetAttribute("VFOperator", value)
					ProfileStore.MarkDirty(player)
				end
			elseif action == "SetRewards" then
				local slots = Rewards.CanRequest(value, {
					ready = true,
					available = utilityAvailable,
					deployed = player:GetAttribute("VFDeployReady") ~= nil,
					queued = ballot.members[player.UserId] ~= nil or player:GetAttribute("VFQueue") == "queued",
				})
				local profile = session.profile
				if slots and table.concat(slots, ",") ~= table.concat(profile.rewardSlots, ",") then
					profile.rewardSlots = slots
					player:SetAttribute("VFRewardSlots", table.concat(slots, ","))
					ProfileStore.MarkDirty(player)
				end
				r:FireClient(player, "RewardSelection", {
					ok = slots ~= nil,
					selected = table.clone(profile.rewardSlots),
				})
			elseif action == "SetUtility" then
				local allowed = Utilities.CanSelect(value, {
					ready = true,
					available = utilityAvailable,
					deployed = player:GetAttribute("VFDeployReady") ~= nil,
					queued = ballot.members[player.UserId] ~= nil,
				})
				if allowed then
					local id = Utilities.Sanitize(value)
					if session.profile.equipped.Utility ~= id then
						session.profile.equipped.Utility = id
						player:SetAttribute("VFUtility", id)
						ProfileStore.MarkDirty(player)
					end
				end
				r:FireClient(player, "UtilitySelection", {
					ok = allowed,
					selected = Utilities.Sanitize(session.profile.equipped.Utility),
				})
			elseif action == "SetOpticArt" then
				-- Game cosmetic selection only. No change to ArcBuild or game statistics.
				local valid = type(value) == "number" and value >= 1 and value <= 6 and value % 1 == 0
				local asset = if valid
					then ReplicatedStorage:FindFirstChild(string.format("VF_Optic_Art_%02d", value))
					else nil
				local allowed = asset ~= nil
					and asset:IsA("Model")
					and asset:GetAttribute("ArtOnly") == true
					and not player:GetAttribute("VFDeployReady")
				if allowed then
					player:SetAttribute("VFOpticArtVariant", value)
				end
				r:FireClient(
					player,
					"OpticArtSelection",
					{ ok = allowed, selected = player:GetAttribute("VFOpticArtVariant") }
				)
			elseif action == "SetArcBuild" then
				if not player:GetAttribute("VFDeployReady") and Arc.valid(value) then
					session.profile.arcBuild = value
					player:SetAttribute("VFArcBuild", value)
					ProfileStore.MarkDirty(player)
				end
			elseif action == "SaveSetting" then
				if type(value) == "table" and type(value.id) == "string" then
					if Schema.SetSetting(session.profile, value.id, value.value) then
						player:SetAttribute(value.id, session.profile.settings[value.id])
						ProfileStore.MarkDirty(player)
					end
				end
			elseif action == "SaveRemaps" then
				if type(value) == "table" then
					session.profile.remaps = Schema.Remaps(value)
					for _, name in Schema.Actions do
						player:SetAttribute("VFBind_" .. name, session.profile.remaps[name])
					end
					ProfileStore.MarkDirty(player)
				end
			elseif action == "SetActiveSlot" then
				if value == "Primary" or value == "Secondary" then
					session.activeSlot = value
				end
			elseif action == "MapVote" then
				if
					localQueue
					and ballot.members[player.UserId]
					and type(value) == "table"
					and type(value.map) == "string"
					and #value.map <= 32
					and (if options[1] then value.map == "Random" or table.find(options, value.map) else rotation.Get(value.map))
					and type(value.id) == "number"
					and Ballot.cast(ballot, player.UserId, value.id, value.map, workspace:GetServerTimeNow())
				then
					player:SetAttribute("VFVoteChoice", value.map)
					publishBallot()
				end
			elseif action == "CancelQueue" or action == "ReturnLobby" then
				-- A delayed Leave from a previous ballot must not withdraw the
				-- player from an automatic intermission or cancel a live spawn.
				if action == "CancelQueue" then
					if not ballot.members[player.UserId] or (options[1] and value ~= ballot.id) then
						return
					end
				elseif not player:GetAttribute("VFDeployReady") then
					return
				end
				player:SetAttribute("VFQuickActive", nil)
				unqueue(player)
				if action == "ReturnLobby" then
					player:SetAttribute("VFDeployReady", nil)
					player:SetAttribute("VFExploreMap", nil)
				end
			elseif action == "ExploreMap" then
				-- Existing alternate layouts are available as solo exploration, not
				-- the harbor's mission. Reserve the same one-arena deployment slot.
				if
					type(value) ~= "string"
					or #value > 32
					or value == "DeadHarbor"
					or not rotation.Get(value)
					or not allowedMap("DeadHarbor")
					or player:GetAttribute("VFDeployReady")
					or ballot.count > 0
					or ReplicatedStorage:GetAttribute("VFMatchPhase") == "Results"
				then
					r:FireClient(player, "Unavailable")
					return
				end
				for _, peer in Players:GetPlayers() do
					if peer:GetAttribute("VFDeployReady") == "DeadHarbor" then
						r:FireClient(player, "VoteBusy")
						return
					end
				end
				admit(player, "DeadHarbor", value)
			elseif action == "Loaded" then
				if type(value) == "string" and value == player:GetAttribute("VFDeploymentId")
					and player:GetAttribute("VFQuickActive") and player:GetAttribute("VFDeployReady") == "DeadHarbor"
				then
					player:SetAttribute("VFLoadedId", value)
				end
			elseif action == "Deploy" or action == "Queue" or action == "JoinLive" then
				local late = action == "JoinLive"
				if late and (type(value) ~= "number" or value ~= ReplicatedStorage:GetAttribute("VFSession")
					or ReplicatedStorage:GetAttribute("VFMatchPhase") ~= "Active") then
					r:FireClient(player, "Unavailable")
					return
				end
				local joining = action == "Queue"
				local mapId = if joining or late then "DeadHarbor" else value
				if
					typeof(mapId) ~= "string"
					or not allowedMap(mapId)
					or player:GetAttribute("VFDeployReady")
					or ballot.members[player.UserId]
					or (joining and not localQueue)
				then
					return
				end
				if mapId == "DeadHarbor" then
					local n = 0
					for _, peer in Players:GetPlayers() do
						if peer:GetAttribute("VFDeployReady") == "DeadHarbor" then
							if peer:GetAttribute("VFExploreMap") then
								r:FireClient(player, "VoteBusy")
								return
							end
							n += 1
						end
					end
					if (late and n < 2) or n >= 12 or ReplicatedStorage:GetAttribute("VFMatchPhase") == "Results"
						or (n >= 2 and ReplicatedStorage:GetAttribute("VFMatchPhase") ~= "Active") then
						r:FireClient(player, "Unavailable")
						return
					end
					if joining then
						if type(value) == "number" then
							if n > 0 or not enqueue(player, value, workspace:GetServerTimeNow()) then
								r:FireClient(player, "VoteBusy")
							elseif Schema.SetSetting(session.profile, "VFQuickModes", value) then
								player:SetAttribute("VFQuickModes", value)
								ProfileStore.MarkDirty(player)
							end
							return
						end
						local mode = value or player:GetAttribute("VFPlaylist") or "TDM"
						if type(mode) ~= "string" or not table.find(modes.Order, mode) then
							return
						end
						if n > 0 or options[1] or not Ballot.join(ballot, player.UserId, mode, workspace:GetServerTimeNow()) then
							r:FireClient(player, "VoteBusy")
							return
						end
						player:SetAttribute("VFPlaylist", mode)
						player:SetAttribute("VFVoteId", ballot.id)
						publishBallot()
						player:SetAttribute("VFQueue", "queued")
						return
					end
					-- A direct solo request must not start PvP or bypass an open ballot.
					if localQueue and (ballot.count > 0 or n == 1) then
						r:FireClient(player, "VoteBusy")
						return
					end
				end
				admit(player, mapId)
			end
		end)
	)
	-- Install listeners before yielding to storage. A slow first profile must
	-- not block the kernel or cause a second player to miss PlayerAdded.
	for _, player in Players:GetPlayers() do
		task.defer(join, player)
	end
end

function MenuService.Stop()
	ballot = Ballot.new()
	table.clear(options)
	table.clear(recent)
	played = 0
	publishBallot()
	generation += 1
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if remote then
		remote:Destroy()
		remote = nil
	end
	for player in sessions do
		releaseCamera(player)
		ProfileStore.Save(player)
		ProfileStore.Release(player)
	end
	table.clear(sessions)
end

return {
	Name = "MenuService",
	Rotate = rotate,
	Continue = MenuService.Continue,
	Start = MenuService.Start,
	Stop = MenuService.Stop,
	-- Match IDs and evidence are exclusively internal server calls, not VF_Menu actions.
	NewMatchKey = function(): string
		return "match_" .. HttpService:GenerateGUID(false)
	end,
	CareerHits = function(player: Player): number
		local session = sessions[player]
		return if session then session.profile.hits else 0
	end,
	RecordMatch = function(
		player: Player,
		key: string,
		mode: string,
		outcome: string,
		hits: number,
		eliminations: number,
		objectives: number
	): boolean
		local session = sessions[player]
		local award = Schema.MatchBreakdown(mode, outcome, hits, eliminations, objectives)
		if not session or not award or not Schema.ApplyMatchAward(session.profile, key, award.total) then
			return false
		end
		ProfileStore.MarkDirty(player)
		publishProgress(player, session)
		player:SetAttribute("VFLastAwardXP", award.total)
		player:SetAttribute("VFLastAwardCompletionXP", award.completion)
		player:SetAttribute("VFLastAwardParticipationXP", award.participation)
		player:SetAttribute("VFLastAwardObjectiveXP", award.objective)
		player:SetAttribute("VFLastAwardOutcomeXP", award.outcome)
		player:SetAttribute("VFLastAwardMode", mode)
		player:SetAttribute("VFLastAwardResult", outcome)
		player:SetAttribute("VFLastAwardSaveState", ProfileStore.AwardState(player, key))
		player:SetAttribute("VFLastAwardId", key) -- publish commit marker last
		-- Persist outside the gameplay heartbeat. Autosave/leave can retry.
		task.defer(saveProfile, player)
		return true
	end,
	RecordShot = function(player: Player, hit: boolean)
		MenuService.RecordShot(player, hit)
	end,
}
