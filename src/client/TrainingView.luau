--!strict
-- DEV_ONLY consumer for M1-02. Native camera owns rotation and occlusion.
local player = game:GetService("Players").LocalPlayer
local Inputs = require(script.Parent:WaitForChild("Inputs"))
local first = false
local side = 1
local function apply()
	local character = player.Character
	local h = character and character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then
		return
	end
	h.CameraOffset = if first then Vector3.zero else Vector3.new(1.6 * side, 0.45, 0)
	player.CameraMode = if first then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	player.CameraMaxZoomDistance = if first then 0.5 else 9
	player.CameraMinZoomDistance = player.CameraMaxZoomDistance
	if Inputs.touch then
		Inputs.touch.update(first, side)
	end
end
local function spawnView(character: Model)
	if character:WaitForChild("Humanoid", 10) and player.Character == character then
		apply()
	end
end
player.CharacterAdded:Connect(spawnView)
if player.Character then
	task.spawn(spawnView, player.Character)
end
Inputs.changed:Connect(function(name: string, pressed: boolean)
	if not pressed then
		return
	end
	if name == "View" then
		first = not first
	elseif name == "Shoulder" and not first then
		side = -side
	else
		return
	end
	apply()
end)
return true
