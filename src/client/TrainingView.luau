--!strict
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local Inputs = require(script.Parent:WaitForChild("Inputs"))
local Pulse = require(script.Parent:WaitForChild("Pulse"))
local request = storage:WaitForChild("VF_Request") :: RemoteEvent
local response = storage:WaitForChild("VF_Response") :: RemoteEvent
response.OnClientEvent:Connect(Pulse.response)
require(script.Parent:WaitForChild("TrainingPose"))
local first = false
local side = 1
local body: Humanoid? = nil
local function apply()
	player.CameraMode = if first then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	player.CameraMaxZoomDistance = if first then 0.5 else 9
	player.CameraMinZoomDistance = player.CameraMaxZoomDistance
	if Inputs.touch then
		Inputs.touch.update(first, side)
	end
end
local function spawnView(character: Model)
	local h = character:WaitForChild("Humanoid", 10)
	if h and h:IsA("Humanoid") and player.Character == character then
		body = h
		apply()
	end
end
player.CharacterAdded:Connect(spawnView)
player.CharacterRemoving:Connect(function()
	body = nil
end)
if player.Character then
	task.spawn(spawnView, player.Character)
end
Inputs.changed:Connect(function(name: string, pressed: boolean)
	if name == "Stow" and pressed and body then
		request:FireServer("Stow", not body:GetAttribute("VFStowed"))
	elseif name == "Sprint" or name == "Crouch" or name == "Aim" then
		request:FireServer(name, pressed)
	elseif pressed and name == "Pulse" and body and not body:GetAttribute("VFStowed") then
		Pulse.pulse(request)
	elseif pressed and name == "View" then
		first = not first
		apply()
	elseif pressed and name == "Shoulder" and not first then
		side = -side
		apply()
	end
end)
-- Native controls supply a normalized direction, with brief momentum only while sliding.
local direction = Vector3.zero
run:BindToRenderStep("VF_SlideSteer", Enum.RenderPriority.Input.Value + 1, function(dt)
	local h = body
	if not h or not Inputs.enabled() then
		direction = Vector3.zero
		return
	end
	local desired = h.MoveDirection
	if
		h:GetAttribute("VFMode") == "Slide"
		and Inputs.isHeld("Crouch")
		and desired.Magnitude > 0.01
		and direction.Magnitude > 0.01
		and not h.Jump
	then
		local steer = direction:Lerp(desired, 1 - math.exp(-dt * 9))
		direction = if steer.Magnitude > 0.01 then steer else desired
		h:Move(direction, false)
	else
		direction = desired
	end
end)
local params = RaycastParams.new()
run:BindToRenderStep("VF_TrainingView", Enum.RenderPriority.Camera.Value - 1, function(dt)
	local cam = workspace.CurrentCamera
	local h = body
	local visible = h ~= nil and h.Health > 0
	Pulse.gui.Enabled = visible
	if not visible then
		Pulse.hideHands()
		Pulse.model.Parent = nil
		return
	end
	if not cam or not h then
		return
	end
	local mode = h:GetAttribute("VFMode") or "Idle"
	local low = if mode == "Slide" then 1.35 elseif mode == "Crouch" then 1 else 0
	local stowed = h:GetAttribute("VFStowed") == true
	if Inputs.touch then
		Inputs.touch.Stow.Text = if stowed then "EQUIP" else "FISTS"
		Inputs.touch.Pulse.Visible = not stowed
		Inputs.touch.Aim.Visible = not stowed
	end
	local focus = Inputs.isHeld("Aim") and not stowed
	local reduced = player:GetAttribute("VFReducedMotion") == true
	local blend = 1 - math.exp(-dt * 15)
	local target = if first then 80 else 75
	if mode == "Sprint" and not reduced then
		target += 5
	end
	if focus then
		target -= 8
	end
	cam.FieldOfView += (target - cam.FieldOfView) * blend
	local offset =
		Vector3.new(if first then 0 else side * (if focus then 1.15 else 1.6), (if first then 0 else 0.45) - low, 0)
	local nextOffset = h.CameraOffset:Lerp(offset, if reduced then 1 else blend)
	local root = h.RootPart
	if root and h.Parent and nextOffset.Magnitude > 0.05 then
		params.FilterDescendantsInstances = { h.Parent }
		local dir = root.CFrame:VectorToWorldSpace(nextOffset)
		local wall = workspace:Raycast(root.Position + Vector3.yAxis * 1.5, dir, params)
		if wall then
			nextOffset = nextOffset.Unit * math.max(0, wall.Distance - 0.3)
		end
	end
	h.CameraOffset = nextOffset
end)
run:BindToRenderStep("VF_TrainingPulse", Enum.RenderPriority.Camera.Value + 1, function()
	local cam = workspace.CurrentCamera
	local h = body
	if cam and h and h.Health > 0 then
		Pulse.render(cam, h, first, side, h:GetAttribute("VFMode") or "Idle", Inputs.isHeld("Aim"))
	end
end)
return true
