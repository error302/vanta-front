--!strict
-- One layout for the main Studio preview and offline geometry checks.
return function(world: Instance, dh: any, client: Instance)
	assert(not world:FindFirstChild("VF_Training"), "Choose an empty harbor container")
	local map = Instance.new("Model")
	-- Preserve the existing session's collision root for mantle and ray filters.
	map.Name = "VF_Training"
	map:SetAttribute("MapId", "DeadHarbor")
	map:SetAttribute("DEV_ONLY", true)
	map.Parent = world
	local v, rgb = Vector3.new, Color3.fromHex
	local metal = Enum.Material.Metal
	local function block(name, x, y, z, w, h, d, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = v(w, h, d)
		p.CFrame = CFrame.new(x, y, z)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, true, true, false
		p.Color = rgb(color)
		p.Material = metal
		p.Parent = map
		return p
	end
	local deck = block("Deck", 0, -1.5, 0, dh.width, 3, dh.depth, "37424A")
	deck.Material = Enum.Material.Asphalt
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = v(3, 0.2, 3)
	spawn.CFrame = CFrame.new(dh.spawn[1], -0.1, dh.spawn[2])
	spawn.Anchored, spawn.Neutral, spawn.Enabled = true, true, true
	spawn.Transparency, spawn.Duration = 1, 0
	spawn.Parent = world
	for _, side in { -1, 1 } do
		block("Quay", 100 * side, 1.65, 0, 1, 3.3, 170, "293641")
		block("Quay", 0, 1.65, 85 * side, 200, 3.3, 1, "293641")
		-- Continuous out-of-play boundary above the cu
		for _, axis in { 1, 2 } do
			local p = if axis == 1
				then block("Fence", 100 * side, 13, 0, 1, 21, 170, "293641")
				else block("Fence", 0, 13, 85 * side, 200, 21, 1, "293641")
			p.Transparency = 1
			p.CollisionGroup = "Default"
		end
	end
	local palette = { "294562", "74392C", "2F5046", "7C6744" }
	for i, a in dh.cargo do
		local h = a[5] * 11
		local p = block("Cargo", a[1], h / 2, a[2], a[3], h, a[4], palette[a[6]])
		p:SetAttribute("Serial", i)
	end
	for _, a in dh.crates do
		block("Landing", a[1], 1.75, a[2], 5, 3.5, 4.5, "594938").Material = Enum.Material.WoodPlanks
	end
	for _, bay in { { 0, -55, 57, 26 }, { 0, 0, 26, 18 }, { -74, 0, 24, 32 }, { 77, 68, 20, 17 } } do
		local x, z, w, d = table.unpack(bay)
		block("Roof", x, 14, z, w, 0.65, d, "34444A")
		for _, s in { -1, 1 } do
			for _, t in { -1, 1 } do
				block("Column", x + s * (w / 2 - 1), 7, z + t * (d / 2 - 1), 1, 14, 1, "AF7332")
			end
		end
	end
	for i, relay in dh.relays do
		local p = block("Relay" .. i, relay.x, 0.012, relay.z, 8, 0.02, 8, "334853")
		p.CanCollide, p.CanQuery = false, false
		p.Material = Enum.Material.DiamondPlate
	end
	-- Build the actual static scenery into the local file so Edit opens on the quay.
	-- The same pure builders also support live previews without a baked scene.
	local art = Instance.new("Folder")
	art.Name = "DH_Static"
	art.Parent = world
	local function dress(name: string, parent: Instance)
		local module = client:FindFirstChild(name)
		assert(module and module:IsA("ModuleScript"), "Missing harbor dressing " .. name)
		require(module)(parent, map)
	end
	local wharf = Instance.new("Model")
	wharf.Name = "Wharf"
	wharf.Parent = art
	dress("HarborHorizon", wharf)
	for _, p in wharf:GetChildren() do
		p.CFrame = CFrame.new(52, 0, 0) * p.CFrame
	end
	dress("HarborFreight", art)
	dress("HarborApron", art)
	local details = 0
	for _, p in art:GetDescendants() do
		if p:IsA("BasePart") then
			assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery, p.Name)
			details += 1
		end
	end
	assert(details > 900, "Expected baked harbor detail budget")
	return map, details
end
