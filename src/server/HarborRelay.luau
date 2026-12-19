--!strict
-- DEV_ONLY. A local cooperative route test. No currency, persistence or client score messages.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local config = require(storage.shared.DeadHarbor)

return function(map: Instance)
	local index, hold, elapsed = 1, 0, 0
	local deadline = 0
	local function publish()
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
			if p:GetAttribute("VFDeployReady") == "DeadHarbor" then
				table.insert(deployed, p)
			end
		end
		-- A death preserves the running clock. Leaving the last slot resets the run.
		if #deployed == 0 then
			if deadline ~= 0 then
				index, deadline, hold = 1, 0, 0
				storage:SetAttribute("RelayResult", nil)
				publish()
			end
			return
		end
		if index == 0 then
			if now < deadline then
				return
			end
			for _, p in deployed do
				if p.Parent == players then
					task.spawn(function()
						p:LoadCharacterAsync()
					end)
				end
			end
			index, deadline = 1, 0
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
				end
				if offset.Y > 0 and offset.Y < 6 and Vector2.new(offset.X, offset.Z).Magnitude <= config.radius then
					occupied = true
				end
			end
		end
		if deadline == 0 then
			return
		end
		hold = if occupied then hold + step else 0
		local expired = now >= deadline
		if not expired and hold >= config.hold then
			index += 1
			hold = 0
		end
		if expired or index > #config.relays then
			storage:SetAttribute("RelayResult", if expired then "TIME EXPIRED" else "ALL RELAYS ONLINE")
			index, deadline, hold = 0, now + 6, 0
		end
		publish()
	end)
end
