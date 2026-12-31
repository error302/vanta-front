--!strict
-- Practice physics stay persistent. Avoid replicating the separate decorative
-- clone to a harbor-only server. Treat any unfamiliar parked art as essential.
local function bindCladding(arena: Model, art: Model): (() -> ())?
	local panels = art:GetDescendants()
	for _, panel in panels do
		if
			not panel:IsA("Part")
			or panel.Name ~= "Cladding"
			or not panel.Anchored
			or panel.CanCollide
			or panel.CanQuery
			or panel.CanTouch
		then
			return nil
		end
	end
	for _, panel in panels do
		if panel:IsA("Part") then
			-- Parked clones can predate Foundry.build's trim shadow budget.
			local size = panel.Size
			if panel.Material == Enum.Material.Neon or math.min(size.X, size.Y, size.Z) < 0.25 then
				panel.CastShadow = false
			end
		end
	end
	local players = game:GetService("Players")
	local watchers: { [Player]: RBXScriptConnection } = {}
	local stopped = false
	local pending = false
	local function occupied(): boolean
		for player in watchers do
			if player:GetAttribute("VFDeployReady") == "TrainingFacility" then
				return true
			end
		end
		return false
	end
	local function refresh()
		if stopped then
			return
		end
		if occupied() then
			if not art.Parent then
				art.Parent = arena
			end
		elseif art.Parent and not pending then
			-- A quick lobby round trip should not retransmit the whole set.
			pending = true
			task.delay(10, function()
				pending = false
				if not stopped and not occupied() then
					art.Parent = nil
				end
			end)
		end
	end
	local function watch(player: Player)
		if not stopped and not watchers[player] then
			watchers[player] = player:GetAttributeChangedSignal("VFDeployReady"):Connect(refresh)
			refresh()
		end
	end
	art.Parent = nil
	local added = players.PlayerAdded:Connect(watch)
	local removing = players.PlayerRemoving:Connect(function(player)
		if watchers[player] then
			watchers[player]:Disconnect()
			watchers[player] = nil
			refresh()
		end
	end)
	for _, player in players:GetPlayers() do
		watch(player)
	end
	return function()
		stopped = true
		added:Disconnect()
		removing:Disconnect()
		for _, watcher in watchers do
			watcher:Disconnect()
		end
		table.clear(watchers)
		art:Destroy()
	end
end

-- Build an inert Play-only copy. Keep the original Studio models parked unmodified.
return function(parked: Instance?, training: any, foundry: () -> Model, lab: () -> Model)
	local origin = Vector3.new(1024, 0, 0)
	local arena = Instance.new("Model")
	arena.Name = "VF_Practice"
	arena:SetAttribute("Origin", origin)
	arena:SetAttribute("DEV_ONLY", true)
	arena.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local function mount(name: string, build: () -> Model)
		local source = parked and parked:FindFirstChild(name)
		local model = if source and source:IsA("Model") and source.Archivable then source:Clone() else build()
		model.Parent = arena
		return model
	end
	local course = mount("VF_Training", function()
		return training.build(true)
	end)
	local art = mount("VF_Foundry", foundry)
	require(script.Parent.FoundryBay)(course, art)
	mount("VF_MovementLab", lab)
	local pad = Instance.new("SpawnLocation")
	pad.Name = "SpawnLocation"
	pad.Anchored = true
	pad.Enabled = false
	pad.Position = Vector3.new(0, 0.5, 0)
	pad.Size = Vector3.new(12, 1, 12)
	pad.Transparency = 1
	pad.Parent = arena
	for _, item in arena:GetDescendants() do
		assert(not item:IsA("LuaSourceContainer"), "Practice models must be inert")
		if item:IsA("SpawnLocation") then
			item.Enabled = false
		end
		if item:IsA("BasePart") then
			assert(item.Anchored, "Unexpected loose practice part")
			item.CFrame += origin
		end
	end
	return arena, function()
		return bindCladding(arena, art)
	end
end
