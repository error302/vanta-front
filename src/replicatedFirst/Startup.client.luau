--!strict
-- One title sequence. Build the first frame before shared modules replicate.
local first = game:GetService("ReplicatedFirst")
local storage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui") :: PlayerGui
-- Mobile gameplay is landscape-only; request it before constructing the
-- startup screen. StarterGui carries the same preference for initial entry.
-- Desktop layout/input are unaffected by this mobile orientation preference.
pg.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
local service = game:GetService("GuiService")
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local tween = game:GetService("TweenService")
local hex = Color3.fromHex
local function reduced()
	return service.ReducedMotionEnabled or player:GetAttribute("VFReducedMotion") == true
end

local screen = Instance.new("ScreenGui")
screen.Name = "VF_Startup"
screen.ScreenInsets = Enum.ScreenInsets.None
screen.ClipToDeviceSafeArea = false
screen.ResetOnSpawn = false
screen.DisplayOrder = 200
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local function layer(name: string, parent: Instance, color: string, opacity: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = hex(color)
	f.BackgroundTransparency = 1 - opacity
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local root = layer("Root", screen, "080F18", 1)
root.Active = true
local sky = layer("Dawn", root, "FFFFFF", 1)
local dawn = Instance.new("UIGradient")
dawn.Rotation = 26
dawn.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("08111C")),
	ColorSequenceKeypoint.new(0.56, hex("17364C")),
	ColorSequenceKeypoint.new(0.83, hex("486F86")),
	ColorSequenceKeypoint.new(1, hex("C59C6B")),
})
dawn.Parent = sky
local image = Instance.new("ImageLabel")
image.Name = "Harbor"
image.BackgroundTransparency = 1
image.AnchorPoint = Vector2.one / 2
image.Position = UDim2.fromScale(0.5, 0.5)
image.Size = UDim2.fromScale(1, 1)
image.ScaleType = Enum.ScaleType.Crop
image.ImageTransparency = 0.98
image.Parent = root
local function shade(angle: number, near: number, far: number)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = angle
	gradient.Transparency = NumberSequence.new(near, far)
	gradient.Parent = layer("Exposure", root, "040A12", 1)
end
shade(0, 0.01, 0.94)
shade(270, 0.04, 1)
local canvas = layer("Loading", root, "03060B", 0)
local function caption(name: string, message: string, color: string, weight: Enum.FontWeight)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Text = message
	l.TextColor3 = hex(color)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.BackgroundTransparency = 1
	l.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", weight)
	l.Parent = canvas
	return l
end
local amber, white = "FFB544", "F6FAFF"
local studio = caption("StudioName", "error302    S T U D I O S", white, Enum.FontWeight.Bold)
-- ReplicatedFirst can paint before ReplicatedStorage is available.
-- Match BrandAssets.LogoVanta, then reconcile with that source when it arrives.
local logo = Instance.new("ImageLabel")
logo.Name = "VantaLogo"
logo.BackgroundTransparency = 1
logo.ScaleType = Enum.ScaleType.Fit
logo.Image = "rbxthumb://type=GameIcon&id=10787650062&w=150&h=150"
-- Fully transparent thumbnails are not requested by the renderer.
logo.ImageTransparency = 0.92
logo.Parent = canvas
local stripe = layer("Signal", canvas, amber, 1)
local stripe2 = layer("Signal", canvas, amber, 1)
stripe.Rotation, stripe2.Rotation = 19, 19
local status = caption("Stage", "CONNECTING", white, Enum.FontWeight.Bold)
local track = layer("Rail", canvas, "ACC8DC", 0.26)
local signal = layer("Signal", track, amber, 1)
signal.Size = UDim2.fromScale(0, 1)
local function action(id: string, message: string, primary: boolean)
	local b = Instance.new("TextButton")
	b.Name = id
	b.Text = message
	b.TextColor3 = hex(if primary then "07121E" else white)
	b.FontFace = status.FontFace
	b.BackgroundColor3 = hex(if primary then amber else "0C151E")
	b.BorderSizePixel = 0
	b.BackgroundTransparency = if primary then 0 else 0.22
	b.Visible = false
	b.Parent = canvas
	return b
end
local skip = action("Skip", "SKIP", false)
skip.BackgroundTransparency = 1
skip.TextXAlignment = Enum.TextXAlignment.Right
skip.Visible = true
local retry = action("Retry", "RETRY", true)
local proceed = action("Continue", "LOBBY", false)
local marker = Instance.new("StringValue")
marker.Name = "VF_StartupState"
marker.Value = "intro"
marker.Parent = pg
local function arrange()
	local w, h = math.max(1, root.AbsoluteSize.X), math.max(1, root.AbsoluteSize.Y)
	local x = math.round(math.max(28, w * 0.081))
	local row = math.clamp(math.round(h * 0.034), 13, 23)
	local size = math.floor(math.min(w * 0.31, h * 0.49, 286))
	local centre = math.round(h * 0.463)
	local bottom = h - math.clamp(math.round(h * 0.102), 26, 110)
	local function place(obj: GuiObject, a: number, b: number, c: number, d: number)
		obj.Position = UDim2.fromOffset(a, b)
		obj.Size = UDim2.fromOffset(c, d)
	end
	studio.TextSize = math.max(12, row - 1)
	status.TextSize = row
	skip.TextSize, retry.TextSize, proceed.TextSize = row, row, row
	place(logo, x, centre - math.floor(size / 2), size, size)
	local studioY = math.floor(centre - size / 2 - row * 2.1)
	place(studio, x + row * 1.38, studioY, w - 2 * x - row * 1.38, row * 1.4)
	for i, bar in { stripe, stripe2 } do
		place(bar, x + (i - 1) * row * 0.42 + 2, studioY + row * 0.22, math.max(3, row * 0.26), row * 0.92)
	end
	place(track, x, bottom, w - 2 * x, math.clamp(math.round(h * 0.003), if w >= 800 then 3 else 2, 4))
	place(status, x, bottom - row * 1.85 - 5, w - 2 * x, row * 1.6)
	place(skip, w - x - 83, bottom - math.round(row * 1.05) - 27, 83, 44)
	local width = math.min(142, (w - 2 * x - 12) / 2)
	place(retry, x, bottom - 32, width, 40)
	place(proceed, x + width + 12, bottom - 32, width, 40)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
screen.Parent = pg
arrange()
first:RemoveDefaultLoadingScreen()
local opened = os.clock()
local start = opened
local intro, quick, timeout = 1.55, 0.22, 14
local skipNow, stalled, released, finished = false, false, false, false
local function requestSkip()
	skipNow = true
	skip.Visible = false
end
skip.Activated:Connect(requestSkip)
local conn = input.InputBegan:Connect(function(key, processed)
	if
		not processed
		and not stalled
		and (
			key.UserInputType == Enum.UserInputType.Keyboard
			or key.KeyCode == Enum.KeyCode.ButtonA
			or key.KeyCode == Enum.KeyCode.ButtonStart
			or key.UserInputType == Enum.UserInputType.Touch
			or key.UserInputType == Enum.UserInputType.MouseButton1
		)
	then
		requestSkip()
	end
end)
local function restoreFocus()
	if service.SelectedObject == retry or service.SelectedObject == proceed then
		service.SelectedObject = pg:FindFirstChild("Btn_DEPLOY", true) :: GuiObject?
	end
end
retry.Activated:Connect(function()
	start = os.clock()
	stalled = false
	restoreFocus()
	retry.Visible, proceed.Visible = false, false
	track.Visible = true
	arrange()
end)
proceed.Activated:Connect(function()
	released = pg:FindFirstChild("VF_MenuReady") ~= nil
end)
-- This work must never block a cold join or keep a profile behind a missing image.
task.spawn(function()
	local shared = storage:WaitForChild("shared", timeout)
	local config = shared and shared:WaitForChild("Config", timeout)
	local brand = config and config:WaitForChild("BrandAssets", timeout)
	if brand and brand:IsA("ModuleScript") and not finished then
		local assets = require(brand)
		logo.Image = assets.LogoVanta
		local art = assets.MapImages.DeadHarbor
		if art and art > 0 then
			image.Image = "rbxassetid://" .. tostring(art)
		end
	end
	local theme = config and config:WaitForChild("MenuTheme", timeout)
	if theme and theme:IsA("ModuleScript") and not finished then
		local t = require(theme)
		intro, quick, timeout = t.Motion.Intro, t.Motion.IntroReduced, t.Timeout.Startup
	end
end)
local motion = run.RenderStepped:Connect(function(dt)
	local time = os.clock() - opened
	if reduced() then
		image.Size = UDim2.fromScale(1, 1)
	else
		local scale = 1 + 0.048 * math.exp(-time * 0.87)
		image.Size = UDim2.fromScale(scale, scale)
	end
	if logo.IsLoaded and logo.ImageTransparency > 0 then
		logo.ImageTransparency = if reduced() then 0 else math.max(0, logo.ImageTransparency - dt * 4.6)
	end
	if image.IsLoaded and image.Image ~= "" and image.ImageTransparency > 0 then
		image.ImageTransparency = if reduced() then 0 else math.max(0, image.ImageTransparency - dt * 5.6)
	end
end)
repeat
	local menu = pg:FindFirstChild("VF_MenuReady") ~= nil
	local profile = typeof(player:GetAttribute("VFQueue")) == "string"
	local ready = menu and profile
	-- Count completed gates. Optional artwork never blocks access to a ready lobby.
	local gates = (if game:IsLoaded() then 1 else 0) + (if menu then 1 else 0) + (if profile then 1 else 0)
	signal.Size = UDim2.fromScale(if ready then 1 else gates / 3, 1)
	local done = skipNow or os.clock() - opened >= (if reduced() then quick else intro)
	if released or (ready and done) then
		break
	end
	skip.Visible = not done and not reduced()
	if os.clock() - start >= timeout then
		stalled = true
		marker.Value = "retry"
		status.Text = if menu then "PROFILE CONNECTION DELAYED" else "LOBBY CONNECTION DELAYED"
		status.Position = UDim2.fromOffset(retry.Position.X.Offset, retry.Position.Y.Offset - status.AbsoluteSize.Y - 4)
		track.Visible = false
		proceed.Visible = menu
		if not retry.Visible and input.PreferredInput == Enum.PreferredInput.Gamepad then
			service.SelectedObject = retry
		end
		retry.Visible = true
	else
		marker.Value = if ready then "ready" elseif menu then "profile" else "loading"
		status.Text = if ready then "ENTERING LOBBY" elseif menu then "CONNECTING PROFILE" else "CONNECTING"
	end
	task.wait(0.04)
until not screen.Parent
finished = true
pg:SetAttribute("VFStartupSeconds", os.clock() - opened)
pg:SetAttribute("VFStartupLogoReady", logo.IsLoaded)
motion:Disconnect()
conn:Disconnect()
restoreFocus()
marker:Destroy()
if not reduced() and screen.Parent then
	local ti = TweenInfo.new(if skipNow then 0.10 else 0.30, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, child in screen:GetDescendants() do
		if child:IsA("GuiObject") then
			local props: { [string]: number } = { BackgroundTransparency = 1 }
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				props.TextTransparency = 1
			end
			if child:IsA("ImageLabel") then
				props.ImageTransparency = 1
			end
			tween:Create(child, ti, props):Play()
		end
	end
	task.wait(ti.Time)
end
screen:Destroy()
