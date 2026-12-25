-- Offline only. Exercise the packaged backdrop with Lune's Roblox datatypes.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local tag = assert(require("@lune/process").args[1], "Supply the local build tag")
assert(tag:match("^[%w_-]+$"))
local place = roblox.deserializePlace(fs.readFile("places/Vanta-Studio-" .. tag .. ".rbxl"))
local starter = place.StarterPlayer.StarterPlayerScripts
assert(not starter:FindFirstChild("VF_ReviewH"), "Preserve the Studio starter contents")
local function clean(s)
	return (s:gsub("\r", ""):gsub("%s+$", ""))
end
local modules = {
	"TrainingView",
	"HarborWeather",
	"HarborBackdrop",
	"Pulse",
	"FieldHUD",
	"TrialDisplay",
	"PracticeBot",
	"CyberView",
	"CyberRig",
	"ZeroGear",
	"HarborCargo",
	"HarborDeck",
}
for _, name in modules do
	local side = if name == "PracticeBot" then "server" else "client"
	local parent = if side == "server" then place.ServerScriptService else starter
	assert(clean(parent[side][name].Source) == clean(fs.readFile("src/" .. side .. "/" .. name .. ".luau")), name)
end
-- Lune has no live renderer or Destroying signal. Exercise geometry in an empty workspace.
roblox.implementProperty("Model", "Destroying", function()
	return { Connect = function() end }
end)
local scene = roblox.Instance.new("Folder")
local create = luau.load(
	"return function(Vector3,Color3,CFrame,Enum,Instance,workspace)\n"
		.. starter.client.HarborBackdrop.Source
		.. "\nend"
)()(roblox.Vector3, roblox.Color3, roblox.CFrame, roblox.Enum, roblox.Instance, scene)
create(scene)
local berth = scene.VF_FreightBerth
for _, name in { "Crown", "Hull", "Wheelhouse", "Container", "Flood" } do
	assert(berth:FindFirstChild(name), name)
end
local parts = berth:GetChildren()
for _, part in parts do
	assert(part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch, part.Name)
	assert(not part.CastShadow and math.min(part.Size.X, part.Size.Y, part.Size.Z) > 0, part.Name)
end
print(#modules, "modules match checkout. No review probe. Inert backdrop parts:", #parts)
