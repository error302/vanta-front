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
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("shared")
local MobileLayout = require(shared:WaitForChild("MobileLayout"))
local MenuTheme = require(shared:WaitForChild("Config"):WaitForChild("MenuTheme"))
local MenuData = require(shared:WaitForChild("MenuData"))
local MenuState = require(shared:WaitForChild("MenuState"))
local RankData = require(shared:WaitForChild("RankData"))
local ProfileSchema = require(shared:WaitForChild("ProfileSchema"))
local Components = require(script.Parent.Components)
local RankBadge = require(script.Parent.RankBadge)
local Screens = require(script.Parent.Screens)
local LobbyStage = require(script.Parent.LobbyStage)
local PartyRoster = require(script.Parent.PartyRoster)
local DeployScreen = require(script.Parent.DeployScreen)
local AudioBus = require(script.Parent.AudioBus)
local CameraPolicy = require(script.Parent.Parent:WaitForChild("CameraPolicy"))
local Inputs = require(script.Parent.Parent:WaitForChild("Inputs"))
local GameAudio = require(script.Parent.Parent:WaitForChild("GameAudio"))
local MouseLook = require(script.Parent.Parent:WaitForChild("MouseLook"))

local player = Players.LocalPlayer
local partyRoster = PartyRoster.new(player)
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

-- One source for setting defaults: the same pure schema the server validates
-- and saves, so a client default can never disagree with a stored profile.
local DEFAULTS: { [string]: any } = ProfileSchema.DefaultSettings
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

-- Saved key remaps arrive as VFBind_<action> attributes. Apply them silently
-- so the client does not echo the server's own values back as a new save.
local function applySavedBindings(): boolean
	local map: { [string]: Enum.KeyCode } = {}
	for name, value in player:GetAttributes() do
		if string.sub(name, 1, 7) == "VFBind_" and typeof(value) == "string" then
			local key = (Enum.KeyCode :: any)[value]
			if key then
				map[string.sub(name, 8)] = key
			end
		end
	end
	if next(map) then
		Inputs.apply(map)
		return true
	end
	return false
end

-- Attributes can replicate just after this script starts, so retry once.
if not applySavedBindings() then
	task.delay(3, applySavedBindings)
end
Inputs.remapped:Connect(function()
	local payload: { [string]: string } = {}
	for name, key in Inputs.snapshot() do
		payload[name] = key.Name
	end
	send("SaveRemaps", payload)
end)

local function state_(): MenuState.State
	local profile = readProfile()
	return MenuState.New(profile.operator, table.clone(profile.owned))
end

local state: MenuState.State = state_()
-- Assigned after the UI helpers exist; the rank badge closes over it now.
local navigate: (string) -> ()
-- Snapshot of the last finished match. The server resets the live attributes
-- when it returns everyone to the lobby, so the results card must read this
-- copy, not ReplicatedStorage.
local lastResult: { [string]: any }? = nil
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
gui:SetAttribute("VFFocusRing", false)
gui.Parent = playerGui
-- Continue the header behind the native controls without moving interactive UI.
gui.ClipToDeviceSafeArea = false
local cap = Instance.new("Frame")
cap.Name = "TopMatte"
cap.BorderSizePixel = 0
cap.BackgroundColor3 = hex(MenuTheme.Color.Void)
-- Tall enough to cover the full 134 px Roblox top bar inset at 1744x936.
cap.Size = UDim2.new(1, 240, 0, 220)
cap.Position = UDim2.fromOffset(-120, -220)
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
backdrop.Position = UDim2.fromOffset(-120, -140)
backdrop.Size = UDim2.new(1, 240, 1, 220)
backdrop.Parent = root
-- A soft edge gradient keeps the 3D lobby readable behind the UI.
local shade = Instance.new("UIGradient")
shade.Rotation = 0
shade.Color = ColorSequence.new(hex(MenuTheme.Color.Void), hex(MenuTheme.Color.Backdrop))
shade.Parent = backdrop
local headerShade = Components.Frame(root, {
	name = "HeaderWash",
	size = UDim2.new(1, 240, 0, 240),
	position = UDim2.fromOffset(-120, -100),
	color = "040914",
})
local headerFade = Instance.new("UIGradient")
headerFade.Rotation = 90
headerFade.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.25),
	NumberSequenceKeypoint.new(0.53, 0.10),
	NumberSequenceKeypoint.new(0.78, 0.40),
	NumberSequenceKeypoint.new(1, 1),
})
headerFade.Parent = headerShade

local topBar = Components.Frame(root, {
	size = UDim2.fromOffset(100, 40),
	position = UDim2.fromOffset(0, 0),
	color = MenuTheme.Color.Glass,
	transparency = MenuTheme.Chrome.HeaderTransparency,
	name = "TopBar",
})
-- Blend the dark background of the official shield and lettering into the header.
topBar.BackgroundColor3 = Color3.new(1, 1, 1)
topBar.BackgroundTransparency = 0
local headerTint = Instance.new("UIGradient")
headerTint.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("050607")),
	ColorSequenceKeypoint.new(0.15, hex("080A0D")),
	ColorSequenceKeypoint.new(0.35, hex(MenuTheme.Color.Glass)),
	ColorSequenceKeypoint.new(1, hex(MenuTheme.Color.Glass)),
})
headerTint.Parent = topBar
Components.Corner(topBar, 2)
local topBarStroke = Instance.new("UIStroke")
topBarStroke.Color = Color3.fromRGB(70, 78, 88)
topBarStroke.Transparency = 0.82
topBarStroke.Thickness = 1
topBarStroke.Parent = topBar
local logo = require(shared:WaitForChild("VantaLogo"))
local brandMark = logo(topBar, { iconOnly = true })
brandMark.Name = "BrandMark"
local brandLabel = logo(topBar, { wordmark = true })
brandLabel.Name = "Brand"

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
local rankBadge = RankBadge.Build(topBar, layout, function()
	navigate("career")
end)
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

local studioCredit = Components.Frame(root, {
	size = UDim2.fromOffset(168, 22),
	position = UDim2.new(0.5, 0, 1, -10),
	anchor = Vector2.new(0.5, 1),
	color = MenuTheme.Color.Void,
	transparency = 1,
	name = "StudioCredit",
})
-- The game logo is already in the masthead. Keep the footer as a stable
-- studio wordmark, without a second async image that can show a checkerboard.
Components.Label(studioCredit, {
	text = "error302 STUDIOS",
	size = UDim2.fromScale(1, 1),
	color = MenuTheme.Color.Muted,
	font = MenuTheme.Font.Mono,
	textSize = 10,
	align = Enum.TextXAlignment.Center,
	name = "StudioWord",
})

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
	profileLabel.Text = string.format("%s  /  %d CR", player.DisplayName, profile.credits)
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
	local chrome = MenuTheme.ChromeLayout(safeW, safeH)
	local margin = chrome.margin
	local wide = chrome.wide
	local h = chrome.topBar
	layout.topBar = h
	topBar.Size = UDim2.new(1, -2 * margin, 0, h)
	topBar.Position = UDim2.fromOffset(margin, 6)
	brandMark.Size = UDim2.fromOffset(h - 10, h - 10)
	brandMark.Position = UDim2.fromOffset(6, 5)
	local brandWidth = math.clamp(math.round(h * 1.9), 72, 148)
	local logoWidth = h + 4
	brandLabel.Position = UDim2.fromOffset(logoWidth, 0)
	brandLabel.Size = UDim2.fromOffset(brandWidth, h)
	local badge = rankBadge.layout(layout)
	local left = if wide then logoWidth + brandWidth + 8 else 0
	local right = if wide then badge + 28 else 0
	local room = safeW - 2 * margin - left - right
	local wordmark = MenuState.BrandText(safeW, room)
	brandLabel.Visible = wordmark ~= nil and (wide or safeW >= logoWidth + brandWidth + badge + margin * 2 + 24)
	local profileWidth = math.clamp(room - 860 * s, 0, 180 * s)
	if not wide then
		profileWidth = math.max(0, safeW - 2 * margin - badge - h - 158)
	end
	profileLabel.Visible = profileWidth >= 96
	profileLabel.Size = UDim2.fromOffset(profileWidth, h)
	profileLabel.AnchorPoint = Vector2.new(1, 0)
	profileLabel.Position = UDim2.new(1, -badge - 24, 0, 0)
	profileLabel.TextSize = math.clamp(math.round(14 * s), 12, 16)
	profileLabel.TextXAlignment = Enum.TextXAlignment.Right
	profileLabel.TextTruncate = Enum.TextTruncate.AtEnd
	local navH = chrome.navH
	nav.Position = UDim2.fromOffset(margin + left, if wide then 6 else h + chrome.stackGap)
	nav.Size = UDim2.fromOffset(room - (if wide and profileLabel.Visible then profileWidth + 8 else 0), navH)
	local lobby = state.destination == "play"
	local topSpace = GuiService.TopbarInset
	local safeTop = GuiService:GetGuiInset().Y
	local rightBound = math.min(topSpace.Max.X, safeW)
	local free = rightBound - topSpace.Min.X
	local lift = if lobby then MobileLayout.lobbyLift(safeW, safeH, math.min(safeTop, topSpace.Height), free) else 0
	if lift > 0 then
		local bandWidth = free - 8
		topBar.Position = UDim2.fromOffset(topSpace.Min.X + 4, topSpace.Min.Y - safeTop + (topSpace.Height - h) * 0.5)
		topBar.Size = UDim2.fromOffset(bandWidth, h)
		brandLabel.Visible = bandWidth >= badge + brandWidth + logoWidth + 22
		local space = bandWidth - badge - brandWidth - logoWidth - 38
		profileLabel.Visible = space > 102
		profileLabel.Size = UDim2.fromOffset(math.max(0, space), h)
		nav.Position = UDim2.fromOffset(margin, h + chrome.stackGap - lift)
	end
	headerShade.Visible = lobby
	cap.BackgroundTransparency = if lobby then 1 else 0
	headerShade.Size = UDim2.new(1, 240, 0, chrome.contentY - lift + 114)
	topBar.BackgroundTransparency = if lobby then 1 else 0
	topBarStroke.Enabled = not lobby
	nav.BackgroundTransparency = if wide or lobby then 1 else 0.16
	local strip = nav:FindFirstChildOfClass("UIListLayout")
	if strip then
		strip.FillDirection = Enum.FillDirection.Horizontal
		strip.Padding = UDim.new(0, 8)
	end
	for _, id in navOrder do
		local button = navButtons[id]
		button.Size = UDim2.new(1 / #navOrder, -6, 1, 0)
		button.TextSize = math.clamp(math.round(18 * s), if safeW < 580 then 12 else 13, 20)
	end
	local y = chrome.contentY - lift
	local bottomSafe = chrome.bottomSafe
	content.Position = UDim2.fromOffset(margin, y)
	content.Size = UDim2.new(1, -2 * margin, 1, -y - bottomSafe)
	toast.Position = UDim2.new(0.5, 0, 1, -18)
	toast.Size = UDim2.new(math.min(0.9, 0.6), 0, 0, 26)
	toast.TextSize = MenuTheme.TextSize(12, s, textScale())
	studioCredit.Visible = safeW >= 560 and safeH >= 340
	studioCredit.Size = UDim2.fromOffset(if safeW >= 760 then 176 else 152, 22)
	studioCredit.Position = UDim2.new(0.5, 0, 1, -10)
end

local function clearToasts()
	toast.Text = ""
	toastUntil = 0
end

local function focusDestination(id: string)
	local target: GuiObject? = navButtons[id]
	if not target and id == "career" then
		local badgeButton = topBar:FindFirstChild("RankBadge", true)
		if badgeButton and badgeButton:IsA("TextButton") then
			target = badgeButton
		end
	end
	if target and target.Visible and target.Selectable then
		GuiService.SelectedObject = target
	end
end

local function goBack()
	if state.destination == "play" then
		local close = content:FindFirstChild("CloseFriends", true) or content:FindFirstChild("ClosePlaylist", true)
		if close and close:IsA("GuiButton") then
			Components.Invoke(close)
		end
		return
	end
	MenuState.Back(state)
	sound("back")
	rebuild()
	-- Returning from a page restores gamepad/keyboard focus to the owning tab.
	-- Mouse users keep the amber underline only; a restored SelectedObject
	-- painted a gold PLAY box after BACK.
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad or gui:GetAttribute("VFFocusRing") == true then
		focusDestination(state.destination)
	else
		GuiService.SelectedObject = nil
	end
end

navigate = function(id: string)
	if state.destination == "play" and id == "play" then
		goBack()
		return
	end
	if state.destination == id or not MenuState.Select(state, id) then
		return
	end
	state.playlistExpanded = false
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

local function persistSetting(id: string)
	send("SaveSetting", { id = id, value = player:GetAttribute(id) })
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
		persistSetting(id)
		return
	end
	if id == "VFMenuPerspective" then
		-- Matches the three perspective rows in SETTINGS.
		local list = { "TPS", "FPS", "Fists" }
		local index = table.find(list, if typeof(current) == "string" then current else "TPS") or 1
		local nextIndex = (index - 1 + direction) % #list + 1
		player:SetAttribute(id, list[nextIndex])
		sound("confirm")
		persistSetting(id)
		return
	end
	if id == "VFReducedMotion" or id == "VFColorblind" then
		-- Minus sets OFF and plus sets ON, so the stepper never flips backwards.
		player:SetAttribute(id, direction > 0)
		sound("confirm")
		persistSetting(id)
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
	persistSetting(id)
end

local closeMenu: () -> ()

local rejected: string? = nil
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
			name = if rotation then rotation.name elseif harbor then map.name else "Foundry",
			mode = if versus then spec.label elseif harbor then "SOLO RELAY" else "PRACTICE",
			objective = if versus then spec.objective
				elseif harbor then "Capture three relays. Hold each pad for two seconds."
				else map.objective,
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
	rejected = nil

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
				handle.fail(rejected)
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
		-- The reference marks the active tab with the amber underline only.
		button.BackgroundTransparency = 1
		button.TextStrokeTransparency = if state.destination == "play" then 0.55 else 1
		local indicator = button:FindFirstChild("Current") :: Frame
		indicator.Visible = false
		button.BackgroundColor3 = hex("10141A")
		button.TextColor3 = hex(if active then MenuTheme.Color.Amber else MenuTheme.Color.Text)
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = hex(MenuTheme.Color.Amber)
			local showFocus = GuiService.SelectedObject == button
				and (
					UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
					or gui:GetAttribute("VFFocusRing") == true
				)
			stroke.Transparency = if showFocus then 0.15 else 1
			stroke.Thickness = 1
		end
		local label = MenuData.NavLabel(id)
		button.Text = if layout.width < 650 then MenuData.ShortNavLabel(id) else label
		button.TextXAlignment = Enum.TextXAlignment.Center
	end
	shade.Transparency = if (
			state.destination == "operators"
			or state.destination == "play"
			or state.destination == "loadout"
		)
		then NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.03),
			NumberSequenceKeypoint.new(0.23, 0.16),
			NumberSequenceKeypoint.new(0.40, 0.93),
			NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(0.67, 0.86),
			NumberSequenceKeypoint.new(0.84, 0.28),
			NumberSequenceKeypoint.new(1, 0.06),
		})
		else NumberSequence.new(0.04, 0.14)
	if state.destination ~= "operators" then
		ctx.actions.preview(readProfile().operator)
	end
	Screens.Build(state.destination, content, ctx, rebuild)
	local activeBtn = navButtons[state.destination]
	-- CAREER is reached from the rank badge, so no tab is active there.
	tabUnderline.Visible = activeBtn ~= nil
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
	for index, id in MenuData.PrimaryTabs do
		local label = MenuData.NavLabel(id)
		navOrder[index] = id
		local button = Components.Button(nav, {
			text = "  " .. label,
			size = UDim2.new(1, 0, 0, 44),
			left = false,
			accent = if id == "play" then MenuTheme.Color.Amber else MenuTheme.Color.Line,
			textSize = 13,
			name = "Nav_" .. id,
			onActivate = function()
				navigate(id)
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
		navButtons[id] = button
	end
end

-- The context is a live view: layout and lowGraphics change with the viewport
-- and the graphics preset, so they are resolved through a metatable.
ctx = setmetatable({
	state = state,
	profile = readProfile,
	party = partyRoster.get,
	setting = function(id: string)
		local value = player:GetAttribute(id)
		if value == nil then
			return DEFAULTS[id]
		end
		return value
	end,
	queueEnabled = queueEnabled,
	placeMap = placeMap,
	lastResult = function()
		return lastResult
	end,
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
		back = goBack,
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
		vote = function(id: number, map: string)
			send("MapVote", { id = id, map = map })
		end,
		queue = function(action: string, modeId: string?)
			if not queueEnabled() then
				say("Matchmaking is not active yet.")
				return
			end
			send(if action == "cancel" then "CancelQueue" else "Queue", modeId)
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
		local userInput = UserInputService
		if userInput.MouseIconEnabled ~= true then
			userInput.MouseIconEnabled = true
		end
		if userInput.MouseBehavior ~= Enum.MouseBehavior.Default then
			userInput.MouseBehavior = Enum.MouseBehavior.Default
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
	state.playlistExpanded = false
	table.clear(state.history)
	state.queue = readProfile().queue
	local profile = readProfile()
	state.operator = profile.operator
	state.owned = table.clone(profile.owned)
	gui.Enabled = true
	Inputs.setContext("Menu")
	freezeCharacter(true)
	disableCore()
	MouseLook.release()
	local userInput = game:GetService("UserInputService")
	userInput.MouseIconEnabled = true
	userInput.MouseBehavior = Enum.MouseBehavior.Default
	task.delay(0.8, function()
		if menuOpen then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
			end)
		end
	end)
	local camera = workspace.CurrentCamera
	if camera then
		cameraSave = {
			cameraType = CameraPolicy.MenuRestoreType(
				camera.CameraType,
				Enum.CameraType.Custom,
				Enum.CameraType.Scriptable
			),
			fov = camera.FieldOfView,
			frame = camera.CFrame,
			focus = camera.Focus,
		}
		camera.CameraType = Enum.CameraType.Scriptable
	end
	stage = LobbyStage.Build()
	stage.setParty(partyRoster.get().members)
	local operator = MenuData.Operator(readProfile().operator)
	if operator then
		stage.setOperator(operator.id, operator.accent)
	end
	stage.setLow(player:GetAttribute("VFGraphicsPreset") == "Low")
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
	fadePush.Visible = false
	fadePush.BackgroundTransparency = 1
	freezeCharacter(false)
	restoreCore()
	GuiService.SelectedObject = nil
	player:SetAttribute("VFMenuOpen", false)
	Inputs.setContext("Training")
	-- TrainingView / MouseLook reacquire look on the next frame. Leave the
	-- cursor visible until that lock lands so a return never sticks in menu mode.
	local userInput = game:GetService("UserInputService")
	if userInput.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		userInput.MouseIconEnabled = false
		userInput.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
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
	if
		input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.MouseButton2
		or input.UserInputType == Enum.UserInputType.Touch
	then
		gui:SetAttribute("VFFocusRing", false)
	elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
		gui:SetAttribute("VFFocusRing", true)
		-- Native gamepad selection handles D-pad and A/B. Only add shoulder tabs.
		if input.KeyCode == Enum.KeyCode.ButtonL1 then
			moveFocus(-1)
		elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
			moveFocus(1)
		elseif input.KeyCode == Enum.KeyCode.ButtonB and not processed then
			goBack()
		end
		return
	end
	if processed then
		return
	end
	local key = input.KeyCode
	local index = table.find(shortcuts, key)
	if
		key == Enum.KeyCode.Up
		or key == Enum.KeyCode.Down
		or key == Enum.KeyCode.Left
		or key == Enum.KeyCode.Right
		or key == Enum.KeyCode.Tab
		or key == Enum.KeyCode.Return
		or key == Enum.KeyCode.KeypadEnter
		or key == Enum.KeyCode.Backspace
		or index ~= nil
	then
		gui:SetAttribute("VFFocusRing", true)
	end
	if key == Enum.KeyCode.Up or key == Enum.KeyCode.W then
		moveFocus(-1)
	elseif key == Enum.KeyCode.Down or key == Enum.KeyCode.S then
		moveFocus(1)
	elseif index and navOrder[index] then
		navigate(navOrder[index])
	elseif key == Enum.KeyCode.Seven then
		-- CAREER has no tab; keep a keyboard route to it.
		navigate("career")
	elseif key == Enum.KeyCode.Backspace then
		goBack()
	elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
		local selected = GuiService.SelectedObject
		if selected and selected.Visible and selected:IsDescendantOf(gui) then
			Components.Invoke(selected)
		elseif state.destination == "play" and not deployHandle then
			local button = content:FindFirstChild("Btn_DEPLOY", true)
			if button and button:IsA("GuiButton") then
				Components.Invoke(button)
			end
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
			local message = if reason == "Unavailable" then "Match full or ending. Try again shortly."
				elseif reason == "VoteBusy" then "Arena in use. Join the open vote or try Foundry."
				elseif reason == "VoteTimeout" then "No second player joined. Choose a mode to try again."
				else nil
			if message then
				if deployHandle then
					rejected = message
				end
				say(message)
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
		"VFTrialPrimary",
		"VFSide",
		"VFArcBuild",
	}
do
	player:GetAttributeChangedSignal(attribute):Connect(function()
		-- Armory already redrew these choices. A server echo must not close the active socket.
		if state.destination == "loadout" and (attribute == "VFArcBuild" or attribute == "VFSide" or attribute == "VFTrialPrimary") then
			return
		end
		scheduleRefresh()
	end)
end

player:GetAttributeChangedSignal("VFPlaylist"):Connect(scheduleRefresh)
player:GetAttributeChangedSignal("VFVoteId"):Connect(scheduleRefresh)
for _, key in { "VFMap", "VFPracticeAvailable", "VFVoteMode", "VFRotationMap", "VFMatchMode", "VFPvP" } do
	ReplicatedStorage:GetAttributeChangedSignal(key):Connect(scheduleRefresh)
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(scheduleRefresh)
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
		lastResult = {
			mode = ReplicatedStorage:GetAttribute("VFMatchMode") or "MATCH",
			winner = ReplicatedStorage:GetAttribute("VFMatchWinner") or "",
			lumen = ReplicatedStorage:GetAttribute("VFScoreLumen") or 0,
			vanta = ReplicatedStorage:GetAttribute("VFScoreVanta") or 0,
			kills = player:GetAttribute("VFRoundKills") or 0,
			deaths = player:GetAttribute("VFRoundDeaths") or 0,
		}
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
		-- Every active deployment (Harbor, practice, TDM) respawns through
		-- TrainingSession. Returning to the lobby on death would clear the
		-- deployment and break the practice loop.
		if destroyed or deployHandle or player:GetAttribute("VFDeployReady") ~= nil then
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

-- Read the native party roster only while the lobby is open. A changed roster
-- repaints PLAY, but don't destroy an open Friends/playlist overlay.
task.spawn(function()
	local pending = false
	while not destroyed do
		if menuOpen then
			pending = partyRoster.refresh() or pending
			if stage and not destroyed and menuOpen then
				stage.setParty(partyRoster.get().members)
			end
			if
				pending
				and not destroyed
				and menuOpen
				and state.destination == "play"
				and not content:FindFirstChild("FriendsPanel", true)
				and not content:FindFirstChild("PlaylistOverlay", true)
			then
				pending = false
				rebuild()
			end
		end
		task.wait(4)
	end
end)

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
