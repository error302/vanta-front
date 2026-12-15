--!strict
-- DEV_ONLY training camera controls. Keep the lower right free for native jump.
local player = game:GetService("Players").LocalPlayer
local screen = Instance.new("ScreenGui")
screen.Name = "VF_TrainingControls"
screen.ResetOnSpawn = false
screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screen.Parent = player:WaitForChild("PlayerGui")

local function button(name: string, order: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.new(1, -14 - order * 94, 0, 12)
	b.Size = UDim2.fromOffset(86, 46)
	b.BackgroundColor3 = Color3.fromHex("0C1016")
	b.BackgroundTransparency = 0.14
	b.BorderSizePixel = 0
	b.TextColor3 = Color3.fromHex("D9DFE7")
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.Selectable = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = b
	local outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Thickness = 1.5
	outline.Color = Color3.fromHex("49DFDB")
	outline.Transparency = 0.3
	outline.Parent = b
	b.Parent = screen
	return b
end
local view = button("View", 0)
local shoulder = button("Shoulder", 1)
local function action(label: string, x: number, y: number)
	local b = button(label, 0)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Size = UDim2.fromOffset(68, 44)
	b.Position = UDim2.new(1, -x, 0.5, y)
	b.Text = label
	return b
end
local pulse = action("PULSE", 14, -4)
pulse.BackgroundColor3 = Color3.fromHex("49DFDB")
pulse.TextColor3 = Color3.fromHex("0C1016")
pulse.BackgroundTransparency = 0.05
local aim = action("FOCUS", 90, -4)
local crouch = action("LOW", 14, -56)
local sprint = action("RUN", 90, 48)
local stow = action("FISTS", 90, -56)
local function update(first: boolean, side: number)
	view.Text = if first then "3RD PERSON" else "1ST PERSON"
	shoulder.Visible = not first
	shoulder.Text = if side == 1 then "SWAP   <" else "SWAP   >"
end
update(false, 1)
return {
	Stow = stow,
	Sprint = sprint,
	Crouch = crouch,
	Aim = aim,
	Pulse = pulse,
	View = view,
	Shoulder = shoulder,
	update = update,
}
