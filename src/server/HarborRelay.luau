--!strict
-- Solo objective clock. Completed runs may send a server-only progression receipt.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local config = require(storage.shared.DeadHarbor)

return function(
	map: Instance,
	linkState: (number, Model, Vector3) -> string,
	rotate: ((string) -> ())?,
	newMatchKey: (() -> string)?,
	recordMatch: ((Player, string, string, string, number, number, number) -> boolean)?
)
	local index, hold, elapsed = 1, 0, 0
	local deadline = 0
	local status = "CLEAR"
	local finishTime: number? = nil
	local runner: Player? = nil
	local deployment: string? = nil
	local runId: string? = nil
	local function publish()
		if deadline == 0 then
			storage:SetAttribute("VFRelayGunKill", false)
		end
		storage:SetAttribute("RelayLinkState", if index > 0 and deadline > 0 and hold > 0 then status else "CLEAR")
		storage:SetAttribute("RelayFinishTime", if index == 0 then finishTime else nil)
		storage:SetAttribute("RelayIndex", index)
		storage:SetAttribute("RelayDeadline", deadline)
		storage:SetAttribute("RelayHold", math.floor(100 * hold / config.hold))
	end
	storage:SetAttribute("RelayResult", nil)
	publish()
	return run.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.075 then
			return
		end
		local step = math.min(elapsed, 0.2)
		elapsed = 0
		local now = workspace:GetServerTimeNow()
		local deployed = {}
		for _, p in players:GetPlayers() do
			if p:GetAttribute("VFDeployReady") == "DeadHarbor" and not p:GetAttribute("VFExploreMap") then
				table.insert(deployed, p)
			end
		end
		-- Only solo deployments run relays. Multiplayer uses the team clock.
		if #deployed ~= 1 then
			if deadline ~= 0 then
				index, deadline, hold = 1, 0, 0
				storage:SetAttribute("RelayResult", nil)
				publish()
			end
			runner, deployment, runId = nil, nil, nil
			return
		end
		-- Only a new menu admission resets a run. TrainingSession updates the
		-- spawn-grace VFDeployedAt timestamp on every avatar respawn.
		local rawId = deployed[1]:GetAttribute("VFDeploymentId")
		local admission = if type(rawId) == "string" then rawId else nil
		if runner ~= deployed[1] or deployment ~= admission then
			runner, deployment, runId = deployed[1], admission, nil
			index, deadline, hold = 1, 0, 0
			storage:SetAttribute("RelayResult", nil)
			publish()
		end
		if index == 0 then
			if now < deadline then
				return
			end
			for _, p in deployed do
				if p.Parent == players then
					p:SetAttribute("VFDeployReady", nil)
				end
			end
			index, deadline = 1, 0
			runner, deployment, runId = nil, nil, nil
			storage:SetAttribute("RelayResult", nil)
			publish()
			return
		end
		local target = map:FindFirstChild("Relay" .. index)
		if not target then
			return
		end
		local pad = target :: BasePart
		local occupied = false
		for _, p in deployed do
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local root = h and h.RootPart
			if root and h and h.Health > 0 then
				local offset = root.Position - pad.Position
				if deadline == 0 then
					deadline = now + config.seconds
					runId = if newMatchKey then newMatchKey() else nil
				end
				if offset.Y > 0 and offset.Y < 6 and Vector2.new(offset.X, offset.Z).Magnitude <= config.radius then
					occupied = true
					status = linkState(index, p.Character :: Model, root.Position)
				end
			end
		end
		if deadline == 0 then
			return
		end
		-- Solo requires a confirmed firearm elimination during this run.
		local rate = config.linkRates[status]
		local locked = index == #config.relays and not storage:GetAttribute("VFRelayGunKill")
		hold = if occupied and not locked then hold + step * rate else 0
		local expired = now >= deadline
		if not expired and hold >= config.hold then
			for _, p in deployed do
				local c = p.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				local root = h and h.RootPart
				if c and root and h and h.Health > 0 then
					local offset = root.Position - pad.Position
					if
						offset.Y > 0
						and offset.Y < 6
						and Vector2.new(offset.X, offset.Z).Magnitude <= config.radius
						and typeof(c.GetAttribute) == "function"
						and typeof(c.SetAttribute) == "function"
					then
						c:SetAttribute("VFRelayCaptures", (c:GetAttribute("VFRelayCaptures") or 0) + 1)
					end
				end
			end
			index += 1
			hold = 0
		end
		if expired or index > #config.relays then
			finishTime = if expired then nil else math.max(0, config.seconds - (deadline - now))
			if runner and runId and recordMatch then
				recordMatch(runner, runId, "SOLO RELAY", if expired then "Expired" else "Complete", 0, 0, index - 1)
			end
			runId = nil
			storage:SetAttribute("RelayResult", if expired then "TIME EXPIRED" else "ALL RELAYS ONLINE")
			if rotate then
				rotate("DeadHarbor")
			end
			index, deadline, hold = 0, now + 6, 0
		end
		publish()
	end)
end
