--!strict
-- DEV_ONLY. Run before session modules cache VFMap. Only the Play copy changes.
-- One runtime map is active per server session: the map named by
-- ServerStorage.VF_Maps PreviewMap (Dead Harbor by default). The other playable
-- map stays staged in ServerStorage so the lobby can list it honestly; changing
-- the runtime map needs a Play restart because TrainingSession and the client
-- presentation modules read VFMap when they load.
local function prepare(maps: Instance, storage: ReplicatedStorage)
	local art = storage:FindFirstChild("VF_Cyber")
	assert(art and art:FindFirstChild("CyberZero") and art:FindFirstChild("CyberArc"), "Missing VF_Cyber rig or ARC-7")
	local folder = maps:FindFirstChild("DeadHarbor")
	assert(folder and folder:IsA("Folder"), "Missing DeadHarbor folder")
	if #folder:GetChildren() == 0 then
		require(script.Parent.HarborLayout)(
			folder,
			require(storage.shared.DeadHarbor),
			game:GetService("StarterPlayer").StarterPlayerScripts.client
		)
	end
	local map = folder:FindFirstChild("VF_Training")
	local scenery = folder:FindFirstChild("DH_Static")
	local spawnPad = folder:FindFirstChild("SpawnLocation")
	assert(
		map and map:IsA("Model") and map:GetAttribute("MapId") == "DeadHarbor" and map:GetAttribute("DEV_ONLY") == true,
		"Invalid harbor root"
	)
	assert(
		scenery and scenery:IsA("Folder") and not workspace:FindFirstChild("DH_Static"),
		"Missing or duplicate harbor art"
	)
	assert(
		spawnPad and spawnPad:IsA("SpawnLocation") and spawnPad.Enabled and spawnPad.Neutral and spawnPad.Anchored,
		"Invalid harbor spawn"
	)
	for _, item in folder:GetDescendants() do
		assert(not item:IsA("LuaSourceContainer"), "Harbor assets must be inert")
	end
end

local function activate(maps: Instance, server: ServerStorage)
	local folder = maps:FindFirstChild("DeadHarbor")
	assert(folder and folder:IsA("Folder"), "Missing DeadHarbor folder")
	local map = folder:FindFirstChild("VF_Training")
	local scenery = folder:FindFirstChild("DH_Static")
	local spawnPad = folder:FindFirstChild("SpawnLocation")
	assert(map and map:IsA("Model") and scenery and scenery:IsA("Folder"), "Harbor assets were not prepared")
	assert(spawnPad and spawnPad:IsA("SpawnLocation"), "Harbor spawn was not prepared")

	-- Validate all conflicting names before moving any authored objects.
	local parked: { Instance } = {}
	for _, item in workspace:GetChildren() do
		if item.Name == "VF_Training" then
			assert(item:IsA("Model") and item:GetAttribute("VFPreview") == 1, "Unknown training model")
		elseif item.Name == "VF_Foundry" or item.Name == "VF_MovementLab" then
			assert(item:IsA("Model") and item:GetAttribute("DEV_ONLY") == true, "Unknown practice set")
		elseif item.Name == "SpawnLocation" then
			assert(item:IsA("SpawnLocation"), "Unexpected practice spawn")
		elseif item.Name ~= "Baseplate" or not item:IsA("BasePart") then
			continue
		end
		table.insert(parked, item)
	end
	for _, item in game:GetService("Lighting"):GetChildren() do
		if item:IsA("Atmosphere") or item:IsA("BloomEffect") or item:IsA("ColorCorrectionEffect") then
			table.insert(parked, item)
		end
	end
	for _, item in assert(workspace:FindFirstChildOfClass("Terrain")):GetChildren() do
		if item:IsA("Clouds") then
			table.insert(parked, item)
		end
	end
	local holder = Instance.new("Folder")
	holder.Name = "VF_ParkedPractice"
	holder.Parent = server
	for _, item in parked do
		item.Parent = holder
	end
	map.Parent = workspace
	scenery.Parent = workspace
	spawnPad.Parent = workspace
end

return function()
	local run = game:GetService("RunService")
	if not run:IsStudio() or not run:IsRunning() then
		return
	end
	local storage = game:GetService("ReplicatedStorage")
	local server = game:GetService("ServerStorage")
	local maps = server:FindFirstChild("VF_Maps")
	local existing = workspace:FindFirstChild("VF_Training")
	local baked = game.PlaceId == 0
		and existing
		and existing:GetAttribute("MapId") == "DeadHarbor"
		and storage:GetAttribute("VFMap") == "DeadHarbor"
	if not baked and (game.PlaceId == 85291622942077 or (game.PlaceId == 0 and maps)) then
		local choice = "TrainingFacility"
		local staged = { "TrainingFacility" }
		if maps then
			local prepared, message = pcall(prepare, maps, storage)
			if prepared then
				table.insert(staged, "DeadHarbor")
			else
				warn("[DEV_ONLY] Dead Harbor is not staged", message)
			end
			if prepared and maps:GetAttribute("PreviewMap") == "DeadHarbor" then
				local activated, activateMessage = pcall(activate, maps, server)
				if activated then
					choice = "DeadHarbor"
				else
					warn("[DEV_ONLY] Using practice after harbor preflight failed", activateMessage)
				end
			end
		end
		storage:SetAttribute("VFMapPool", table.concat(staged, ","))
		storage:SetAttribute("VFMap", choice)
	end
	storage:SetAttribute("VFMainReady", storage:GetAttribute("VFMap") or "TrainingFacility")
end
