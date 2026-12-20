--!strict
-- MENU-02 studio introduction and startup loading screen. Runs from
-- ReplicatedFirst before client modules. Short, skippable, reduced-motion
-- aware, and never delays entry beyond the intro duration.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local shared = ReplicatedStorage:WaitForChild("shared", 30)
if not shared then
	-- Keep the Roblox loading screen rather than returning to a blank viewport.
	return
end
-- Only drop the default loading screen once the shared modules exist.
ReplicatedFirst:RemoveDefaultLoadingScreen()
local MenuTheme = require(shared:WaitForChild("Config"):WaitForChild("MenuTheme"))
local BrandAssets = require(shared:WaitForChild("Config"):WaitForChild("BrandAssets"))

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local reduced = player:GetAttribute("VFReducedMotion") == true

local gui = Instance.new("ScreenGui")
gui.Name = "VF_Startup"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 200
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundColor3 = hex(MenuTheme.Color.Void)
root.BorderSizePixel = 0
root.Size = UDim2.fromScale(1, 1)
root.Parent = gui

-- Studio introduction --------------------------------------------------------
local intro = Instance.new("Frame")
intro.Name = "Intro"
intro.BackgroundTransparency = 1
intro.Size = UDim2.fromScale(1, 1)
intro.Parent = root

-- Centred vertical lockup: mark, name, STUDIOS, presenter credit. Auto-sized so
-- the hierarchy cannot overlap on short landscape phones.
local lockup = Instance.new("Frame")
lockup.Name = "Lockup"
lockup.AnchorPoint = Vector2.new(0.5, 0.5)
lockup.Position = UDim2.fromScale(0.5, 0.48)
lockup.Size = UDim2.fromScale(0.9, 0)
lockup.AutomaticSize = Enum.AutomaticSize.Y
lockup.BackgroundTransparency = 1
lockup.Parent = intro
local stack = Instance.new("UIListLayout")
stack.Padding = UDim.new(0, 8)
stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
stack.SortOrder = Enum.SortOrder.LayoutOrder
stack.Parent = lockup

local markArea = Instance.new("Frame")
markArea.Name = "StudioMarkArea"
markArea.LayoutOrder = 1
markArea.Size = UDim2.fromOffset(92, 92)
markArea.BackgroundTransparency = 1
markArea.Parent = lockup
local StudioMark = require(shared:WaitForChild("StudioMark"))
local emblem = StudioMark(markArea)
local markScale = Instance.new("UIScale")
markScale.Parent = emblem

local studioLogo = BrandAssets.LogoStudio
local studioImage: ImageLabel? = nil
if typeof(studioLogo) == "number" and studioLogo > 0 then
	studioImage = Instance.new("ImageLabel")
	studioImage.Name = "StudioImage"
	studioImage.AnchorPoint = Vector2.new(0.5, 0.5)
	studioImage.Position = UDim2.fromScale(0.5, 0.5)
	studioImage.Size = UDim2.fromScale(1, 1)
	studioImage.BackgroundTransparency = 1
	studioImage.Image = "rbxassetid://" .. tostring(studioLogo)
	studioImage.ImageTransparency = 1
	studioImage.ScaleType = Enum.ScaleType.Fit
	studioImage.Parent = markArea
	emblem.Visible = false
end

local studioName = Instance.new("TextLabel")
studioName.Name = "StudioName"
studioName.LayoutOrder = 2
studioName.Size = UDim2.new(0.9, 0, 0, 42)
studioName.BackgroundTransparency = 1
studioName.Font = Enum.Font.GothamBlack
studioName.RichText = true
studioName.Text = string.format('error<font color="#%s">302</font>', MenuTheme.Color.Signal)
studioName.TextColor3 = hex(MenuTheme.Color.Text)
studioName.TextSize = 40
studioName.TextScaled = true
studioName.TextTransparency = 1
studioName.Parent = lockup
local nameLimit = Instance.new("UITextSizeConstraint")
nameLimit.MaxTextSize = 40
nameLimit.Parent = studioName

local studioWord = Instance.new("TextLabel")
studioWord.Name = "StudioWord"
studioWord.LayoutOrder = 3
studioWord.Size = UDim2.new(0.9, 0, 0, 18)
studioWord.BackgroundTransparency = 1
studioWord.Font = Enum.Font.GothamBold
studioWord.RichText = true
studioWord.Text = string.format(
	'<font color="#%s">——</font>  S T U D I O S  <font color="#%s">——</font>',
	MenuTheme.Color.Signal,
	MenuTheme.Color.Signal
)
studioWord.TextColor3 = hex(MenuTheme.Color.Muted)
studioWord.TextSize = 14
studioWord.TextScaled = true
studioWord.TextTransparency = 1
studioWord.Parent = lockup
local wordLimit = Instance.new("UITextSizeConstraint")
wordLimit.MaxTextSize = 14
wordLimit.Parent = studioWord

local studioPreset = Instance.new("TextLabel")
studioPreset.Name = "Preset"
studioPreset.LayoutOrder = 4
studioPreset.Size = UDim2.new(0.9, 0, 0, 16)
studioPreset.BackgroundTransparency = 1
studioPreset.Font = Enum.Font.Gotham
studioPreset.Text = "P R E S E N T S"
studioPreset.TextColor3 = hex(MenuTheme.Color.Dim)
studioPreset.TextSize = 11
studioPreset.TextScaled = true
studioPreset.TextTransparency = 1
studioPreset.Parent = lockup
local presetLimit = Instance.new("UITextSizeConstraint")
presetLimit.MaxTextSize = 11
presetLimit.Parent = studioPreset

local skip = Instance.new("TextButton")
skip.Name = "Skip"
skip.AnchorPoint = Vector2.new(1, 1)
skip.Position = UDim2.new(1, -24, 1, -20)
skip.Size = UDim2.fromOffset(132, 34)
skip.BackgroundColor3 = hex(MenuTheme.Color.Panel)
skip.BackgroundTransparency = 0.25
skip.BorderSizePixel = 0
skip.Text = "SKIP   ▸"
skip.Font = Enum.Font.GothamBold
skip.TextSize = 12
skip.TextColor3 = hex(MenuTheme.Color.Muted)
skip.AutoButtonColor = false
skip.Parent = intro
local skipCorner = Instance.new("UICorner")
skipCorner.CornerRadius = UDim.new(0, 6)
skipCorner.Parent = skip
local skipStroke = Instance.new("UIStroke")
skipStroke.Color = hex(MenuTheme.Color.Line)
skipStroke.Transparency = 0.4
skipStroke.Parent = skip

if typeof(BrandAssets.Audio.intro) == "number" and BrandAssets.Audio.intro > 0 then
	local cue = Instance.new("Sound")
	cue.SoundId = "rbxassetid://" .. tostring(BrandAssets.Audio.intro)
	cue.Volume = 0.55
	cue.Parent = root
	cue:Play()
end

local skipped = false
local skipConnection: RBXScriptConnection? = nil
local function onSkip(_input: InputObject?, _processed: boolean?)
	if not skipped then
		skipped = true
	end
end
skip.Activated:Connect(function()
	onSkip(nil, nil)
end)
skipConnection = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end
	if
		input.UserInputType == Enum.UserInputType.Keyboard
		or input.UserInputType == Enum.UserInputType.Gamepad1
		or input.UserInputType == Enum.UserInputType.Touch
	then
		onSkip(input, processed)
	end
end)

local introDuration = if reduced then MenuTheme.Motion.IntroReduced else MenuTheme.Motion.Intro
local introClock = 0
local introDone = false
local introRender: RBXScriptConnection? = nil
local function finishIntro()
	if introDone then
		return
	end
	introDone = true
	if introRender then
		introRender:Disconnect()
		introRender = nil
	end
	if skipConnection then
		skipConnection:Disconnect()
		skipConnection = nil
	end
	intro:Destroy()
end

introRender = RunService.RenderStepped:Connect(function(dt: number)
	if introDone then
		return
	end
	introClock += dt
	if skipped or introClock >= introDuration then
		finishIntro()
		return
	end
	local u = math.clamp(introClock / introDuration, 0, 1)
	-- Fade in over the first 35%, hold with a slow illumination ramp, fade out.
	local alpha = if u < 0.35 then (u / 0.35) else if u > 0.82 then math.clamp((1 - u) / 0.18, 0, 1) else 1
	if reduced then
		alpha = math.min(1, u * 4) * math.clamp((1 - u) * 6, 0, 1)
	end
	emblem.GroupTransparency = 1 - alpha
	if studioImage then
		studioImage.ImageTransparency = 1 - alpha
	end
	markScale.Scale = if reduced then 1 else 0.94 + 0.06 * (u * u * (3 - 2 * u))
	studioName.TextTransparency = 1 - alpha
	studioWord.TextTransparency = 1 - alpha
	studioPreset.TextTransparency = 1 - alpha * 0.8
	root.BackgroundTransparency = 0
end)

-- Startup loading screen -----------------------------------------------------
local loading: Frame? = nil
local function buildLoading()
	if loading then
		return loading
	end
	local frame = Instance.new("Frame")
	frame.Name = "Loading"
	frame.BackgroundColor3 = hex(MenuTheme.Color.Void)
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = root

	-- Original cinematic backdrop built from gradients and shapes.
	local sky = Instance.new("Frame")
	sky.Name = "Atmosphere"
	sky.BorderSizePixel = 0
	sky.Size = UDim2.fromScale(1, 1)
	sky.BackgroundColor3 = hex(MenuTheme.Color.Backdrop)
	sky.Parent = frame
	local skyGradient = Instance.new("UIGradient")
	skyGradient.Rotation = 90
	sky.BackgroundColor3 = Color3.new(1, 1, 1)
	skyGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("090E17")),
		ColorSequenceKeypoint.new(0.47, hex("23384A")),
		ColorSequenceKeypoint.new(0.71, hex("49535D")),
		ColorSequenceKeypoint.new(0.72, hex("162431")),
		ColorSequenceKeypoint.new(1, hex(MenuTheme.Color.Void)),
	})
	-- Dock cranes and stacked freight in silhouette. No image download during boot.
	local function shape(x: number, y: number, w: number, h: number, color: string, fade: number?)
		local part = Instance.new("Frame")
		part.Name = "Quay"
		part.Size = UDim2.fromScale(w, h)
		part.Position = UDim2.fromScale(x, y)
		part.BackgroundColor3 = hex(color)
		part.BackgroundTransparency = fade or 0
		part.BorderSizePixel = 0
		part.Parent = sky
		return part
	end
	for i = 0, 19 do
		local height = (1 + (i * 17) % 4) * 0.017
		shape(i * 0.05, 0.72 - height, 0.049, height, "152332", 0.28)
	end
	for _, x in { 0.14, 0.83 } do
		local y = if x < 0.5 then 0.45 else 0.36
		shape(x - 0.106, y, 0.236, 0.014, "12202C")
		shape(x - 0.046, y, 0.008, 0.72 - y, "132231")
		shape(x + 0.046, y, 0.008, 0.72 - y, "132231")
		shape(x, y - 0.088, 0.008, 0.09, "12202C")
		shape(x, y - 0.095, 0.008, 0.007, MenuTheme.Color.Signal)
		shape(x - 0.007, y + 0.014, 0.022, 0.029, "101E2B")
		shape(x + 0.091, y + 0.014, 0.001, 0.095, "182A39")
		shape(x + 0.071, y + 0.108, 0.043, 0.022, "192837")
		for j = 0, 4 do
			local h = (1 + j % 3) * 0.036
			local col = x - 0.16 + j * 0.069
			shape(col, 0.72 - h, 0.068, h, "0B1724")
			shape(col + 0.008, 0.691, 0.008, 0.005, MenuTheme.Color.Amber)
			shape(col + 0.006, 0.729 + j % 2 * 0.005, 0.012, 0.002, MenuTheme.Color.Amber, 0.65)
		end
	end
	local image = require(shared:WaitForChild("VantaLogo"))(frame)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.26)
	image.Size = UDim2.fromScale(0.74, 0.38)
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = image
	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.498)
	title.Size = UDim2.fromScale(0.83, 0.087)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = hex(MenuTheme.Color.Text)
	title.Text = "VANTA FRONT"
	title.TextScaled = true
	title.Parent = frame
	local tagline = Instance.new("TextLabel")
	tagline.Name = "Tagline"
	tagline.AnchorPoint = Vector2.new(0.5, 0.5)
	tagline.Position = UDim2.fromScale(0.5, 0.58)
	tagline.Size = UDim2.new(0.9, 0, 0, 22)
	tagline.BackgroundTransparency = 1
	tagline.Font = Enum.Font.GothamBold
	tagline.Text = "WHEN THE GRID FALLS, THE FIGHT BEGINS"
	tagline.TextColor3 = hex(MenuTheme.Color.Muted)
	tagline.TextSize = math.clamp(math.floor(root.AbsoluteSize.Y * 0.025), 10, 15)
	tagline.Parent = frame
	local stageLabel = Instance.new("TextLabel")
	stageLabel.Name = "Stage"
	stageLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	stageLabel.Position = UDim2.fromScale(0.5, 0.84)
	stageLabel.Size = UDim2.new(0.9, 0, 0, 20)
	stageLabel.BackgroundTransparency = 1
	stageLabel.Font = Enum.Font.GothamBold
	stageLabel.Text = "STARTING"
	stageLabel.TextColor3 = hex(MenuTheme.Color.Text)
	stageLabel.TextSize = 12
	stageLabel.Parent = frame

	local rail = Instance.new("Frame")
	rail.Name = "Rail"
	rail.AnchorPoint = Vector2.new(0.5, 0.5)
	rail.Position = UDim2.fromScale(0.5, 0.89)
	rail.Size = UDim2.new(0.36, 0, 0, 4)
	rail.BackgroundColor3 = hex(MenuTheme.Color.Line)
	rail.BackgroundTransparency = 0.35
	rail.BorderSizePixel = 0
	rail.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = rail
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = hex(MenuTheme.Color.Amber)
	fill.BorderSizePixel = 0
	fill.Parent = rail
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	local percent = Instance.new("TextLabel")
	percent.Name = "Percent"
	percent.AnchorPoint = Vector2.new(0.5, 0)
	percent.Position = UDim2.fromScale(0.5, 0.915)
	percent.Size = UDim2.new(0.6, 0, 0, 16)
	percent.BackgroundTransparency = 1
	percent.Font = Enum.Font.Code
	percent.Text = "WAITING"
	percent.TextColor3 = hex(MenuTheme.Color.Dim)
	percent.TextSize = 11
	percent.Parent = frame

	local problem = Instance.new("TextLabel")
	problem.Name = "Problem"
	problem.AnchorPoint = Vector2.new(0.5, 0.5)
	problem.Position = UDim2.fromScale(0.5, 0.64)
	problem.Size = UDim2.new(0.7, 0, 0, 36)
	problem.BackgroundColor3 = hex(MenuTheme.Color.Void)
	problem.BorderSizePixel = 0
	problem.BackgroundTransparency = 0.07
	problem.Font = Enum.Font.Gotham
	problem.Text = ""
	problem.TextColor3 = hex(MenuTheme.Color.Red)
	problem.TextSize = 12
	problem.TextWrapped = true
	problem.Visible = false
	problem.Parent = frame

	local retryButton = Instance.new("TextButton")
	retryButton.Name = "Retry"
	retryButton.AnchorPoint = Vector2.new(0.5, 0.5)
	retryButton.Position = UDim2.new(0.5, -73, 0.80, 0)
	retryButton.Size = UDim2.fromOffset(140, 36)
	retryButton.BackgroundColor3 = hex(MenuTheme.Color.Raised)
	retryButton.BorderSizePixel = 0
	retryButton.Text = "RETRY"
	retryButton.Font = Enum.Font.GothamBold
	retryButton.TextSize = 12
	retryButton.TextColor3 = hex(MenuTheme.Color.Text)
	retryButton.Visible = false
	retryButton.Parent = frame
	local retryCorner = Instance.new("UICorner")
	retryCorner.CornerRadius = UDim.new(0, 6)
	retryCorner.Parent = retryButton
	local continueButton = retryButton:Clone()
	continueButton.Name = "Continue"
	continueButton.Position = UDim2.new(0.5, 73, 0.80, 0)
	continueButton.Size = UDim2.fromOffset(140, 36)
	continueButton.Text = "CONTINUE ANYWAY"
	continueButton.Parent = frame

	loading = frame
	return frame
end

local function setStage(text: string, fraction: number?)
	local frame = loading or buildLoading()
	local stageLabel = frame:FindFirstChild("Stage") :: TextLabel
	local fill = frame:FindFirstChild("Rail"):FindFirstChild("Fill") :: Frame
	local percent = frame:FindFirstChild("Percent") :: TextLabel
	stageLabel.Text = string.upper(text)
	if fraction then
		fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
		percent.Text = string.format("%d%%", math.floor(fraction * 100))
	else
		percent.Text = "LOADING"
	end
end

-- Fades every visible element, including the opaque root and atmosphere, so the
-- menu is revealed instead of popping when the loading screen is destroyed.
local function collectFade(container: Instance, info: TweenInfo, tweens: { Tween })
	local objects: { Instance } = { container }
	for _, descendant in container:GetDescendants() do
		table.insert(objects, descendant)
	end
	for _, object in objects do
		if object:IsA("GuiObject") then
			local properties: { [string]: any } = { BackgroundTransparency = 1 }
			if object:IsA("TextLabel") or object:IsA("TextButton") then
				properties.TextTransparency = 1
				properties.TextStrokeTransparency = 1
			elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then
				properties.ImageTransparency = 1
			end
			table.insert(tweens, TweenService:Create(object, info, properties))
		elseif object:IsA("UIStroke") then
			table.insert(tweens, TweenService:Create(object, info, { Transparency = 1 }))
		end
	end
end

local dismissStarted = false
local function dismiss()
	if dismissStarted then
		return
	end
	dismissStarted = true
	local frame = loading
	loading = nil
	local time = if reduced then 0.12 else MenuTheme.Motion.LoadingFade
	if frame then
		local tweens: { Tween } = {}
		collectFade(root, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), tweens)
		for _, tween in tweens do
			tween:Play()
		end
		task.wait(time)
	end
	gui:Destroy()
end

local loadingRender: RBXScriptConnection? = nil
local loadingClock = 0
local indeterminate = true
local function startLoadingAnimation()
	if loadingRender then
		return
	end
	loadingRender = RunService.RenderStepped:Connect(function(dt: number)
		loadingClock += dt
		local frame = loading
		if not frame then
			return
		end
		local percent = frame:FindFirstChild("Percent") :: TextLabel
		local fill = frame:FindFirstChild("Rail"):FindFirstChild("Fill") :: Frame
		if indeterminate then
			if reduced then
				percent.Text = "LOADING"
			else
				local dots = 1 + math.floor(loadingClock * 2.2) % 3
				percent.Text = "LOADING" .. string.rep(".", dots)
				fill.Size = UDim2.fromScale(0.22 + 0.05 * math.sin(loadingClock * 2.6), 1)
			end
		end
	end)
end

local function stopLoadingAnimation()
	if loadingRender then
		loadingRender:Disconnect()
		loadingRender = nil
	end
end

local function waitForReady(): boolean
	-- Wait until MenuApp announces readiness and the character exists.
	local started = os.clock()
	local timeout = MenuTheme.Timeout.Startup
	local menuReady = false
	local characterReady = false
	setStage("BUILDING LOBBY", 0.55)
	while os.clock() - started < timeout do
		if playerGui:FindFirstChild("VF_MenuReady") then
			menuReady = true
		end
		local character = player.Character
		if character and character:FindFirstChildOfClass("Humanoid") then
			characterReady = true
		end
		if menuReady and characterReady then
			setStage("JOINING LOBBY", 1)
			return true
		end
		if menuReady and not characterReady then
			setStage("WAITING FOR OPERATOR", 0.82)
		end
		task.wait(0.1)
	end
	return false
end

task.spawn(function()
	-- Wait for the short intro or a skip before the loading screen appears.
	while not introDone do
		task.wait(0.03)
	end
	buildLoading()
	startLoadingAnimation()
	setStage("LOADING SHARED MODULES", 0.14)
	task.wait(0.05)
	setStage("STARTING CLIENT SERVICES", 0.32)
	indeterminate = false
	local ok = waitForReady()
	stopLoadingAnimation()
	if ok then
		dismiss()
		return
	end
	-- Timeout or failure state with retry and continue.
	indeterminate = true
	local frame = loading
	if not frame then
		gui:Destroy()
		return
	end
	local problem = frame:FindFirstChild("Problem") :: TextLabel
	local retryButton = frame:FindFirstChild("Retry") :: TextButton
	local continueButton = frame:FindFirstChild("Continue") :: TextButton
	local function timeoutVisible(visible: boolean)
		for _, id in { "Rail", "Percent", "Stage", "Tagline" } do
			local ui = frame:FindFirstChild(id) :: GuiObject
			ui.Visible = not visible
		end
	end
	timeoutVisible(true)
	problem.Text = "Still connecting. Retry or continue to the lobby."
	problem.Visible = true
	retryButton.Visible = true
	continueButton.Visible = true
	local retryNow = false
	retryButton.Activated:Connect(function()
		retryNow = true
	end)
	continueButton.Activated:Connect(function()
		stopLoadingAnimation()
		dismiss()
	end)
	while loading do
		while not retryNow and loading do
			task.wait(0.1)
		end
		if not loading then
			break
		end
		retryNow = false
		timeoutVisible(false)
		problem.Visible = false
		retryButton.Visible = false
		continueButton.Visible = false
		indeterminate = false
		local again = waitForReady()
		stopLoadingAnimation()
		if again then
			dismiss()
			break
		end
		timeoutVisible(true)
		problem.Text = "Still not ready. Retry again or continue."
		problem.Visible = true
		retryButton.Visible = true
		continueButton.Visible = true
	end
end)

-- Expose a small marker so later startup diagnostics can detect the script.
local marker = Instance.new("StringValue")
marker.Name = "VF_StartupState"
marker.Value = "intro"
marker.Parent = playerGui
task.delay(60, function()
	if marker.Parent then
		marker:Destroy()
	end
end)
return
