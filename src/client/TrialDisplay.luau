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
gui.Parent = player:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(216, 55)
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 39)
local zoom = Instance.new("UIScale")
zoom.Parent = panel
local function layout()
	zoom.Scale = math.clamp(gui.AbsoluteSize.X / 850, 0.71, 1)
	panel.Position =
		UDim2.new(0.5, if gui.AbsoluteSize.X < 555 then -25 else 0, 0, if gui.AbsoluteSize.X >= 630 then 39 else 8)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
panel.BackgroundColor3 = Color3.fromHex("0D1422")
panel.BackgroundTransparency = 0.32
panel.BorderSizePixel = 0
panel.Parent = gui
local function label(y: number, size: number, color: Color3)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0, size + 4)
	t.Position = UDim2.fromOffset(0, y)
	t.Font = Enum.Font.GothamBold
	t.TextSize = size
	t.BackgroundTransparency = 1
	t.TextColor3 = color
	t.Parent = panel
	return t
end
local clock = label(4, 18, Color3.new(1, 1, 1))
local sub = label(29, 11, teal)
local gates: { { BasePart } } = {}
local bars: { Frame } = {}
local track = Instance.new("Folder")
track.Name = "VF_Splits"
track.Parent = workspace
for i, p in { v(-25, 0.2, -14), v(-25, 4.7, -40), v(-23, 4.7, -53), v(-28, 4.7, -65), v(-23, 4.7, -77) } do
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.Size = UDim2.fromOffset(40, 3)
	bar.Position = UDim2.fromOffset(2 + (i - 1) * 43, 52)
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
		part.Position = p + offset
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
	if not h or not h.RootPart then
		panel.Visible = false
		return
	end
	local stage = h:GetAttribute("TrialPad") or 0
	panel.Visible = h.Health > 0 and h.RootPart.Position.X > -42 and (stage ~= 0 or h.RootPart.Position.X < -9)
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
		clock.Text = if stage < 0 then "RESET  /  RETURN" else "TIME TRIAL"
		sub.Text = if best then string.format("START AT 01    /    BEST %.2f", best) else "CROSS THE GOLD LINE AT 01"
	elseif stage == 5 then
		clock.Text = string.format("FINISH    %.2f s", split)
		sub.Text = if h:GetAttribute("TrialRecord")
			then "NEW SESSION BEST"
			else string.format("BEST    %.2f", best or split)
	else
		clock.Text = string.format(
			"0%d / 04     %.2f s",
			stage,
			workspace:GetServerTimeNow() - (h:GetAttribute("TrialStart") or workspace:GetServerTimeNow())
		)
		sub.Text = if stage == 1 then "CLIMB TO THE FIRST GATE" else string.format("LAST SPLIT    %.2f", split)
	end
end)
return true
