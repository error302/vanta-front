--!strict
-- MENU-02/04/06 main menu application: lobby navigation, secondary screens,
-- deployment loading, responsive layout, keyboard/gamepad/touch focus and
-- gameplay lock while the menu is open.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("shared")
local MenuTheme = require(shared:WaitForChild("Config"):WaitForChild("MenuTheme"))
local MenuData = require(shared:WaitForChild("MenuData"))
local MenuState = require(shared:WaitForChild("MenuState"))
local RankData = require(shared:WaitForChild("RankData"))
local Components = require(script.Parent.Components)
local RankBadge = require(script.Parent.RankBadge)
local Screens = require(script.Parent.Screens)
local LobbyStage = require(script.Parent.LobbyStage)
local DeployScreen = require(script.Parent.DeployScreen)
local AudioBus = require(script.Parent.AudioBus)
local Inputs = require(script.Parent.Parent:WaitForChild("Inputs"))
local GameAudio = require(script.Parent.Parent:WaitForChild("GameAudio"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remoteEvent: RemoteEvent? = nil
local say: (text: string) -> ()

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local function numberAttr(name: string, fallback: number): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else fallback
end

-- Client-side defaults for settings attributes. The server owns profile data.
local DEFAULTS: { [string]: any } = {
	VFGraphicsPreset = "Medium",
	VFVolumeMaster = 100,
	VFVolumeWeapons = 100,
	VFVolumeFoley = 100,
	VFVolumeFootsteps = 100,
	VFVolumeMusic = 70,
	VFVolumeAmbience = 70,
	VFVolumeInterface = 80,
	VFReducedMotion = false,
	VFCameraMotion = 100,
	VFTextScale = 100,
	VFColorblind = false,
	VFFieldView = 80,
	VFMenuPerspective = "FPS",
	VFSensitivity = 100,
	VFAdsSensitivity = 100,
}
for name, value in DEFAULTS do
	if player:GetAttribute(name) == nil then
		player:SetAttribute(name, value)
	end
end

-- Accessibility attributes are session-only, like every other setting here.
local function textScale(): number
	return math.clamp(
		numberAttr("VFTextScale", MenuTheme.TextScale.Default),
		MenuTheme.TextScale.Min,
		MenuTheme.TextScale.Max
	)
end

local function colorblind(): boolean
	return player:GetAttribute("VFColorblind") == true
end

-- The server's MenuService creates VF_Menu, and it can start after this client
-- script. Resolve the remote lazily instead of waiting once and staying dead
-- when that wait expires.
local function resolveRemote(): RemoteEvent?
	if remoteEvent then
		return remoteEvent
	end
	local candidate = ReplicatedStorage:FindFirstChild("VF_Menu")
	if candidate and candidate:IsA("RemoteEvent") then
		remoteEvent = candidate
	end
	return remoteEvent
end

local function send(action: string, value: any?)
	local event = resolveRemote()
	if event then
		event:FireServer(action, value)
	else
		say("Not connected to the server yet.")
	end
end

local function readProfile(): MenuData.Profile
	local p = MenuData.NewProfile()
	p.level = numberAttr("VFLevel", 1)
	p.xp = numberAttr("VFXP", 0)
	p.credits = numberAttr("VFCredits", 0)
	p.matches = numberAttr("VFMatches", 0)
	p.shots = numberAttr("VFShots", 0)
	p.hits = numberAttr("VFHits", 0)
	local mode = player:GetAttribute("VFModeName")
	if typeof(mode) == "string" then
		p.mode = mode
	end
	local operator = player:GetAttribute("VFOperator")
	if typeof(operator) == "string" and MenuData.Operator(operator) then
		p.operator = operator
	end
	local primary = player:GetAttribute("VFPrimary")
	if typeof(primary) == "string" and MenuData.Weapon(primary) then
		p.primary = primary
	end
	local secondary = player:GetAttribute("VFSecondary")
	if typeof(secondary) == "string" and MenuData.Weapon(secondary) then
		p.secondary = secondary
	end
	local queue = player:GetAttribute("VFQueue")
	if typeof(queue) == "string" then
		p.queue = queue
	end
	return p
end

local function queueEnabled(): boolean
	return ReplicatedStorage:GetAttribute("VFLocalQueue") == true
end

local function placeMap(): string?
	local map = ReplicatedStorage:GetAttribute("VFMap")
	return if typeof(map) == "string" then map else nil
end

local function state_(): MenuState.State
	local profile = readProfile()
	return MenuState.New(profile.operator, table.clone(profile.owned))
end

local state: MenuState.State = state_()
local layout: MenuTheme.Layout = MenuTheme.Layout(1280, 720, nil)
local menuOpen = false
local stage: LobbyStage.Stage? = nil
local destroyed = false
local deployHandle: DeployScreen.Handle? = nil
local deployToken = 0
local music: Sound? = nil
local ambience: Sound? = nil

-- Gui ----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "VF_Menu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 60
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = playerGui
-- Continue the header behind the native controls without moving interactive UI.
gui.ClipToDeviceSafeArea = false
local cap = Instance.new("Frame")
cap.Name = "TopMatte"
cap.BorderSizePixel = 0
cap.BackgroundColor3 = hex(MenuTheme.Color.Void)
cap.Size = UDim2.new(1, 240, 0, 140)
cap.Position = UDim2.fromOffset(-120, -140)
cap.Parent = gui

local root = Components.Frame(gui, {
	size = UDim2.fromScale(1, 1),
	color = MenuTheme.Color.Void,
	transparency = 1,
	name = "Root",
})
local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.BorderSizePixel = 0
backdrop.BackgroundColor3 = Color3.new(1, 1, 1)
backdrop.BackgroundTransparency = 0
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.Parent = root
-- A soft left-to-right gradient keeps the 3D lobby readable behind the UI.
local shade = Instance.new("UIGradient")
shade.Rotation = 0
shade.Color = ColorSequence.new(hex(MenuTheme.Color.Void), hex(MenuTheme.Color.Backdrop))
shade.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.08),
	NumberSequenceKeypoint.new(0.42, 0.38),
	NumberSequenceKeypoint.new(1, 0.82),
})
shade.Parent = backdrop
local lobbyFade = shade.Transparency

local topBar = Components.Frame(root, {
	size = UDim2.fromOffset(100, 40),
	position = UDim2.fromOffset(0, 0),
	color = MenuTheme.Color.Panel,
	transparency = 0.35,
	name = "TopBar",
})
topBar.BackgroundColor3 = Color3.fromRGB(16, 19, 24)
topBar.BackgroundTransparency = 0.35
local topBarStroke = Instance.new("UIStroke")
topBarStroke.Color = Color3.fromRGB(120, 134, 150)
topBarStroke.Transparency = 0.65
topBarStroke.Thickness = 1
topBarStroke.Parent = topBar
local brandMark = require(shared:WaitForChild("VantaLogo"))(topBar)
brandMark.Name = "BrandMark"
Components.Label(topBar, {
	text = "VANTA FRONT",
	size = UDim2.fromOffset(220, 22),
	position = UDim2.fromOffset(40, 13),
	color = MenuTheme.Color.Text,
	font = MenuTheme.Font.Display,
	textSize = 15,
	name = "Brand",
})
local subtitle = Components.Label(topBar, {
	text = "",
	size = UDim2.fromOffset(210, 14),
	color = MenuTheme.Color.Muted,
	font = MenuTheme.Font.Mono,
	textSize = 10,
	name = "Season",
})
local profileLabel = Components.Label(topBar, {
	text = "",
	size = UDim2.new(0.5, 0, 0, 22),
	position = UDim2.new(0.5, 0, 0, 13),
	anchor = Vector2.new(0.5, 0),
	color = MenuTheme.Color.Muted,
	font = MenuTheme.Font.Mono,
	textSize = 11,
	align = Enum.TextXAlignment.Center,
	name = "ProfileLine",
})
profileLabel.TextTruncate = Enum.TextTruncate.AtEnd
local rankBadge = RankBadge.Build(topBar, layout)
local toast = Components.Label(root, {
	text = "",
	size = UDim2.fromOffset(320, 26),
	position = UDim2.new(0.5, 0, 1, -40),
	anchor = Vector2.new(0.5, 1),
	color = MenuTheme.Color.Amber,
	font = MenuTheme.Font.Mono,
	textSize = 11,
	align = Enum.TextXAlignment.Center,
	zIndex = 5,
	name = "Toast",
})
local toastUntil = 0

local nav = Components.Frame(root, {
	size = UDim2.fromOffset(200, 400),
	position = UDim2.fromOffset(0, 52),
	color = MenuTheme.Color.Panel,
	transparency = 1,
	name = "Nav",
})
local navButtons: { [string]: TextButton } = {}
local navOrder: { string } = {}
local tabUnderline = Instance.new("Frame")
tabUnderline.Name = "ActiveTabUnderline"
tabUnderline.BackgroundColor3 = Color3.fromRGB(255, 165, 45)
tabUnderline.BorderSizePixel = 0
tabUnderline.Size = UDim2.fromOffset(60, 2)
tabUnderline.Position = UDim2.new(0, 0, 1, -2)
tabUnderline.ZIndex = 4
tabUnderline.Parent = root
local tabUnderlineTween: Tween? = nil
local fadePush = Instance.new("Frame")
fadePush.Name = "DeployFadePush"
fadePush.BackgroundColor3 = Color3.fromRGB(12, 15, 20)
fadePush.BackgroundTransparency = 1
fadePush.BorderSizePixel = 0
fadePush.Size = UDim2.fromScale(1, 1)
fadePush.Visible = false
fadePush.ZIndex = 20
fadePush.Parent = root
local lobbyDof: DepthOfFieldEffect? = nil
local lobbyDofSaved: { enabled: boolean, focusDistance: number, inFocusRadius: number, farIntensity: number }? = nil
local lobbyTime = 0
local content = Components.Frame(root, {
	size = UDim2.fromScale(0.6, 0.6),
	position = UDim2.fromOffset(0, 0),
	color = MenuTheme.Color.Panel,
	transparency = 1,
	name = "Content",
})

local function sound(cue: string)
	AudioBus.Cue(cue, "Interface")
end

function say(text: string)
	toast.Text = text
	toastUntil = os.clock() + 3.2
end

local function refreshProfileLine()
	local profile = readProfile()
	local operator = MenuData.Operator(profile.operator)
	local name = if operator then operator.name else string.upper(profile.operator)
	profileLabel.Text = string.format("%s   /   %d CR", name, profile.credits)
end

-- Rank changes are announced only when the published VFLevel rises.
local lastLevel = readProfile().level
local function refreshRank()
	local profile = readProfile()
	local promoted = RankData.Promoted(lastLevel, profile.level)
	rankBadge.update(profile.level, profile.xp)
	if profile.level > lastLevel then
		rankBadge.celebrate(promoted, player:GetAttribute("VFReducedMotion") == true)
	end
	lastLevel = profile.level
end

local rebuild: () -> ()

local function applyLayout()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	-- Root already sits inside the device safe area; measure the root itself.
	local safe = root.AbsoluteSize
	local safeW = if safe.X > 8 then safe.X else viewport.X
	local safeH = if safe.Y > 8 then safe.Y else viewport.Y
	layout = MenuTheme.Layout(safeW, safeH, nil)
	local s = layout.scale
	local margin = math.round(safeW * 0.015)
	local wide = safeW >= 760
	local h = math.clamp(math.round(safeH * 0.085), 44, 88)
	layout.topBar = h
	topBar.Size = UDim2.new(1, -2 * margin, 0, h)
	topBar.Position = UDim2.fromOffset(margin, 3)
	brandMark.Size = UDim2.fromOffset(h - 6, h - 6)
	brandMark.Position = UDim2.fromOffset(4, 3)
	local brandLabel = topBar:FindFirstChild("Brand") :: TextLabel
	brandLabel.Text = "VANTA FRONT"
	brandLabel.TextSize = math.clamp(math.round(17 * s), 12, 22)
	brandLabel.Visible = not wide or safeW >= 1000
	brandLabel.Position = UDim2.fromOffset(h + 6, 0)
	brandLabel.Size = UDim2.fromOffset(180, h)
	subtitle.Visible = false
	local badge = rankBadge.layout(layout)
	local left = if wide then h + (if brandLabel.Visible then math.round(178 * s) + 30 else 10) else 0
	local right = if wide then badge + 28 else 0
	local room = safeW - 2 * margin - left - right
	local profileWidth = math.clamp(room - 820 * s, 0, 210 * s)
	if not wide then
		profileWidth = math.max(0, safeW - 2 * margin - badge - h - 158)
	end
	profileLabel.Visible = profileWidth >= 96
	profileLabel.Size = UDim2.fromOffset(profileWidth, h)
	profileLabel.AnchorPoint = Vector2.new(1, 0)
	profileLabel.Position = UDim2.new(1, -badge - 24, 0, 0)
	profileLabel.TextSize = math.clamp(math.round(13 * s), 11, 16)
	profileLabel.TextXAlignment = Enum.TextXAlignment.Right
	profileLabel.TextTruncate = Enum.TextTruncate.AtEnd
	local navH = if wide then h else 40
	nav.Position = UDim2.fromOffset(margin + left, if wide then 3 else h + 4)
	nav.Size = UDim2.fromOffset(room - (if wide and profileLabel.Visible then profileWidth + 8 else 0), navH)
	nav.BackgroundTransparency = if wide then 1 else 0.16
	local strip = nav:FindFirstChildOfClass("UIListLayout")
	if strip then
		strip.FillDirection = Enum.FillDirection.Horizontal
		strip.Padding = UDim.new(0, 4)
	end
	for _, id in navOrder do
		local button = navButtons[id]
		button.Size = UDim2.new(1 / #navOrder, -4, 1, 0)
		button.TextSize = math.clamp(math.round(16 * s), 11, 20)
	end
	local y = h + math.max(12, margin) + (if wide then 0 else navH)
	content.Position = UDim2.fromOffset(margin, y)
	content.Size = UDim2.new(1, -2 * margin, 1, -y - math.round(safeH * 0.03))
	toast.Position = UDim2.new(0.5, 0, 1, -16)
	toast.Size = UDim2.new(math.min(0.9, 0.6), 0, 0, 26)
	toast.TextSize = MenuTheme.TextSize(11, s, textScale())
end

local function clearToasts()
	toast.Text = ""
	toastUntil = 0
end

local function navigate(id: string)
	if not MenuState.Select(state, id) then
		return
	end
	GameAudio.Play("RelayLink", { speed = 1.65, volume = 0.38 })
	sound(if id == "play" then "back" else "hover")
	rebuild()
end

local function selectOperator(id: string)
	if not MenuState.SelectOperator(state, id) then
		say("Operator is locked. Earned operators arrive with progression.")
		return
	end
	send("SetOperator", id)
	local operator = MenuData.Operator(id)
	if operator and stage then
		stage.setOperator(id, operator.accent)
	end
	sound("confirm")
	rebuild()
end

local function setSetting(id: string, direction: number)
	local current = player:GetAttribute(id)
	if id == "VFGraphicsPreset" then
		local list = { "Low", "Medium", "High" }
		local index = table.find(list, if typeof(current) == "string" then current else "Medium") or 2
		local nextIndex = math.clamp(index + direction, 1, #list)
		player:SetAttribute(id, list[nextIndex])
		if stage then
			stage.setLow(list[nextIndex] == "Low")
		end
		sound("confirm")
		return
	end
	if id == "VFMenuPerspective" then
		local list = { "TPS", "FPS" }
		local index = table.find(list, if typeof(current) == "string" then current else "TPS") or 1
		local nextIndex = (index - 1 + direction) % #list + 1
		player:SetAttribute(id, list[nextIndex])
		sound("confirm")
		return
	end
	if id == "VFReducedMotion" or id == "VFColorblind" then
		player:SetAttribute(id, not (current == true))
		sound("confirm")
		return
	end
	local spec: { [string]: { number } } = {
		VFVolumeMaster = { 0, 100, 10 },
		VFVolumeWeapons = { 0, 100, 10 },
		VFVolumeFoley = { 0, 100, 10 },
		VFVolumeFootsteps = { 0, 100, 10 },
		VFVolumeMusic = { 0, 100, 10 },
		VFVolumeAmbience = { 0, 100, 10 },
		VFVolumeInterface = { 0, 100, 10 },
		VFCameraMotion = { 0, 100, 25 },
		VFTextScale = { 100, 130, 15 },
		VFFieldView = { 65, 90, 5 },
		VFSensitivity = { 25, 200, 5 },
		VFAdsSensitivity = { 25, 200, 5 },
	}
	local rule = spec[id]
	if not rule then
		return
	end
	local value = if typeof(current) == "number" then current else rule[1]
	local nextValue = math.clamp(value + direction * rule[3], rule[1], rule[2])
	player:SetAttribute(id, nextValue)
	sound("confirm")
end

local closeMenu: () -> ()

local rejected = false
local function deploy(mapId: string)
	if deployHandle then
		return
	end
	if not MenuState.BeginDeploy(state, mapId) then
		say("This map is not playable yet.")
		return
	end
	if not MenuData.InBuild(mapId, placeMap(), ReplicatedStorage:GetAttribute("VFPracticeAvailable") == true) then
		MenuState.EndDeploy(state)
		say("This map is not in the current build.")
		return
	end
	local map = MenuData.Map(mapId)
	if not map then
		MenuState.EndDeploy(state)
		return
	end
	local token = deployToken + 1
	deployToken = token
	sound("deploy")
	if not (player:GetAttribute("VFReducedMotion") == true) then
		fadePush.Visible = true
		fadePush.BackgroundTransparency = 1
		TweenService:Create(
			fadePush,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 0.15 }
		):Play()
		local cam = workspace.CurrentCamera
		if cam then
			TweenService:Create(
				cam,
				TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ FieldOfView = math.max(24, cam.FieldOfView - 6) }
			):Play()
		end
	end
	local harbor = mapId == "DeadHarbor"
	local versus = harbor and ReplicatedStorage:GetAttribute("VFPvP") == true
	local rotation = if versus
		then require(shared.MapRotationConfig).Get(ReplicatedStorage:GetAttribute("VFRotationMap"))
		else nil
	local spec = require(shared.GameModeConfig).Get(ReplicatedStorage:GetAttribute("VFMatchMode"))
	local handle = DeployScreen.Show(
		{
			id = if rotation then rotation.id else map.id,
			name = if rotation then rotation.name else map.name,
			mode = if versus then spec.label elseif harbor then "SOLO" else map.mode,
			objective = if versus then spec.objective else map.objective,
			tip = map.tip,
			status = map.status,
			accent = map.accent,
		},
		layout,
		function()
			-- Return to lobby from a failed or slow deployment.
			fadePush.Visible = false
			fadePush.BackgroundTransparency = 1
			send("ReturnLobby", nil)
			if deployHandle then
				deployHandle.destroy()
				deployHandle = nil
			end
			MenuState.EndDeploy(state)
			say("Deployment returned to the lobby.")
		end,
		function()
			-- A timed-out worker has returned. Start a fresh readiness wait.
			if deployHandle then
				deployHandle.destroy()
				deployHandle = nil
			end
			MenuState.EndDeploy(state)
			deploy(mapId)
		end
	)
	deployHandle = handle
	rejected = false

	local function valid(): boolean
		return deployHandle == handle and token == deployToken and not destroyed
	end
	handle.setStage("CHECKING SERVER READINESS")
	task.spawn(function()
		if not valid() then
			return
		end
		if not player:GetAttribute("VFDeployReady") then
			send("Deploy", mapId)
		end
		handle.setStage("WAITING FOR MATCH STATE")
		local started = os.clock()
		local ready = false
		while os.clock() - started < MenuTheme.Timeout.Deploy and valid() do
			if rejected then
				handle.fail("The match is full or showing results. Retry or return to the lobby.")
				return
			end
			if player:GetAttribute("VFDeployReady") == mapId then
				ready = true
				break
			end
			RunService.Heartbeat:Wait()
		end
		if not valid() then
			return
		end
		if not ready then
			handle.fail("The server did not confirm the match state. Retry or return to the lobby.")
			return
		end
		-- Resolve again once the server has admitted a second player and chosen the arena.
		if harbor and ReplicatedStorage:GetAttribute("VFPvP") then
			local assigned = require(shared.MapRotationConfig).Get(ReplicatedStorage:GetAttribute("VFRotationMap"))
			local current = require(shared.GameModeConfig).Get(ReplicatedStorage:GetAttribute("VFMatchMode"))
			if assigned and (not rotation or rotation.id ~= assigned.id or current.id ~= spec.id) then
				handle.destroy()
				deployHandle = nil
				MenuState.EndDeploy(state)
				deploy(mapId)
				return
			end
		end
		handle.finish(function()
			if deployHandle == handle then
				deployHandle = nil
			end
			MenuState.EndDeploy(state)
			if player:GetAttribute("VFDeployReady") == mapId then
				closeMenu()
			else
				fadePush.Visible = false
				rebuild()
			end
		end)
	end)
end

local ctx: any = nil

rebuild = function()
	applyLayout()
	refreshProfileLine()
	refreshRank()
	for id, button in navButtons do
		local active = id == state.destination
		button.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
		button.BackgroundTransparency = if active then 0.54 else 1
		button.TextStrokeTransparency = 0.48
		local indicator = button:FindFirstChild("Current") :: Frame
		indicator.Visible = false
		button.BackgroundColor3 = hex(if active then "614725" else "10141A")
		button.TextColor3 = hex(if active then MenuTheme.Color.Amber else MenuTheme.Color.Text)
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = hex(MenuTheme.Color.Amber)
			stroke.Transparency = if GuiService.SelectedObject == button then 0.15 else 1
			stroke.Thickness = 1
		end
		local label = MenuData.Find(MenuData.Destinations, id).label
		do
			local short: { [string]: string } =
				{ operators = "OPS", challenges = "GOALS", settings = "SETUP", loadout = "GEAR" }
			button.Text = if layout.width < 960 then short[id] or label else label
			button.TextXAlignment = Enum.TextXAlignment.Center
		end
	end
	shade.Transparency = if (
			state.destination == "operators"
			or state.destination == "play"
			or state.destination == "loadout"
		)
		then NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.61, 1),
			NumberSequenceKeypoint.new(1, 0.98),
		})
		elseif state.destination == "play" then lobbyFade
		else NumberSequence.new(0.05, 0.17)
	if state.destination ~= "operators" then
		ctx.actions.preview(readProfile().operator)
	end
	Screens.Build(state.destination, content, ctx, rebuild)
	local activeBtn = navButtons[state.destination]
	if activeBtn and #navOrder > 0 then
		local idx = table.find(navOrder, state.destination) or 1
		local targetPos = nav.Position
			+ UDim2.fromOffset(nav.AbsoluteSize.X * (idx - 1) / #navOrder, nav.AbsoluteSize.Y - 2)
		local targetSize = UDim2.fromOffset(nav.AbsoluteSize.X / #navOrder - 4, 2)
		if tabUnderlineTween then
			tabUnderlineTween:Cancel()
			tabUnderlineTween = nil
		end
		if player:GetAttribute("VFReducedMotion") == true then
			tabUnderline.Position = targetPos
			tabUnderline.Size = targetSize
		else
			tabUnderlineTween = TweenService:Create(
				tabUnderline,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = targetPos, Size = targetSize }
			)
			tabUnderlineTween:Play()
		end
	end
	local destinationButton = navButtons[state.destination]
	for i, id in navOrder do
		local button = navButtons[id]
		local previous = navButtons[navOrder[i - 1]]
		local nextButton = navButtons[navOrder[i + 1]]
		button.NextSelectionLeft = previous
		button.NextSelectionRight = nextButton
		button.NextSelectionUp = nil
		button.NextSelectionDown = nil
	end
	local selected = GuiService.SelectedObject
	local hasValidSelection = selected ~= nil
		and selected:IsDescendantOf(gui)
		and selected.Visible
		and selected.Selectable
	if
		destinationButton
		and menuOpen
		and gui.Enabled
		and UserInputService.GamepadEnabled
		and destinationButton.Selectable
		and not hasValidSelection
	then
		GuiService.SelectedObject = destinationButton
	end
end

-- Build navigation buttons once.
do
	local navLayout = Components.List(nav, 8, Enum.FillDirection.Vertical)
	navLayout.Parent = nav
	for index, destination in MenuData.Destinations do
		navOrder[index] = destination.id
		local button = Components.Button(nav, {
			text = "  " .. destination.label,
			size = UDim2.new(1, 0, 0, 44),
			left = false,
			accent = if destination.primary then MenuTheme.Color.Amber else MenuTheme.Color.Line,
			textSize = 13,
			name = "Nav_" .. destination.id,
			onActivate = function()
				navigate(destination.id)
			end,
			onHover = function()
				AudioBus.Cue("hover", "Interface")
			end,
		})
		button.LayoutOrder = index
		local corner = button:FindFirstChildOfClass("UICorner")
		if corner then
			corner:Destroy()
		end
		button.AutoButtonColor = false
		local indicator = Instance.new("Frame")
		indicator.Name = "Current"
		indicator.BackgroundColor3 = hex(MenuTheme.Color.Amber)
		indicator.BorderSizePixel = 0
		indicator.Parent = button
		navButtons[destination.id] = button
	end
end

-- The context is a live view: layout and lowGraphics change with the viewport
-- and the graphics preset, so they are resolved through a metatable.
ctx = setmetatable({
	state = state,
	profile = readProfile,
	setting = function(id: string)
		local value = player:GetAttribute(id)
		if value == nil then
			return DEFAULTS[id]
		end
		return value
	end,
	queueEnabled = queueEnabled,
	placeMap = placeMap,
	textScale = textScale,
	colorblind = colorblind,
	gamepadBinding = Inputs.gamepadKey,
	bindings = function()
		local out: { [string]: string } = {}
		for name in Inputs.snapshot() do
			local key = Inputs.current(name)
			if key then
				out[name] = key.Name
			end
		end
		return out
	end,
	actions = {
		navigate = navigate,
		turn = function(delta: number)
			if stage then
				stage.turn(delta)
			end
		end,
		preview = function(id: string)
			local op = MenuData.Operator(id)
			if stage and op and stage.operator ~= id then
				stage.setOperator(id, op.accent)
			end
		end,
		playlist = function(id: string)
			send("Playlist", id)
		end,
		trial = function(id: string)
			send("TrialWeapon", id)
		end,
		build = function(code: number)
			if stage then
				stage.mount(code)
			end
			if (player:GetAttribute("VFArcBuild") or 0) ~= code then
				send("SetArcBuild", code)
			end
		end,
		selectOperator = selectOperator,
		selectWeapon = function(weaponId: string)
			local weapon = MenuData.Weapon(weaponId)
			if weapon then
				state.activeSlot = weapon.slot
				send("SetActiveSlot", weapon.slot)
				sound("hover")
			end
		end,
		deploy = deploy,
		queue = function(action: string)
			if not queueEnabled() then
				say("Matchmaking is not active yet.")
				return
			end
			send(if action == "cancel" then "CancelQueue" else "Queue")
			sound("queue")
		end,
		setting = setSetting,
		toast = say,
	},
}, {
	__index = function(_self: any, key: string): any
		if key == "layout" then
			return layout
		end
		if key == "lowGraphics" then
			return player:GetAttribute("VFGraphicsPreset") == "Low"
		end
		return nil
	end,
})

-- Input lock and camera ------------------------------------------------------
type CameraSave = { cameraType: Enum.CameraType, fov: number, frame: CFrame, focus: CFrame }
local cameraSave: CameraSave? = nil
local anchoredRoot: BasePart? = nil
local rootWasAnchored = false
local savedCore: { [Enum.CoreGuiType]: boolean } = {}
local soloHidden: { [Enum.CoreGuiType]: boolean } = {}
local joinListener = Players.PlayerAdded:Connect(function()
	for kind in soloHidden do
		if menuOpen then
			savedCore[kind] = true
		else
			pcall(function()
				StarterGui:SetCoreGuiEnabled(kind, true)
			end)
		end
	end
	table.clear(soloHidden)
end)

local savedTouchControls = true
local function disableCore()
	savedTouchControls = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	for _, coreType in
		{
			Enum.CoreGuiType.Backpack,
			Enum.CoreGuiType.Chat,
			Enum.CoreGuiType.Health,
			Enum.CoreGuiType.PlayerList,
			Enum.CoreGuiType.EmotesMenu,
		}
	do
		local ok, enabled = pcall(function()
			return StarterGui:GetCoreGuiEnabled(coreType)
		end)
		if ok then
			savedCore[coreType] = enabled
		end
		pcall(function()
			StarterGui:SetCoreGuiEnabled(coreType, false)
		end)
	end
	-- Hide the Roblox top bar buttons so they do not cover the brand strip.
	pcall(function()
		StarterGui:SetCore("TopbarEnabled", false)
	end)
end

local function restoreCore()
	GuiService.TouchControlsEnabled = savedTouchControls
	for coreType, enabled in savedCore do
		pcall(function()
			-- Keep the minimap clear in a solo Studio preview.
			local solo = RunService:IsStudio() and #Players:GetPlayers() == 1
			local overlays = coreType == Enum.CoreGuiType.Chat or coreType == Enum.CoreGuiType.PlayerList
			if solo and overlays and enabled then
				soloHidden[coreType] = true
			end
			StarterGui:SetCoreGuiEnabled(coreType, enabled and not (solo and overlays))
		end)
	end
	table.clear(savedCore)
	pcall(function()
		StarterGui:SetCore("TopbarEnabled", true)
	end)
end

local function freezeCharacter(frozen: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = humanoid and humanoid.RootPart
	if frozen then
		if rootPart and not anchoredRoot then
			anchoredRoot = rootPart
			rootWasAnchored = rootPart.Anchored
			rootPart.Anchored = true
		end
		if humanoid then
			humanoid:Move(Vector3.zero, false)
		end
	elseif anchoredRoot then
		if anchoredRoot.Parent then
			anchoredRoot.Anchored = rootWasAnchored
		end
		anchoredRoot = nil
	end
end

local rendering = false

local function startRender()
	if rendering then
		return
	end
	rendering = true
	RunService:BindToRenderStep("VF_MenuCamera", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
		local camera = workspace.CurrentCamera
		if not menuOpen or not camera then
			return
		end
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		if stage then
			stage.update(dt, state.destination)
		end
		lobbyTime += dt
		if player:GetAttribute("VFReducedMotion") ~= true and player:GetAttribute("VFGraphicsPreset") ~= "Low" then
			local sway = CFrame.new(math.sin(lobbyTime * 0.45) * 0.08, math.cos(lobbyTime * 0.35) * 0.05, 0)
			camera.CFrame *= sway
		end
		if os.clock() >= toastUntil and toast.Text ~= "" then
			toast.Text = ""
		end
	end)
end

local function stopRender()
	if rendering then
		RunService:UnbindFromRenderStep("VF_MenuCamera")
		rendering = false
	end
end

local function openMenu()
	if menuOpen or destroyed then
		return
	end
	menuOpen = true
	player:SetAttribute("VFMenuOpen", true)
	send("ReturnLobby", nil)
	-- Reset the existing table so ctx.state and the UI keep the same reference.
	state.destination = "play"
	table.clear(state.history)
	state.queue = readProfile().queue
	local profile = readProfile()
	state.operator = profile.operator
	state.owned = table.clone(profile.owned)
	gui.Enabled = true
	Inputs.setContext("Menu")
	freezeCharacter(true)
	disableCore()
	task.delay(0.8, function()
		if menuOpen then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
			end)
		end
	end)
	local camera = workspace.CurrentCamera
	if camera then
		cameraSave =
			{ cameraType = camera.CameraType, fov = camera.FieldOfView, frame = camera.CFrame, focus = camera.Focus }
		camera.CameraType = Enum.CameraType.Scriptable
	end
	stage = LobbyStage.Build()
	local operator = MenuData.Operator(readProfile().operator)
	if operator then
		stage.setOperator(operator.id, operator.accent)
	end
	stage.setLow(player:GetAttribute("VFGraphicsPreset") == "Low")
	if not lobbyDof then
		local existing = Lighting:FindFirstChild("VF_LobbyDepthOfField")
		if existing and existing:IsA("DepthOfFieldEffect") then
			lobbyDof = existing
		else
			local created = Instance.new("DepthOfFieldEffect")
			created.Name = "VF_LobbyDepthOfField"
			created.Parent = Lighting
			lobbyDof = created
		end
	end
	if lobbyDof then
		lobbyDofSaved = {
			enabled = lobbyDof.Enabled,
			focusDistance = lobbyDof.FocusDistance,
			inFocusRadius = lobbyDof.InFocusRadius,
			farIntensity = lobbyDof.FarIntensity,
		}
		lobbyDof.FocusDistance = 12
		lobbyDof.InFocusRadius = 18
		lobbyDof.FarIntensity = 0.45
		lobbyDof.NearIntensity = 0
		lobbyDof.Enabled = player:GetAttribute("VFGraphicsPreset") ~= "Low"
	end
	fadePush.Visible = false
	fadePush.BackgroundTransparency = 1
	lobbyTime = 0
	music = AudioBus.Music()
	ambience = AudioBus.Ambience()
	startRender()
	rebuild()
end

closeMenu = function()
	if not menuOpen then
		return
	end
	menuOpen = false
	player:SetAttribute("VFMenuReplay", nil)
	stopRender()
	gui.Enabled = false
	clearToasts()
	if deployHandle then
		deployHandle.destroy()
		deployHandle = nil
	end
	if stage then
		stage.destroy()
		stage = nil
	end
	if music then
		music:Destroy()
		music = nil
	end
	if ambience then
		ambience:Destroy()
		ambience = nil
	end
	if cameraSave then
		local camera = workspace.CurrentCamera
		if camera then
			camera.CameraType = cameraSave.cameraType
			camera.FieldOfView = cameraSave.fov
			camera.CFrame = cameraSave.frame
			camera.Focus = cameraSave.focus
		end
		cameraSave = nil
	end
	if lobbyDof then
		if lobbyDofSaved then
			lobbyDof.Enabled = lobbyDofSaved.enabled
			lobbyDof.FocusDistance = lobbyDofSaved.focusDistance
			lobbyDof.InFocusRadius = lobbyDofSaved.inFocusRadius
			lobbyDof.FarIntensity = lobbyDofSaved.farIntensity
			lobbyDofSaved = nil
		else
			lobbyDof.Enabled = false
		end
	end
	fadePush.Visible = false
	fadePush.BackgroundTransparency = 1
	freezeCharacter(false)
	restoreCore()
	GuiService.SelectedObject = nil
	player:SetAttribute("VFMenuOpen", false)
	Inputs.setContext("Training")
end

-- Keyboard shortcuts. Gamepad focus uses GuiService.SelectedObject.
local function moveFocus(step: number)
	local current = GuiService.SelectedObject
	local list: { GuiObject } = {}
	for _, id in navOrder do
		table.insert(list, navButtons[id])
	end
	local index = 0
	for i, button in list do
		if button == current then
			index = i
			break
		end
	end
	local nextIndex = MenuState.FocusIndex(index, step, #list)
	if nextIndex > 0 then
		GuiService.SelectedObject = list[nextIndex]
	end
end

local shortcuts = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
}
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if not menuOpen or destroyed then
		return
	end
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.UserInputType == Enum.UserInputType.Gamepad1 then
		-- Native gamepad selection handles D-pad and A/B. Only add shoulder tabs.
		if input.KeyCode == Enum.KeyCode.ButtonL1 then
			moveFocus(-1)
		elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
			moveFocus(1)
		end
		return
	end
	if processed then
		return
	end
	local key = input.KeyCode
	local index = table.find(shortcuts, key)
	if key == Enum.KeyCode.Up or key == Enum.KeyCode.W then
		moveFocus(-1)
	elseif key == Enum.KeyCode.Down or key == Enum.KeyCode.S then
		moveFocus(1)
	elseif index then
		if navOrder[index] then
			navigate(navOrder[index])
		end
	elseif key == Enum.KeyCode.Backspace then
		if state.destination ~= "play" then
			MenuState.Back(state)
			rebuild()
		end
	elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
		local selected = GuiService.SelectedObject
		if selected and selected.Visible then
			Components.Invoke(selected)
		end
	end
end)

-- Keep the character frozen if it respawns while the menu is open.
player.CharacterAdded:Connect(function()
	if menuOpen then
		task.defer(function()
			if menuOpen then
				anchoredRoot = nil
				freezeCharacter(true)
			end
		end)
	end
end)

-- React to server profile and queue changes.
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("VF_Menu", 15)
	if remote and remote:IsA("RemoteEvent") then
		local listener = remote.OnClientEvent:Connect(function(reason)
			if reason == "Unavailable" then
				rejected = true
				say("Match full or ending. Try again shortly.")
			end
		end)
		script.Destroying:Once(function()
			listener:Disconnect()
		end)
	end
end)
local queuedRefresh = false
local function scheduleRefresh()
	if queuedRefresh or not menuOpen then
		return
	end
	queuedRefresh = true
	task.defer(function()
		queuedRefresh = false
		if not menuOpen then
			return
		end
		local profile = readProfile()
		state.queue = profile.queue
		if MenuState.Owns(state, profile.operator) then
			state.operator = profile.operator
		end
		if stage then
			local operator = MenuData.Operator(profile.operator)
			if operator and stage.operator ~= operator.id then
				stage.setOperator(operator.id, operator.accent)
			end
		end
		rebuild()
	end)
end
for _, attribute in
	{
		"VFLevel",
		"VFXP",
		"VFCredits",
		"VFMatches",
		"VFShots",
		"VFHits",
		"VFOperator",
		"VFQueue",
		"VFPrimary",
		"VFSecondary",
	}
do
	player:GetAttributeChangedSignal(attribute):Connect(scheduleRefresh)
end

player:GetAttributeChangedSignal("VFPlaylist"):Connect(scheduleRefresh)
for _, key in { "VFMap", "VFPracticeAvailable", "VFRotationMap", "VFMatchMode", "VFPvP" } do
	ReplicatedStorage:GetAttributeChangedSignal(key):Connect(scheduleRefresh)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if menuOpen then
		rebuild()
	end
end)

player.CharacterRemoving:Connect(function()
	if menuOpen then
		anchoredRoot = nil
	end
end)

-- Startup handshake for the ReplicatedFirst loading screen.
local function announceReady()
	local readyValue = Instance.new("BoolValue")
	readyValue.Name = "VF_MenuReady"
	readyValue.Parent = playerGui
end

openMenu()
announceReady()
if player:GetAttribute("VFAutoOpen") == false then
	closeMenu()
end

-- The menu reopens from gameplay. Gameplay uses M for the map, so the keyboard
-- key is F2 during training; gamepad uses Start and touch uses the HUD button.
-- Every entry point shares these guards so they can never double-open.
local menuKeys = { Enum.KeyCode.F2, Enum.KeyCode.ButtonStart, Enum.KeyCode.ButtonSelect }

local pause, dismissPause = require(script.Parent.LeaveMatch)(send)
local function tryOpenMenu()
	if menuOpen or destroyed then
		return
	end
	if UserInputService:GetFocusedTextBox() then
		return
	end
	pause()
end

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed or not table.find(menuKeys, input.KeyCode) then
		return
	end
	tryOpenMenu()
end)

local touch = Inputs.touch
if touch then
	touch.Menu.Activated:Connect(tryOpenMenu)
end

-- Lobby lifecycle: the menu is the lobby, so it is open exactly when the
-- player is not deployed. Deploying closes it; the server clearing
-- VFDeployReady (match end, return to lobby) reopens it, and Harbor handles
-- its own respawns. A deploy in flight owns the transition and is never
-- interrupted.
local results = false
ReplicatedStorage:GetAttributeChangedSignal("VFMatchPhase"):Connect(function()
	if
		player:GetAttribute("VFDeployReady") == "DeadHarbor"
		and ReplicatedStorage:GetAttribute("VFMatchPhase") == "Results"
	then
		results = true
	end
end)
local function reconcileMenu()
	if not player:GetAttribute("VFDeployReady") then
		dismissPause()
	elseif menuOpen and not deployHandle and player:GetAttribute("VFDeployReady") == "DeadHarbor" then
		deploy("DeadHarbor")
		return
	end
	local action =
		MenuState.MenuAction(player:GetAttribute("VFDeployReady") ~= nil, menuOpen, deployHandle ~= nil, destroyed)
	if action == "open" then
		player:SetAttribute("VFMenuReplay", results)
		results = false
		openMenu()
	elseif action == "close" then
		closeMenu()
	end
end

player:GetAttributeChangedSignal("VFDeployReady"):Connect(reconcileMenu)

local function watchCharacter(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		humanoid = character:WaitForChild("Humanoid", 10)
	end
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Died:Connect(function()
		-- Relay and TDM both respawn through TrainingSession. Returning to
		-- the lobby here would clear deployment and interrupt the round.
		if destroyed or deployHandle or player:GetAttribute("VFDeployReady") == "DeadHarbor" then
			return
		end
		-- openMenu also asks the server to clear the deployment.
		openMenu()
	end)
end

player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	task.spawn(watchCharacter, player.Character)
end

script.Destroying:Connect(function()
	destroyed = true
	dismissPause()
	joinListener:Disconnect()
	if menuOpen then
		closeMenu()
	end
	stopRender()
	if stage then
		stage.destroy()
		stage = nil
	end
	if deployHandle then
		deployHandle.destroy()
		deployHandle = nil
	end
	if music then
		music:Destroy()
	end
	if ambience then
		ambience:Destroy()
	end
	gui:Destroy()
end)

return {
	open = openMenu,
	close = closeMenu,
	gui = gui,
}
