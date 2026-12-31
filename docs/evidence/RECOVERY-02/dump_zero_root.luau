--!strict
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("places/RECOVERY-01-review.rbxl"))
local zero = place.ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY.HumanZero
local root = zero:FindFirstChild("RootPart", true)
print("PRIMARY=" .. tostring(zero.PrimaryPart))
if root and root:IsA("BasePart") then
	print("ROOT size=" .. tostring(root.Size) .. " trans=" .. tostring(root.Transparency) .. " cf=" .. tostring(root.CFrame) .. " anchored=" .. tostring(root.Anchored))
end
for _, item in zero:GetDescendants() do
	if item:IsA("Motor6D") then
		local motor = item :: Motor6D
		print("MOTOR " .. item.Name .. " P0=" .. tostring(motor.Part0) .. " P1=" .. tostring(motor.Part1) .. " C0=" .. tostring(motor.C0) .. " C1=" .. tostring(motor.C1))
	elseif item:IsA("MeshPart") then
		print("MESH " .. item.Name .. " size=" .. tostring(item.Size) .. " cf=" .. tostring(item.CFrame) .. " trans=" .. tostring(item.Transparency))
	end
end
local harbor = place.ReplicatedStorage.VF_CuratedHarborAssets_DEV_ONLY.CuratedHarborLobby
local plane = harbor:FindFirstChild("Plane", true)
if plane and plane:IsA("BasePart") then
	print("PLANE cf=" .. tostring(plane.CFrame) .. " size=" .. tostring(plane.Size))
end
