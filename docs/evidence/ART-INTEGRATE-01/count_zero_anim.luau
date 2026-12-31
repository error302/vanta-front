--!strict
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("places/ART-INTEGRATE-01-review.rbxl"))
local zero = place.ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY.HumanZero
local counts = {
	Animation = 0,
	AnimationController = 0,
	Animator = 0,
	KeyframeSequence = 0,
	Bone = 0,
	Motor6D = 0,
	MeshPart = 0,
}
for _, item in zero:GetDescendants() do
	if counts[item.ClassName] ~= nil then
		counts[item.ClassName] += 1
	end
	if item:IsA("Animation") then
		print("ANIM " .. item.Name .. " " .. tostring(item.AnimationId))
	end
end
for name, value in counts do
	print(name .. "=" .. tostring(value))
end
local controller = zero:FindFirstChildWhichIsA("AnimationController", true)
print("CONTROLLER=" .. tostring(controller and controller:GetFullName()))
if controller then
	for _, child in controller:GetChildren() do
		print("CONTROLLER_CHILD " .. child.ClassName .. " " .. child.Name)
	end
end
