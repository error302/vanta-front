--!strict
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("places/RECOVERY-02-review.rbxl"))
local zero = place.ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY.HumanZero
print("ANIMS")
for _, item in zero:GetDescendants() do
	if item:IsA("Animation") or item:IsA("KeyframeSequence") or item:IsA("AnimationController") or item:IsA("Animator") then
		print(item.ClassName .. " " .. item:GetFullName())
	end
end
print("BONES")
for _, item in zero:GetDescendants() do
	if item:IsA("Bone") then
		local bone = item :: Bone
		print(bone.Name .. " parent=" .. bone.Parent.Name .. " cf=" .. tostring(bone.CFrame))
	end
end
