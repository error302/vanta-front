-- Run the Studio selector against isolated Lune instances. No Studio or network calls.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local build = luau.load(
	"return function(game,workspace,Instance,script,require)\n" .. fs.readFile("src/server/MainMap.luau") .. "\nend"
)()
local function add(parent, name, class)
	local obj = rb.Instance.new(class or "Folder")
	obj.Name = name
	obj.Parent = parent
	return obj
end

local function layout(folder)
	local map = add(folder, "VF_Training", "Model")
	map:SetAttribute("DEV_ONLY", true)
	map:SetAttribute("MapId", "DeadHarbor")
	add(folder, "DH_Static")
	local pad = add(folder, "SpawnLocation", "SpawnLocation")
	pad.Neutral, pad.Enabled, pad.Anchored = true, true, true
end

local function fixture(id, studio, running, universe)
	local world = add(nil, "Workspace")
	local terrain = add(world, "Terrain", "Terrain")
	add(terrain, "Clouds", "Clouds")
	local practice = add(world, "VF_Training", "Model")
	practice:SetAttribute("VFPreview", 1)
	add(world, "Baseplate", "Part")
	add(world, "SpawnLocation", "SpawnLocation")
	add(world, "VF_Foundry", "Model"):SetAttribute("DEV_ONLY", true)
	add(world, "Owner")
	local storage = add(nil, "ReplicatedStorage")
	add(add(storage, "shared"), "DeadHarbor")
	local art = add(storage, "VF_Cyber")
	add(art, "CyberZero")
	add(art, "CyberArc")
	local server = add(nil, "ServerStorage")
	local maps = add(server, "VF_Maps")
	maps:SetAttribute("PreviewMap", "DeadHarbor")
	add(maps, "DeadHarbor")
	local light = add(nil, "Lighting")
	add(light, "Atmosphere", "Atmosphere")
	add(light, "Sky", "Sky")
	local services = {
		ReplicatedStorage = storage,
		ServerStorage = server,
		StarterPlayer = { StarterPlayerScripts = { client = {} } },
		Lighting = light,
		RunService = {
			IsStudio = function()
				return studio
			end,
			IsRunning = function()
				return running
			end,
		},
	}
	local game = {
		PlaceId = id,
		GameId = universe,
		GetService = function(_, name)
			return services[name]
		end,
	}
	local run = build(game, world, rb.Instance, { Parent = { HarborLayout = "layout" } }, function(module)
		return if module == "layout" then layout else {}
	end)
	return run, world, storage, maps, light
end

local main = 85291622942077
for _, id in { main, 0 } do
	local run, world, storage, maps, light = fixture(id, true, true)
	if id == main then
		layout(maps.DeadHarbor)
	end
	local original = world.VF_Training
	run()
	assert(
		storage:GetAttribute("VFMainReady") == "DeadHarbor" and storage:GetAttribute("VFMap") == "DeadHarbor",
		"Harbor selection failed"
	)
	assert(
		world.VF_Training:GetAttribute("MapId") == "DeadHarbor" and world.DH_Static and world.SpawnLocation,
		"Missing harbor assets"
	)
	local parked = maps.Parent.VF_ParkedPractice
	assert(
		parked.VF_Training == original
			and parked.Atmosphere
			and parked.Clouds
			and parked.Baseplate
			and parked.VF_Foundry
			and parked.SpawnLocation,
		"Unparked assets"
	)
	assert(world.Owner and light.Sky, "Owner content was parked")
end
for _, scenario in { "default", "practice", "invalid", "missing", "unsafe", "foreign" } do
	local run, world, storage, maps = fixture(main, true, true)
	local original = world.VF_Training
	if scenario == "default" then
		maps:SetAttribute("PreviewMap", nil)
	elseif scenario == "practice" then
		maps:SetAttribute("PreviewMap", "TrainingFacility")
	elseif scenario == "invalid" then
		maps:SetAttribute("PreviewMap", "Other")
	elseif scenario == "missing" then
		storage.VF_Cyber.CyberArc:Destroy()
	elseif scenario == "unsafe" then
		layout(maps.DeadHarbor)
		add(maps.DeadHarbor.DH_Static, "Unexpected", "Script")
	else
		original:SetAttribute("VFPreview", nil)
	end
	run()
	assert(
		world.VF_Training == original and world.Baseplate and not maps.Parent:FindFirstChild("VF_ParkedPractice"),
		scenario
	)
	assert(
		storage:GetAttribute("VFMainReady") == "TrainingFacility"
			and storage:GetAttribute("VFMap") == "TrainingFacility",
		scenario
	)
end
for _, setup in { { main, false, true }, { main, true, false }, { 125122094923832, true, true } } do
	local run, world, storage = fixture(table.unpack(setup))
	run()
	assert(world.Baseplate and storage:GetAttribute("VFMap") == nil, "Unexpected map mutation")
	if setup[1] == main then
		assert(storage:GetAttribute("VFMainReady") == nil, "Unexpected map mutation")
	end
end
local run, world, storage = fixture(0, true, true)
storage:SetAttribute("VFMap", "DeadHarbor")
world.VF_Training:SetAttribute("MapId", "DeadHarbor")
run()
assert(world.Baseplate and storage:GetAttribute("VFMainReady") == "DeadHarbor", "Harbor selection failed")
for _, test in { { main, 10787650062, true }, { main, 1, false }, { 0, 10787650062, false } } do
	local launch, _, rs = fixture(test[1], false, true, test[2])
	launch()
	assert((rs:GetAttribute("VFMainReady") == "DeadHarbor") == test[3], "Live place and universe gate")
end
print("MainMap passed 12 selection, isolation and fallback cases plus 3 live identity checks")

local ready = luau.load("return function(game,task)\n" .. fs.readFile("src/client/MainMapReady.luau") .. "\nend")()
for _, first in { "VFMap", "VFMainReady" } do
	local rs = add(nil, "ReplicatedStorage")
	local count = 0
	local services = { ReplicatedStorage = rs, RunService = {
		IsStudio = function()
			return true
		end,
	} }
	local game = {
		GetService = function(_, name)
			return services[name]
		end,
	}
	assert(
		ready(game, {
			wait = function()
				count += 1
				assert(count <= 2, "Ready signal timed out")
				rs:SetAttribute(
					if count == 1 then first elseif first == "VFMap" then "VFMainReady" else "VFMap",
					"DeadHarbor"
				)
			end,
		}),
		"Module returned false"
	)
	assert(count == 2, "Ready signal arrived too early")
end
print("MainMapReady waited for both attributes in either replication order")
