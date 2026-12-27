-- The same authored cosmetic chain is used in the lobby and on the field.
local rb = require("@lune/roblox")
local src = require("@lune/fs").readFile("src/client/HarborKit.luau")
local load = require("@lune/luau").load
local dress = load(src, { environment = rb })()
local rig = load(require("@lune/fs").readFile("src/client/CyberRig.luau"), { environment = rb })()
local links = {}
for _, link in rig.links do
	links[link.name] = true
end
for _, id in { "op_nova", "op_echo", "op_kifaru", "op_ronin", "op_protocol09", "op_phantom", "op_wraith" } do
	local model = rb.Instance.new("Model")
	local parts, frames, bones = {}, {}, {}
	local head = dress(id, model, parts, frames, bones)
	assert(head.Name == "Head" and head.Parent == model, "missing head")
	assert(#parts == #frames and #parts == #bones and #parts <= 80, "cosmetic part budget")
	for i, part in parts do
		assert(links[bones[i]], "unknown rig part " .. bones[i])
		assert(not part.CanCollide and not part.CanTouch and not part.CanQuery and part.Anchored, part.Name)
		assert(frames[i].Position.Magnitude < 7 and part.Size.Magnitude < 3, part.Name)
	end
	if id == "op_nova" then
		assert(model:FindFirstChild("Visor") and model:FindFirstChild("Jacket"), "missing race kit")
	end
	print(id, #parts, "cosmetic pieces")
	model:Destroy()
end
