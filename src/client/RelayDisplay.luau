--!strict
-- DEV_ONLY. Server progression, client countdown and direction to the current relay.
local storage = game:GetService("ReplicatedStorage")
local config = require(storage.shared.DeadHarbor)
local player = game.Players.LocalPlayer
local map = workspace:WaitForChild("VF_Training")
local gui = Instance.new("ScreenGui")
gui.Name = "VF_Relay"
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local amber = Color3.fromHex("FFC875")
local white = Color3.fromHex("F0F4F7")
local function line(y: number, size: number, color: Color3)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromOffset(185, size + 4)
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, y)
	t.TextSize = size
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.42
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	t.Parent = gui
	return t
end
local heading = line(6, 12, white)
local clock = line(22, 20, white)
local hint = line(47, 11, amber)
local progress = Instance.new("Frame")
progress.AnchorPoint = Vector2.new(0.5, 0)
progress.Position = UDim2.new(0.5, 0, 0, 66)
progress.BackgroundColor3 = amber
progress.BorderSizePixel = 0
progress.Parent = gui
local pads: { BasePart } = {}
for i = 1, #config.relays do
	pads[i] = map:WaitForChild("Relay" .. i) :: BasePart
end
local last = -1
local elapsed = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.1 then
		return
	end
	elapsed = 0
	gui.Enabled = player:GetAttribute("VFMenuOpen") ~= true
		and player:GetAttribute("VFDeployReady") == "DeadHarbor"
		and storage:GetAttribute("VFPvP") ~= true
	if not gui.Enabled then
		return
	end
	local stage = storage:GetAttribute("RelayIndex") or 1
	local percent = storage:GetAttribute("RelayHold") or 0
	local deadline = storage:GetAttribute("RelayDeadline") or 0
	local left = math.max(0, math.ceil(deadline - workspace:GetServerTimeNow()))
	local relay = config.relays[stage]
	local running = relay ~= nil and stage > 0
	if stage ~= last then
		last = stage
		for i, pad in pads do
			pad.Color = if i == stage
				then Color3.fromHex("A56B24")
				elseif i < stage then Color3.fromHex("256C65")
				else Color3.fromHex("334853")
		end
	end
	heading.Text = if relay then "RELAY   /   " .. relay.name else storage:GetAttribute("RelayResult") or ""
	clock.Text = if running then string.format("%02d:%02d", left // 60, left % 60) else "--:--"
	progress.Size = UDim2.fromOffset(if running then 1.3 * percent else 0, 2)
	if not relay then
		hint.Text = "NEXT RUN"
		return
	end
	local cam = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cam or not root then
		hint.Text = "REDEPLOYING"
		return
	end
	local delta = pads[stage].Position - root.Position
	local localDir = cam.CFrame:VectorToObjectSpace(delta)
	local dir = if math.abs(localDir.X) > math.abs(localDir.Z) * 0.35
		then (if localDir.X > 0 then "RIGHT" else "LEFT")
		elseif localDir.Z > 0 then "BEHIND"
		else "AHEAD"
	hint.Text = if percent > 0
		then string.format("LINKING   %d%%", percent)
		else string.format("%d / %d    %s   %d ST", stage, #config.relays, dir, math.round(delta.Magnitude))
end)
return true
