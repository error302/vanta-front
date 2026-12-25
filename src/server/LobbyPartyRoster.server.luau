--!strict
-- Read-only native Roblox Party roster. A caller can only ask for their own
-- party's connected players. No membership is inferred from server occupancy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

type Roster = { status: string, members: { number } }
local known: { [Player]: { at: number, value: Roster } } = {}
local remote = Instance.new("RemoteFunction")
remote.Name = "VF_LobbyPartyRoster"
remote.Parent = ReplicatedStorage

local function readRoster(player: Player): Roster
	local own = { player.UserId }
	local ok, partyId = pcall(function()
		return player.PartyId
	end)
	if not ok or type(partyId) ~= "string" then
		return { status = "unavailable", members = own }
	end
	if partyId == "" then
		return { status = "solo", members = own }
	end
	local allowed, members = pcall(function()
		return SocialService:GetPlayersByPartyId(partyId)
	end)
	if not allowed or type(members) ~= "table" then
		return { status = "unavailable", members = own }
	end
	local others: { number } = {}
	local seen: { [number]: boolean } = { [player.UserId] = true }
	for _, member in members do
		if
			typeof(member) == "Instance"
			and member:IsA("Player")
			and member.Parent == Players
			and not seen[member.UserId]
		then
			seen[member.UserId] = true
			table.insert(others, member.UserId)
		end
	end
	table.sort(others)
	for _, id in others do
		table.insert(own, id)
	end
	return { status = "party", members = own }
end

remote.OnServerInvoke = function(player: Player): Roster
	local cached = known[player]
	local now = os.clock()
	if cached and now - cached.at < 2 then
		return cached.value
	end
	local value = readRoster(player)
	known[player] = { at = now, value = value }
	return value
end

Players.PlayerRemoving:Connect(function(player)
	known[player] = nil
end)
