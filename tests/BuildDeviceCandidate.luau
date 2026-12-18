-- DEV_ONLY offline packaging. Never modify the input files or upload to Roblox.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local args = require("@lune/process").args
local tag = args[1] or "test"
assert(tag:match("^[%w_-]+$"), "Use an alphanumeric build tag")
assert(args[2] == nil or args[2] == "studio", "Optional second argument must be studio")
local studioOnly = args[2] == "studio"
local base = roblox.deserializePlace(fs.readFile("places/" .. (if studioOnly then tag else "M1-05-I") .. ".rbxl"))
local original = roblox.deserializePlace(fs.readFile("places/M1-05-H-recovery-candidate.rbxl"))
local output = (if studioOnly then "places/Vanta-Studio-" else "places/Vanta-S22-private-") .. tag .. ".rbxl"
local function copy(source, destination)
	assert(not destination:FindFirstChild(source.Name), "Duplicate " .. source.Name)
	for _, x in source:GetDescendants() do
		assert(not x:IsA("LuaSourceContainer"), "Unexpected code in art")
	end
	assert(not source:IsA("LuaSourceContainer"), "Unexpected script")
	source:Clone().Parent = destination
end
local world = base:GetService("Workspace")
for _, name in { "Baseplate", "SpawnLocation", "VF_Foundry", "VF_Training" } do
	copy(original.Workspace[name], world)
end
copy(original.ReplicatedStorage.VF_Cyber, base.ReplicatedStorage)
local light = base:GetService("Lighting")
for _, effect in original.Lighting:GetChildren() do
	copy(effect, light)
end
local server = base.ServerScriptService.server
local client = base.StarterPlayer.StarterPlayerScripts.client
local timing = roblox.Instance.new("LocalScript")
timing.Name = "DeviceTiming"
timing.Source = fs.readFile("tests/DeviceTiming.client.luau")
timing.Parent = client
if studioOnly then
	assert(not fs.isFile(output), "Existing Studio candidate preserved. Supply a new tag.")
	assert(
		#world.VF_Training:GetChildren() == 126 and #world.VF_Foundry:GetChildren() == 327,
		"Incomplete Studio training environment"
	)
	for _, x in base:GetDescendants() do
		if x:IsA("LuaSourceContainer") then
			luau.load(x.Source)
		end
	end
	fs.writeFile(output, roblox.serializePlace(base))
	print("Local Studio build with original access guards", output)
	return
end
-- An isolated user-owned test experience only. Never enable this in the main universe.
local gate = [=[
local studio = game:GetService("RunService"):IsStudio()
local privateTest = game.GameId > 0 and game.PlaceId > 0 and game.GameId ~= 10787650062
	and game.PlaceId ~= 85291622942077 and game.CreatorType == Enum.CreatorType.User and game.CreatorId > 0
]=]
local admission = [=[
if not studio then
	local players = game:GetService("Players")
	local function check(p)
		if not privateTest or p.UserId ~= game.CreatorId then
			p:Kick("Private owner test only")
		end
	end
	players.PlayerAdded:Connect(check)
	for _, p in players:GetPlayers() do check(p) end
	if not privateTest then return end
end
]=]
local function adapt(scriptObject, extra)
	local source, n =
		scriptObject.Source:gsub('game:GetService%("RunService"%):IsStudio%(%)', "(studio or privateTest)")
	assert(n == 1, "Unexpected training gate in " .. scriptObject.Name)
	scriptObject.Source = "--!strict\n-- DEV_ONLY isolated device test\n"
		.. gate
		.. extra
		.. source:gsub("^%-%-!strict", "")
end
adapt(server.Main, admission)
adapt(server.TrainingService, "")
adapt(
	client.Boot,
	"if not studio and (not privateTest or game.Players.LocalPlayer.UserId ~= game.CreatorId) then return end\n"
)
local data = roblox.serializePlace(base)
local check = roblox.deserializePlace(data)
local scripts, meshes = 0, 0
for _, x in check:GetDescendants() do
	assert(x.Name ~= "VF05D" and x.Name ~= "VF_CyberInspection", "Test fixture leaked")
	if x:IsA("LuaSourceContainer") then
		luau.load(x.Source)
		scripts += 1
	elseif x:IsA("MeshPart") then
		assert(#x.MeshId > 0 and #x.TextureID > 0, "Missing art reference")
		meshes += 1
	end
end
assert(scripts == 36 and meshes == 16, "Missing scripts or artwork")
assert(
	check.Workspace.VF_Training:GetAttribute("DEV_ONLY") and check.Workspace.VF_Training:GetAttribute("VFPreview") == 1,
	"Not a training map"
)
assert(
	#check.Workspace.VF_Training:GetChildren() == 126 and #check.Workspace.VF_Foundry:GetChildren() == 327,
	"Incomplete environment"
)
assert(check.ServerScriptService.server.Main.Source:find(admission, 1, true), "Admission check missing")
-- Test the actual generated prefix with a simulated owner and a second joining account.
local simulate = luau.load("return function(game, Enum)\n" .. gate .. admission .. "return true end")()
for _, scenario in
	{
		{ 1, 1, "User", true },
		{ 1, 1, "Group", false },
		{ 10787650062, 1, "User", false },
		{ 1, 85291622942077, "User", false },
		{ 0, 0, "User", false },
	}
do
	local kicked = {}
	local function user(id)
		return {
			UserId = id,
			Kick = function()
				kicked[id] = true
			end,
		}
	end
	local join
	local services = {
		RunService = {
			IsStudio = function()
				return false
			end,
		},
		Players = {
			PlayerAdded = {
				Connect = function(_, fn)
					join = fn
				end,
			},
			GetPlayers = function()
				return { user(1) }
			end,
		},
	}
	local allowed = simulate({
		GetService = function(_, name)
			return services[name]
		end,
		GameId = scenario[1],
		PlaceId = scenario[2],
		CreatorType = scenario[3],
		CreatorId = 1,
	}, { CreatorType = { User = "User" } })
	join(user(2))
	assert((allowed == true) == scenario[4] and (not kicked[1]) == scenario[4] and kicked[2], "Test access mismatch")
end
assert(not fs.isFile(output), "Existing candidate preserved. Supply a new build tag.")
fs.writeFile(output, data)
print("Local device candidate verified", output, scripts, meshes, #data)
