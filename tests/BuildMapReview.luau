-- Generates a standalone local gallery from an already baked Harbor build.
-- Nothing in this file ships through default.project.json.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local tag = assert(require("@lune/process").args[1], "Pass a fresh baked build tag")
assert(tag:match("^[%w_-]+$"))
local target = "places/MapReview-" .. tag .. ".rbxl"
assert(not fs.isFile(target), "Use a fresh tag")
local place = rb.deserializePlace(fs.readFile("places/DeadHarbor-" .. tag .. ".rbxl"))
local client = place.StarterPlayer.StarterPlayerScripts.client
for _, s in place:GetDescendants() do
	if s:IsA("Script") or s:IsA("LocalScript") then
		s.Disabled = true
	end
end
local server = rb.Instance.new("Script")
server.Name = "GalleryOnly"
server.Source = "game.Players.CharacterAutoLoads=false"
server.Parent = place.ServerScriptService
place.ServerScriptService.server.MatchArena:Clone().Parent = client
local gallery = rb.Instance.new("LocalScript")
gallery.Name = "Review"
gallery.Source = fs.readFile("tests/MapReview.client.luau")
require("@lune/luau").load(gallery.Source)
gallery.Parent = client
fs.writeFile(target, rb.serializePlace(place))
print(target)
