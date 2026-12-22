--!strict
-- MENU-04 lobby session service. Keeps truthful session-only profile state on
-- the player as attributes and validates menu requests. No persistence yet
-- (profile save/load arrives with M7-01). No purchases, no fabricated stats.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("shared")
local FeatureFlags = require(shared:WaitForChild("Config"):WaitForChild("FeatureFlags"))
local Arc = require(shared.ArcBuild)
local MenuData = require(shared:WaitForChild("MenuData"))

type Session = {
	level: number,
	xp: number,
	credits: number,
	matches: number,
	shots: number,
	hits: number,
	operator: string,
	primary: string,
	secondary: string,
	activeSlot: string,
	owned: { [string]: boolean },
}

local MenuService = {}
local sessions: { [Player]: Session } = {}
local connections: { RBXScriptConnection } = {}
local remote: RemoteEvent? = nil
local flags = FeatureFlags.new()

local function publish(player: Player, session: Session)
	player:SetAttribute("VFLevel", session.level)
	player:SetAttribute("VFXP", session.xp)
	player:SetAttribute("VFCredits", session.credits)
	player:SetAttribute("VFMatches", session.matches)
	player:SetAttribute("VFShots", session.shots)
	player:SetAttribute("VFHits", session.hits)
	player:SetAttribute("VFOperator", session.operator)
	player:SetAttribute("VFPrimary", session.primary)
	player:SetAttribute("VFSecondary", session.secondary)
end

-- Same-server pairing is independent of the cross-server feature gate.
local localQueue = game:GetService("RunService"):IsStudio()
local function join(player: Player)
	local session: Session = {
		level = MenuData.DefaultProfile.level,
		xp = MenuData.DefaultProfile.xp,
		credits = MenuData.DefaultProfile.credits,
		matches = MenuData.DefaultProfile.matches,
		shots = MenuData.DefaultProfile.shots,
		hits = MenuData.DefaultProfile.hits,
		operator = MenuData.DefaultProfile.operator,
		primary = MenuData.DefaultProfile.primary,
		secondary = MenuData.DefaultProfile.secondary,
		activeSlot = "Primary",
		owned = { op_zero = true, op_nova = true },
	}
	sessions[player] = session
	player:SetAttribute("VFQueue", if localQueue then "idle" else "unavailable")
	player:SetAttribute("VFDeployReady", nil)
	publish(player, session)
end

local function leave(player: Player)
	sessions[player] = nil
end

-- Called by TrainingSession after the server accepts a Pulse request.
function MenuService.RecordShot(player: Player, hit: boolean): ()
	local session = sessions[player]
	if not session then
		return
	end
	session.shots += 1
	if hit then
		session.hits += 1
	end
	player:SetAttribute("VFShots", session.shots)
	if hit then
		player:SetAttribute("VFHits", session.hits)
	end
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
local function rotate()
	local current = ReplicatedStorage:GetAttribute("VFRotationMap")
	local choices = {}
	for _, map in rotation.List() do
		if map.id ~= current then
			table.insert(choices, map.id)
		end
	end
	ReplicatedStorage:SetAttribute("VFRotationMap", choices[math.random(#choices)])
end
function MenuService.Start()
	ReplicatedStorage:SetAttribute("VFRotationMap", "DeadHarbor")
	flags = FeatureFlags.new()
	ReplicatedStorage:SetAttribute("VFLocalQueue", localQueue)
	ReplicatedStorage:SetAttribute("VFMatchmakingEnabled", flags.MatchmakingEnabled)
	ReplicatedStorage:SetAttribute("VFStoreEnabled", flags.StoreEnabled)
	local r = Instance.new("RemoteEvent")
	r.Name = "VF_Menu"
	r.Parent = ReplicatedStorage
	remote = r
	for _, player in Players:GetPlayers() do
		join(player)
	end
	table.insert(connections, Players.PlayerAdded:Connect(join))
	table.insert(connections, Players.PlayerRemoving:Connect(leave))
	table.insert(
		connections,
		r.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
			local session = sessions[player]
			if not session or type(action) ~= "string" then
				return
			end
			if
				action == "Playlist"
				and not player:GetAttribute("VFDeployReady")
				and type(value) == "string"
				and table.find(modes.Order, value)
			then
				player:SetAttribute("VFPlaylist", value)
			elseif action == "SetOperator" then
				if typeof(value) == "string" and session.owned[value] and not player:GetAttribute("VFDeployReady") then
					session.operator = value
					player:SetAttribute("VFOperator", value)
				end
			elseif action == "TrialWeapon" then
				local catalog = require(ReplicatedStorage.shared.TrialArsenal)
				if
					game.PlaceId == 0
					and game:GetService("RunService"):IsStudio()
					and not player:GetAttribute("VFDeployReady")
					and catalog.valid(value)
				then
					local a, b, m, start = catalog.select(
						value :: string,
						player:GetAttribute("VFTrialPrimary") or "ar_01",
						player:GetAttribute("VFSide") or "side_01",
						player:GetAttribute("VFMelee") or "Knife"
					)
					player:SetAttribute("VFTrialPrimary", a)
					player:SetAttribute("VFSide", b)
					player:SetAttribute("VFMelee", m)
					player:SetAttribute("VFStartSlot", start)
				end
			elseif action == "SetArcBuild" then
				if not player:GetAttribute("VFDeployReady") and Arc.valid(value) then
					player:SetAttribute("VFArcBuild", value)
				end
			elseif action == "SetActiveSlot" then
				if value == "Primary" or value == "Secondary" then
					session.activeSlot = value
				end
			elseif action == "CancelQueue" then
				if player:GetAttribute("VFQueue") == "queued" then
					player:SetAttribute("VFQueue", "idle")
				end
			elseif action == "ReturnLobby" then
				player:SetAttribute("VFDeployReady", nil)
				if localQueue then
					player:SetAttribute("VFQueue", "idle")
				end
			elseif action == "Deploy" or action == "Queue" then
				local waitForPeer = action == "Queue"
				local mapId = if waitForPeer then "DeadHarbor" else value
				if
					typeof(mapId) ~= "string"
					or not allowedMap(mapId)
					or player:GetAttribute("VFDeployReady")
					or player:GetAttribute("VFQueue") == "queued"
					or (waitForPeer and not localQueue)
				then
					return
				end
				local function admit(p: Player)
					p:SetAttribute("VFDeployedAt", workspace:GetServerTimeNow())
					p:SetAttribute("VFDeployReady", mapId)
					if localQueue then
						p:SetAttribute("VFQueue", "idle")
					end
				end
				if mapId == "DeadHarbor" then
					local n = 0
					local waiting: Player? = nil
					for _, peer in Players:GetPlayers() do
						if peer:GetAttribute("VFDeployReady") == "DeadHarbor" then
							n += 1
						elseif
							peer ~= player
							and peer:GetAttribute("VFQueue") == "queued"
							and not peer:GetAttribute("VFDeployReady")
						then
							waiting = peer
						end
					end
					if n >= 12 or ReplicatedStorage:GetAttribute("VFMatchPhase") == "Results" then
						r:FireClient(player, "Unavailable")
						return
					end
					if waiting and n < 11 then
						admit(waiting)
					elseif waitForPeer and n == 0 then
						player:SetAttribute("VFQueue", "queued")
						return
					end
				end
				admit(player)
			end
		end)
	)
end

function MenuService.Stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if remote then
		remote:Destroy()
		remote = nil
	end
	table.clear(sessions)
end

return {
	Name = "MenuService",
	Rotate = rotate,
	Start = MenuService.Start,
	Stop = MenuService.Stop,
	RecordShot = function(player: Player, hit: boolean)
		MenuService.RecordShot(player, hit)
	end,
}
