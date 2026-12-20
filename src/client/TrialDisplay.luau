--!strict
local player = game:GetService("Players").LocalPlayer
local v = Vector3.new
local teal = Color3.fromHex("52F3DA")
local gold = Color3.fromHex("FFB451")
local dim = Color3.fromHex("475670")
local gui = Instance.new("ScreenGui")
gui.Name = "VF_Trial"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
local panel = Instance.new("Frame")
panel.Name = "TrialProgress"
panel.Size = UDim2.fromOffset(206, 48)
panel.Visible = false
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 39)
local zoom = Instance.new("UIScale")
zoom.Parent = panel
local function layout()
	local width = gui.AbsoluteSize.X
	zoom.Scale = math.clamp(width / 850, 0.71, 1.12)
	local top = if playerGui:FindFirstChild("VF_DeviceTiming") then 62 elseif width >= 630 then 39 else 8
	if width < 500 then
		top = math.max(top, 62)
	end
	panel.Position = UDim2.new(0.5, 0, 0, top)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
local function timingChanged(child: Instance)
	if child.Name == "VF_DeviceTiming" then
		layout()
	end
end
playerGui.ChildAdded:Connect(timingChanged)
playerGui.ChildRemoved:Connect(timingChanged)
layout()
panel.BackgroundColor3 = Color3.fromHex("090E18")
panel.BackgroundTransparency = 0.54
panel.BorderSizePixel = 0
panel.Parent = gui
local fade = Instance.new("UIGradient")
fade.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.28, 0),
	NumberSequenceKeypoint.new(0.72, 0),
	NumberSequenceKeypoint.new(1, 1),
})
fade.Parent = panel
local function label(y: number, size: number, color: Color3)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0, size + 4)
	t.Position = UDim2.fromOffset(0, y)
	t.Font = Enum.Font.GothamBold
	t.TextSize = size
	t.BackgroundTransparency = 1
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.45
	t.Text = ""
	t.Parent = panel
	return t
end
local clock = label(0, 19, Color3.fromHex("F6F8FF"))
local sub = label(23, 11, Color3.fromHex("BFE9F3"))
local gates: { { BasePart } } = {}
local bars: { Frame } = {}
local track = Instance.new("Folder")
track.Name = "VF_Splits"
-- Gate markers belong to the map, so replacing or tearing down the map also
-- removes them. Keep a GUI teardown path for the workspace fallback.
local arena = workspace:FindFirstChild("VF_Practice")
local origin = if arena then arena:GetAttribute("Origin") else Vector3.zero
local map = if arena
	then arena:WaitForChild("VF_Training")
	else workspace:FindFirstChild("VF_Training") or workspace:FindFirstChild("VF_MovementLab")
local stale = (map or workspace):FindFirstChild("VF_Splits")
if stale then
	stale:Destroy()
end
track.Parent = map or workspace
gui.Destroying:Connect(function()
	track:Destroy()
end)
for i, p in { v(-25, 0.2, -14), v(-25, 4.7, -40), v(-23, 4.7, -53), v(-28, 4.7, -65), v(-23, 4.7, -77) } do
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.Size = UDim2.fromOffset(26, 3)
	bar.Position = UDim2.fromOffset(30 + (i - 1) * 30, 42)
	bar.Parent = panel
	bars[i] = bar
	gates[i] = {}
	local function light(offset: Vector3, size: Vector3)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Size = size
		part.Position = origin + p + offset
		part.Material = Enum.Material.Neon
		part.Parent = track
		table.insert(gates[i], part)
	end
	local width = if i == 1 then 16 else 4.8
	light(v(0, 0.055, 0), v(width * 2, 0.06, 0.22))
	for _, s in { -1, 1 } do
		light(v(width * s, 3.4, 0), v(0.11, 6.8, 0.11))
		light(v((width - 1) * s, 6.8, 0), v(2.1, 0.12, 0.12))
	end
end
local previous = -10
game:GetService("RunService").Heartbeat:Connect(function()
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if player:GetAttribute("VFDeployReady") ~= "TrainingFacility" or not h or not h.RootPart then
		panel.Visible = false
		return
	end
	local stage = h:GetAttribute("TrialPad") or 0
	local x = h.RootPart.Position.X - origin.X
	panel.Visible = h.Health > 0 and x > -42 and (stage ~= 0 or x < -9)
	if previous ~= stage then
		previous = stage
		for i, lights in gates do
			local color = if i <= stage then teal elseif i == math.max(1, stage + 1) then gold else dim
			bars[i].BackgroundColor3 = color
			for _, p in lights do
				p.Color = color
			end
		end
	end
	if not panel.Visible then
		return
	end
	local best = player:GetAttribute("TrialBest")
	local split = h:GetAttribute("TrialSplit") or 0
	if stage <= 0 then
		clock.Text = if stage < 0 then "RETURN TO START" else "TIME TRIAL"
		sub.Text = if best then string.format("START 01    /    BEST %.2f s", best) else "CROSS THE GOLD LINE AT 01"
	elseif stage == 5 then
		clock.Text = string.format("FINISH    %.2f s", split)
		sub.Text = if h:GetAttribute("TrialRecord")
			then "NEW SESSION BEST"
			else string.format("BEST    %.2f", best or split)
	else
		clock.Text = string.format(
			"0%d / 04     %.2f s",
			stage,
			math.max(0, workspace:GetServerTimeNow() - (h:GetAttribute("TrialStart") or workspace:GetServerTimeNow()))
		)
		sub.Text = if stage == 1 then "CLIMB TO THE FIRST GATE" else string.format("LAST SPLIT    %.2f", split)
	end
end)
return true
