--!strict
-- Presentation only. Restore the native view before controls sample it again.
local gui = game:GetService("GuiService")
local input = game:GetService("UserInputService")
local player = game.Players.LocalPlayer
local drop = {}
local start: number? = nil
local native: CFrame? = nil
local presented: CFrame? = nil

function drop.restore(cam: Camera?)
	if cam and native and presented then
		local moved = (cam.CFrame.Position - presented.Position).Magnitude
		local turned = math.max(
			(cam.CFrame.LookVector - presented.LookVector).Magnitude,
			(cam.CFrame.UpVector - presented.UpVector).Magnitude
		)
		if moved < 1.5 and turned < 0.35 then
			cam.CFrame = native
		end
	end
	native, presented = nil, nil
end

local function cancel()
	start = nil
end
input.InputBegan:Connect(cancel)
input.InputChanged:Connect(function(event)
	if not start then
		return
	end
	if
		(event.UserInputType == Enum.UserInputType.MouseMovement and event.Delta.Magnitude > 1)
		or (event.KeyCode == Enum.KeyCode.Thumbstick2 and event.Position.Magnitude > 0.2)
		or event.UserInputType == Enum.UserInputType.Touch
	then
		cancel()
	end
end)
player:GetAttributeChangedSignal("VFMenuOpen"):Connect(cancel)

function drop.step(cam: Camera, h: Humanoid, fresh: boolean, engaged: boolean): boolean
	if fresh then
		start = os.clock()
	end
	if not start then
		return false
	end
	local age = os.clock() - start
	if
		age >= 0.88
		or engaged
		or h.MoveDirection.Magnitude > 0.05
		or h.Health < h.MaxHealth
		or cam.CameraType ~= Enum.CameraType.Custom
		or gui.ReducedMotionEnabled
		or player:GetAttribute("VFReducedMotion")
		or player:GetAttribute("VFOut")
		or player:GetAttribute("VFDeployReady") ~= "DeadHarbor"
		or game.ReplicatedStorage:GetAttribute("VFPvP") ~= false
	then
		cancel()
		return false
	end
	local t = age / 0.88
	local weight = 1 - t * t * (3 - 2 * t)
	local base = cam.CFrame
	local height = 64 * weight * weight
	local frame = (base + Vector3.yAxis * height) * CFrame.Angles(-1.04 * weight, 0, 0)
	native, presented = base, frame
	cam.CFrame = frame
	return height > 0.45
end
return drop
