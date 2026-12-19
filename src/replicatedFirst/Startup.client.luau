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

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local shared = ReplicatedStorage:WaitForChild("shared", 30)
if not shared then
	return
end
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

local emblem = Instance.new("Frame")
emblem.Name = "StudioMark"
emblem.AnchorPoint = Vector2.new(0.5, 0.5)
emblem.Position = UDim2.fromScale(0.5, 0.46)
emblem.Size = UDim2.fromOffset(86, 86)
emblem.BackgroundTransparency = 1
emblem.Parent = intro
local emblemStroke = Instance.new("UIStroke")
emblemStroke.Color = hex(MenuTheme.Color.Amber)
emblemStroke.Thickness = 2
emblemStroke.Transparency = 1
emblemStroke.Parent = emblem
local emblemRotation = Instance.new("UIRotation")
emblemRotation.Rotation = 45
emblemRotation.Parent = emblem
local emblemInner = Instance.new("Frame")
emblemInner.Name = "Inner"
emblemInner.AnchorPoint = Vector2.new(0.5, 0.5)
emblemInner.Position = UDim2.fromScale(0.5, 0.5)
emblemInner.Size = UDim2.fromOffset(28, 28)
emblemInner.BackgroundColor3 = hex(MenuTheme.Color.Amber)
emblemInner.BackgroundTransparency = 1
emblemInner.BorderSizePixel = 0
emblemInner.Parent = emblem

local studioLogo = BrandAssets.LogoStudio
if typeof(studioLogo) == "number" and studioLogo > 0 then
	local image = Instance.new("ImageLabel")
	image.Name = "StudioImage"
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.44)
	image.Size = UDim2.fromOffset(260, 110)
	image.BackgroundTransparency = 1
	image.Image = "rbxassetid://" .. tostring(studioLogo)
	image.ImageTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Parent = intro
end

local studioName = Instance.new("TextLabel")
studioName.Name = "StudioName"
studioName.AnchorPoint = Vector2.new(0.5, 0)
studioName.Position = UDim2.fromScale(0.5, 0.56)
studioName.Size = UDim2.new(0.9, 0, 0, 48)
studioName.BackgroundTransparency = 1
studioName.Font = Enum.Font.GothamBlack
studioName.Text = "error302"
studioName.TextColor3 = hex(MenuTheme.Color.Text)
studioName.TextSize = 40
studioName.TextTransparency = 1
studioName.Parent = intro
local studioWord = Instance.new("TextLabel")
studioWord.Name = "StudioWord"
studioWord.AnchorPoint = Vector2.new(0.5, 0)
studioWord.Position = UDim2.fromScale(0.5, 0.64)
studioWord.Size = UDim2.new(0.9, 0, 0, 22)
studioWord.BackgroundTransparency = 1
studioWord.Font = Enum.Font.GothamBold
studioWord.Text = "S T U D I O S"
studioWord.TextColor3 = hex(MenuTheme.Color.Amber)
studioWord.TextSize = 14
studioWord.TextTransparency = 1
studioWord.Parent = intro
local studioPreset = Instance.new("TextLabel")
studioPreset.Name = "Preset"
studioPreset.AnchorPoint = Vector2.new(0.5, 0)
studioPreset.Position = UDim2.fromScale(0.5, 0.72)
studioPreset.Size = UDim2.new(0.9, 0, 0, 18)
studioPreset.BackgroundTransparency = 1
studioPreset.Font = Enum.Font.Gotham
studioPreset.Text = "P R E S E N T S   /   P R O V I S I O N A L   M A R K"
studioPreset.TextColor3 = hex(MenuTheme.Color.Dim)
studioPreset.TextSize = 11
studioPreset.TextTransparency = 1
studioPreset.Parent = intro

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
	local glow = 0.25 + 0.45 * math.sin(math.pi * u)
	emblemStroke.Transparency = 1 - alpha * (if reduced then 0.25 else 0.85)
	emblemInner.BackgroundTransparency = 1 - alpha * glow
	emblem.BackgroundTransparency = 1
	local scale = if reduced then 1 else 0.94 + 0.06 * (u * u * (3 - 2 * u))
	emblem.Size = UDim2.fromOffset(math.round(86 * scale), math.round(86 * scale))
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
	skyGradient.Color = ColorSequence.new(hex(MenuTheme.Color.Void), hex("132437"))
	skyGradient.Parent = sky
	for i = 1, 7 do
		local beam = Instance.new("Frame")
		beam.Name = "HorizonBeam"
		beam.AnchorPoint = Vector2.new(0.5, 1)
		beam.Position = UDim2.fromScale(0.08 + i * 0.13, 1)
		beam.Size = UDim2.new(0.01, 0, 0.25 + ((i * 29) % 22) / 100, 0)
		beam.BackgroundColor3 = hex(if i % 2 == 0 then MenuTheme.Color.Amber else MenuTheme.Color.Cyan)
		beam.BackgroundTransparency = 0.86
		beam.BorderSizePixel = 0
		beam.Parent = frame
	end
	local horizon = Instance.new("Frame")
	horizon.Name = "Horizon"
	horizon.AnchorPoint = Vector2.new(0, 0.5)
	horizon.Position = UDim2.fromScale(0, 0.72)
	horizon.Size = UDim2.new(1, 0, 0, 1)
	horizon.BackgroundColor3 = hex(MenuTheme.Color.Amber)
	horizon.BackgroundTransparency = 0.7
	horizon.BorderSizePixel = 0
	horizon.Parent = frame

	local logo = BrandAssets.LogoVanta
	if typeof(logo) == "number" and logo > 0 then
		local image = Instance.new("ImageLabel")
		image.Name = "VantaLogo"
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.36)
		image.Size = UDim2.fromOffset(360, 150)
		image.BackgroundTransparency = 1
		image.Image = "rbxassetid://" .. tostring(logo)
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = frame
	else
		local title = Instance.new("TextLabel")
		title.Name = "VantaTitle"
		title.AnchorPoint = Vector2.new(0.5, 0.5)
		title.Position = UDim2.fromScale(0.5, 0.34)
		title.Size = UDim2.new(0.9, 0, 0, 64)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.Text = "VANTA FRONT"
		title.TextColor3 = hex(MenuTheme.Color.Text)
		title.TextSize = 52
		title.Parent = frame
		local accent = Instance.new("Frame")
		accent.Name = "TitleRule"
		accent.AnchorPoint = Vector2.new(0.5, 0.5)
		accent.Position = UDim2.fromScale(0.5, 0.42)
		accent.Size = UDim2.fromOffset(120, 3)
		accent.BackgroundColor3 = hex(MenuTheme.Color.Amber)
		accent.BorderSizePixel = 0
		accent.Parent = frame
	end
	local tagline = Instance.new("TextLabel")
	tagline.Name = "Tagline"
	tagline.AnchorPoint = Vector2.new(0.5, 0.5)
	tagline.Position = UDim2.fromScale(0.5, 0.47)
	tagline.Size = UDim2.new(0.9, 0, 0, 22)
	tagline.BackgroundTransparency = 1
	tagline.Font = Enum.Font.GothamBold
	tagline.Text = "WHEN THE GRID FALLS, THE FIGHT BEGINS"
	tagline.TextColor3 = hex(MenuTheme.Color.Muted)
	tagline.TextSize = 13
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
	problem.Position = UDim2.fromScale(0.5, 0.67)
	problem.Size = UDim2.new(0.7, 0, 0, 36)
	problem.BackgroundTransparency = 1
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
	retryButton.Position = UDim2.fromScale(0.5, 0.74)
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
	continueButton.Position = UDim2.fromScale(0.5, 0.82)
	continueButton.Size = UDim2.fromOffset(180, 36)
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

local function dismiss()
	local frame = loading
	loading = nil
	local time = if reduced then 0.12 else MenuTheme.Motion.LoadingFade
	if frame then
		local tween = TweenService:Create(frame, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		})
		tween:Play()
		tween.Completed:Wait()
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
	local timeout = 14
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
	problem.Text = "Loading is taking longer than expected. You can retry or continue to the lobby."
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
	while not retryNow and loading do
		task.wait(0.1)
	end
	if retryNow and loading then
		problem.Visible = false
		retryButton.Visible = false
		continueButton.Visible = false
		indeterminate = false
		local again = waitForReady()
		stopLoadingAnimation()
		if again then
			dismiss()
		else
			problem.Text = "Still not ready. Retry again or continue."
			problem.Visible = true
			retryButton.Visible = true
			continueButton.Visible = true
		end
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
