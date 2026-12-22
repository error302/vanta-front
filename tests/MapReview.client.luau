--!strict
-- Studio-only art review harness. No gameplay remotes, rewards, or production input bindings.
local run = game:GetService("RunService")
if not run:IsStudio() then
	return
end
local input = game:GetService("UserInputService")
local p = game.Players.LocalPlayer
local shared = game.ReplicatedStorage:WaitForChild("shared")
local arena = require(script.Parent.MatchArena)
local maps = require(shared.MapRotationConfig).List()
local camera = workspace.CurrentCamera
local v = Vector3.new
local shots = {
	{ { v(60, 8, 63), v(53, 15, -26) }, { v(-5, 11, 26), v(-45, 22, -73) }, { v(94, 42, 80), v(5, 5, -17) } },
	{ { v(-6, 4.5, 48), v(2, 6, -15) }, { v(2, 7, -46), v(-11, 6, 37) }, { v(55, 13, 48), v(2, 4, 0) } },
	{ { v(1, 6, 44), v(-6, 15, -50) }, { v(38, 6, 27), v(-18, 20, -63) }, { v(-54, 29, 54), v(0, 6, -8) } },
	{ { v(-11, 6, 48), v(3, 18, -36) }, { v(25, 6, -48), v(-22, 13, 12) }, { v(46, 28, 62), v(0, 8, 0) } },
	{ { v(-3, 5, 36), v(0, 11, -21) }, { v(20, 7, -35), v(4, 10, 25) }, { v(2, 17, 43), v(-7, 7, -15) } },
}
local gui = Instance.new("ScreenGui")
gui.Name = "MapGallery"
gui.ResetOnSpawn = false
gui.Parent = p:WaitForChild("PlayerGui")
local chrome = Instance.new("Frame")
chrome.Size = UDim2.new(0.96, 0, 0, 80)
chrome.AnchorPoint = Vector2.new(0.5, 1)
chrome.Position = UDim2.new(0.5, 0, 1, -12)
chrome.BackgroundTransparency = 1
chrome.Parent = gui
local gold = Color3.fromHex("EBB24F")
local slate = Color3.fromHex("121A22")
local white = Color3.fromHex("EDF4F5")
local function button(parent: Instance, x: number, y: number, w: number, name: string, fn: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Position = UDim2.new(x, 0, 0, y)
	b.Size = UDim2.new(w, -4, 0, 36)
	b.BackgroundColor3 = slate
	b.BackgroundTransparency = 0.1
	b.BorderSizePixel = 0
	b.Font = Enum.Font.RobotoCondensed
	b.TextSize = 14
	b.TextColor3 = white
	b.TextScaled = true
	b.Text = name
	local clamp = Instance.new("UITextSizeConstraint")
	clamp.MaxTextSize = 15
	clamp.Parent = b
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = b
	b.Activated:Connect(fn)
	b.Parent = parent
	return b
end
local selected, view, grade = 0, 1, 3
local presets = { "Low", "Medium", "High" }
local buttons: { TextButton } = {}
local viewpoint: TextButton
local quality: TextButton
local pose = CFrame.identity
local function show(index: number, angle: number)
	if selected ~= index then
		selected = index
		arena.build(maps[index].id, "REVIEW")
		for i, b in buttons do
			b.BackgroundColor3 = if i == index then gold else slate
			b.TextColor3 = if i == index then slate else white
		end
	end
	view = angle
	local pair = shots[index][view]
	local offset = workspace.VF_Arena:GetAttribute("ArenaOrigin")
	pose = CFrame.lookAt(pair[1] + offset, pair[2] + offset)
	viewpoint.Text = "VIEW   " .. angle .. " / 3   ›"
end
local function cycle()
	show(selected, view % 3 + 1)
end
local function preset()
	grade = grade % 3 + 1
	quality.Text = string.upper(presets[grade]) .. "   ›"
	p:SetAttribute("VFGraphicsPreset", presets[grade])
end
local function hide()
	gui.Enabled = not gui.Enabled
end
for i, m in maps do
	buttons[i] = button(chrome, (i - 1) * 0.2, 0, 0.2, string.upper(m.name), function()
		show(i, 1)
	end)
end
viewpoint = button(chrome, 0, 42, 0.22, "VIEW", cycle)
quality = button(chrome, 0.22, 42, 0.17, "HIGH   ›", preset)
button(chrome, 0.39, 42, 0.42, "WASD + QE    /    RIGHT DRAG", function()
	show(selected, view)
end)
button(chrome, 0.81, 42, 0.19, "[H]   HIDE", hide)
p:SetAttribute("VFDeployReady", "DeadHarbor")
p:SetAttribute("VFGraphicsPreset", "High")
show(1, 1)
task.spawn(require(script.Parent.HarborStorm))
local dragging = false
input.InputBegan:Connect(function(key, handled)
	if handled then
		return
	end
	local k = key.KeyCode
	if k == Enum.KeyCode.H or k == Enum.KeyCode.ButtonY then
		hide()
	elseif k == Enum.KeyCode.ButtonR1 then
		show(selected % 5 + 1, 1)
	elseif k == Enum.KeyCode.ButtonL1 then
		show((selected - 2) % 5 + 1, 1)
	elseif k == Enum.KeyCode.V or k == Enum.KeyCode.ButtonX then
		cycle()
	elseif k == Enum.KeyCode.G then
		preset()
	elseif k.Value >= Enum.KeyCode.One.Value and k.Value <= Enum.KeyCode.Five.Value then
		show(k.Value - Enum.KeyCode.One.Value + 1, 1)
	elseif key.UserInputType == Enum.UserInputType.MouseButton2 then
		dragging = true
		input.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
	end
end)
local function release()
	dragging = false
	input.MouseBehavior = Enum.MouseBehavior.Default
end
input.InputEnded:Connect(function(key)
	if key.UserInputType == Enum.UserInputType.MouseButton2 then
		release()
	end
end)
input.WindowFocusReleased:Connect(release)
input.TouchTap:Connect(function(_, processed)
	if not processed and not gui.Enabled then
		hide()
	end
end)
input.InputChanged:Connect(function(key)
	if dragging and key.UserInputType == Enum.UserInputType.MouseMovement then
		local pitch, yaw = pose:ToOrientation()
		pose = CFrame.new(pose.Position)
			* CFrame.fromOrientation(math.clamp(pitch - key.Delta.Y * 0.004, -1.53, 1.53), yaw - key.Delta.X * 0.004, 0)
	end
end)
local function axis(a: Enum.KeyCode, b: Enum.KeyCode): number
	return (if input:IsKeyDown(a) then 1 else 0) - (if input:IsKeyDown(b) then 1 else 0)
end
local k = Enum.KeyCode
run:BindToRenderStep("Gallery", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not input:GetFocusedTextBox() then
		local delta = v(axis(k.D, k.A), axis(k.E, k.Q), axis(k.S, k.W))
		if delta.Magnitude > 0 then
			pose *= CFrame.new(delta.Unit * math.min(dt, 0.06) * (if input:IsKeyDown(k.LeftShift) then 48 else 18))
		end
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 65
	camera.CFrame = pose
	camera.Focus = pose * CFrame.new(0, 0, -26)
end)
