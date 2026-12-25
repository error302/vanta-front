--!strict
-- Client view of the server's own-party-only roster. No friend data is sent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Roster = { status: string, members: { Player } }

local PartyRoster = {}

function PartyRoster.new(player: Player)
	local current: Roster = { status = "checking", members = { player } }
	local function refresh(): boolean
		local remote = ReplicatedStorage:FindFirstChild("VF_LobbyPartyRoster")
		local nextRoster: Roster = { status = "unavailable", members = { player } }
		if remote and remote:IsA("RemoteFunction") then
			local ok, result = pcall(function()
				return remote:InvokeServer()
			end)
			if ok and type(result) == "table" and type(result.members) == "table" then
				if result.status == "solo" or result.status == "party" then
					nextRoster.status = result.status
					if result.status == "party" then
						local seen: { [number]: boolean } = { [player.UserId] = true }
						for _, id in result.members do
							if type(id) == "number" and not seen[id] then
								local member = Players:GetPlayerByUserId(id)
								if member then
									seen[id] = true
									table.insert(nextRoster.members, member)
								end
							end
						end
					end
				end
			end
		end
		local changed = nextRoster.status ~= current.status or #nextRoster.members ~= #current.members
		if not changed then
			for i, member in nextRoster.members do
				if current.members[i] ~= member then
					changed = true
					break
				end
			end
		end
		current = nextRoster
		return changed
	end
	return {
		get = function(): Roster
			return current
		end,
		refresh = refresh,
	}
end

return PartyRoster
