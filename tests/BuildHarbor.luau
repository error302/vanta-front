-- DEV_ONLY. Build an isolated Studio place with its own spawn and physical cover.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local dh = require("../src/shared/DeadHarbor")
local tag = assert(require("@lune/process").args[1], "Supply a fresh build tag")
assert(tag:match("^[%w_-]+$"), "Tag must be alphanumeric")
local out = "places/DeadHarbor-" .. tag .. ".rbxl"
assert(not fs.isFile(out), "Use a new local tag")
local place = rb.deserializePlace(fs.readFile("places/" .. tag .. ".rbxl"))
local source = rb.deserializePlace(fs.readFile("places/M1-05-H-recovery-candidate.rbxl"))
local storage = place.ReplicatedStorage
source.ReplicatedStorage.VF_Cyber:Clone().Parent = storage
storage:SetAttribute("VFMap", "DeadHarbor")
storage:SetAttribute("VFTestGear", true)
local world = place:GetService("Workspace")
local v, rgb = rb.Vector3.new, rb.Color3.fromHex
-- ZERO supplies the uniform. Skip loading avatar cosmetics hidden by the rig.
place.StarterPlayer.LoadCharacterAppearance = false
local client = place.StarterPlayer.StarterPlayerScripts.client
local function loadModule(module)
	local factory = luau.load(
		"return function(Vector3,Color3,CFrame,Enum,Instance,UDim2,NumberSequence,NumberSequenceKeypoint,require)\n"
			.. module.Source
			.. "\nend"
	)()
	return factory(
		rb.Vector3,
		rb.Color3,
		rb.CFrame,
		rb.Enum,
		rb.Instance,
		rb.UDim2,
		rb.NumberSequence,
		rb.NumberSequenceKeypoint,
		loadModule
	)
end
local map, details = loadModule(place.ServerScriptService.server.HarborLayout)(world, dh, client)
local camera = rb.Instance.new("Camera")
camera.Name = "Camera"
camera.CFrame = rb.CFrame.lookAt(v(55, 6, 74), v(55, 6, 0))
camera.Focus = rb.CFrame.new(55, 6, 55)
camera.Parent = world
world.CurrentCamera = camera
local lighting = place:GetService("Lighting")
-- Avoid the obsolete Compatibility migration dialog on local playtests.
lighting.Technology = rb.Enum.Technology.Voxel
lighting.TimeOfDay = "18:40:00"
lighting.Ambient = rgb("586576")
lighting.OutdoorAmbient = rgb("8392A2")
print("Baked inert details", details)
for _, item in place:GetDescendants() do
	if item:IsA("TextLabel") and item:IsDescendantOf(map) then
		item.FontFace = rb.Font.new("rbxasset://fonts/families/Inconsolata.json")
	end
	if item:IsA("LuaSourceContainer") then
		luau.load(item.Source)
	end
end
fs.writeFile(out, rb.serializePlace(place))
print("Studio only", out, #map:GetChildren(), "map objects")
