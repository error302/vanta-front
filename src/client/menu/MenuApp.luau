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
local EffectLevels = require(shared:WaitForChild("EffectLevels"))
local Components = require(script.Parent.Components)
local RankBadge = require(script.Parent.RankBadge)
local Screens = require(script.Parent.Screens)
local LobbyStage = require(script.Parent.LobbyStage)
local PartyRoster = require(script.Parent.PartyRoster)
local DeployScreen = require(script.Parent.DeployScreen)
local AudioBus = require(script.Parent.AudioBus)
local CameraPolicy = require(script.Parent.Parent:WaitForChild("CameraPolicy"))
local Inputs = require(script.Parent.Parent:WaitForChild("Inputs"))
local MouseLook = require(script.Parent.Parent:WaitForChild("MouseLook"))
local TrialSelection = require(shared:WaitForChild("TrialSelection"))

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
	MenuData.ReadOperators(p, player:GetAttribute("VFOperator"), playerGui:GetAttribute("VFOwnedOperators"))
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
-- Server-confirmed Studio trial preset. Only an accepted selection is shown
-- as equipped; pending and rejected requests never overwrite it.
local trialSelection = TrialSelection.New(
	player:GetAttribute("VFTrialPrimary"),
	player:GetAttribute("VFSide"),
	player:GetAttribute("VFMelee"),
	player:GetAttribute("VFStartSlot")
)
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
-- Rewards place the operator on the right instead of beneath the center opening.
local rewardShade = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.04),
	NumberSequenceKeypoint.new(0.45, 0.14),
	NumberSequenceKeypoint.new(0.59, 0.36),
	NumberSequenceKeypoint.new(0.69, 1),
	NumberSequenceKeypoint.new(0.90, 1),
	NumberSequenceKeypoint.new(1, 0.54),
})
local portraitShade = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.31),
	NumberSequenceKeypoint.new(0.27, 0.94),
	NumberSequenceKeypoint.new(0.5, 1),
	NumberSequenceKeypoint.new(0.73, 0.94),
	NumberSequenceKeypoint.new(1, 0.31),
})
-- A vertical wash follows the portrait stage opening, leaving the live
-- character clear and the floor dark enough to read the tier labels.
local rewardWash = Instance.new("Frame")
rewardWash.Name = "RewardWash"
rewardWash.BackgroundColor3 = hex("040C16")
rewardWash.BorderSizePixel = 0
rewardWash.Size = UDim2.new(1, 240, 1, 110)
rewardWash.Position = UDim2.fromOffset(-120, 0)
rewardWash.Visible = false
rewardWash.Parent = root
local rewardFade = Instance.new("UIGradient")
rewardFade.Rotation = 90
rewardFade.Parent = rewardWash
local ordinaryShade = shade.Transparency
local rewardShadeOn = false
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
	transparency = 1,
	name = "TopBar",
})
local logo = require(shared:WaitForChild("VantaLogo"))
local brandMark = logo(topBar, { iconOnly = true })
brandMark.Name = "BrandMark"
-- Keep the existing emblem. Live type stays sharp at small sizes.
local brandLabel = Components.Label(topBar, {
	text = "VANTA FRONT",
	size = UDim2.fromOffset(128, 38),
	color = "F2F6FB",
})
brandLabel.FontFace = Components.Face(Enum.FontWeight.Bold)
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

local nav = Components.Frame(root, {
	size = UDim2.fromOffset(200, 400),
	position = UDim2.fromOffset(0, 52),
	color = MenuTheme.Color.Panel,
	transparency = 1,
	name = "Nav",
})
local navButtons: { [string]: TextButton } = {}
local gearParts: { Frame } = {}
local gearStroke: UIStroke? = nil
local gearIcon: Frame? = nil
local TAB_GAP = 8
local navOrder = MenuState.VisibleTabs(#MenuData.Products)
Components.List(nav, TAB_GAP, Enum.FillDirection.Horizontal)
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
	profileLabel.Text = if #MenuData.Products > 0
		then string.format("%s  /  %d CR", player.DisplayName, profile.credits)
		else player.DisplayName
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
	brandLabel.TextSize = math.clamp(math.floor(brandWidth / 6.8), 12, 20)
	local badge = rankBadge.layout(layout)
	local left = if wide then logoWidth + brandWidth + 8 else 0
	local right = if wide then badge + 28 else 0
	local room = safeW - 2 * margin - left - right
	local wordmark = MenuState.BrandText(safeW, room)
	brandLabel.Text = wordmark or ""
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
	nav.Position = UDim2.fromOffset(margin + left, if wide then 6 + math.floor((h - navH) / 2) else h + chrome.stackGap)
	nav.Size = UDim2.fromOffset(room - (if wide and profileLabel.Visible then profileWidth + 8 else 0), navH)
	local lobby = state.destination == "play"
	local playlist = lobby and (state.playlistExpanded or player:GetAttribute("VFQueue") == "queued")
	local dedicated = state.destination == "loadout" or state.destination == "settings" or playlist
	content.ZIndex = if dedicated then 4 else 1
	topBar.Visible = not dedicated
	nav.Visible = not dedicated
	headerShade.Visible = not dedicated
	local topSpace = GuiService.TopbarInset
	local safeTop = GuiService:GetGuiInset().Y
	local rightBound = math.min(topSpace.Max.X, safeW)
	local free = rightBound - topSpace.Min.X
	local lift = MobileLayout.lobbyLift(safeW, safeH, math.min(safeTop, topSpace.Height), free)
	if lift > 0 then
		local bandWidth = free - 8
		topBar.Position = UDim2.fromOffset(topSpace.Min.X + 4, topSpace.Min.Y - safeTop + (topSpace.Height - h) * 0.5)
		topBar.Size = UDim2.fromOffset(bandWidth, h)
		brandLabel.Visible = wordmark ~= nil and bandWidth >= badge + brandWidth + logoWidth + 22
		local space = bandWidth - badge - brandWidth - logoWidth - 38
		profileLabel.Visible = space > 102
		profileLabel.Size = UDim2.fromOffset(math.max(0, space), h)
		nav.Position = UDim2.fromOffset(margin, h + chrome.stackGap - lift)
	end
	headerShade.Size = UDim2.new(1, 240, 0, chrome.contentY - lift + 114)
	-- Reserve the left rail for session goals on every landscape screen.
	-- Keep the same tab order and left/right focus when changing destinations.
	local tabWidth, settingsWidth = MenuState.NavWidths(nav.Size.X.Offset, navH, TAB_GAP, #navOrder)
	for _, id in navOrder do
		local button = navButtons[id]
		button.Size = UDim2.new(0, if id == "settings" then settingsWidth else tabWidth, 1, 0)
		button.TextSize = math.clamp(
			math.round(17 * s),
			if safeW < 580 then 12 elseif safeW >= 1080 and safeH >= 605 then 16 else 13,
			18
		)
	end
	if gearIcon then
		local iconSize = math.clamp(math.round(navH * 0.43), 18, 26)
		gearIcon.Size = UDim2.fromOffset(iconSize, iconSize)
		if gearStroke then
			gearStroke.Thickness = math.max(2, math.round(iconSize * 0.10))
		end
	end
	local y = chrome.contentY - lift
	local bottomSafe = chrome.bottomSafe
	-- Root already excludes the device safe area. On phone PLAY use the
	-- remaining safe content instead of reserving a large empty footer.
	if lobby and (safeH < 450 or safeW < safeH
		or (UserInputService.TouchEnabled and safeW / math.max(safeH, 1) > 1.85)) then
		bottomSafe = 8
	end
	if not lobby then
		local top, bottom = MenuTheme.PageBand(safeW, safeH, lift)
		y, bottomSafe = top, safeH - bottom
	end
	if dedicated then
		y = 8
		bottomSafe = 10
	end
	if playlist or state.destination == "settings" then
		margin, y, bottomSafe = 0, 0, 0
	end
	content.Position = UDim2.fromOffset(margin, y)
	content.Size = UDim2.new(1, -2 * margin, 1, -y - bottomSafe)
	toast.Position = UDim2.new(0.5, 0, 1, -18)
	toast.Size = UDim2.new(0.6, 0, 0, 26)
	toast.TextSize = MenuTheme.TextSize(12, s, textScale())
end

local function clearToasts()
	toast.Text = ""
	toastUntil = 0
end

local function focusDestination(id: string)
	-- Settings owns focus after layout. Its top navigation is hidden.
	if id == "settings" then
		return
	end
	local target: GuiObject? = navButtons[id]
	if id == "loadout" then
		local entry = content:FindFirstChild("Class1", true)
		if entry and entry:IsA("GuiButton") then
			target = entry
		end
	end
	if not target and id == "career" then
		local badgeButton = topBar:FindFirstChild("RankBadge", true)
		if badgeButton and badgeButton:IsA("TextButton") then
			target = badgeButton
		end
	end
	if target and target.Visible and target.Selectable and menuOpen and gui.Enabled and root.Interactable then
		GuiService.SelectedObject = target
	end
end

local function goBack()
	-- Reuse the same action as a tap, innermost first. Overview Back calls
	-- this function itself, so only invoke the body button while browsing.
	if state.destination == "loadout" then
		local page = content:FindFirstChild("LoadoutFrame")
		if page then
			for _, name in { "OpticVisuals", "UtilityChoices", "Inspect", "Trials" } do
				local sheet = page:FindFirstChild(name)
				local close = sheet and sheet:FindFirstChild(if name == "OpticVisuals" then "CloseOpticGallery" else "Close", true)
				if close and close:IsA("TextButton") and Components.Invoke(close) then
					return
				end
			end
			local body = page:FindFirstChild("LoadoutBody", true)
			local target = if page:GetAttribute("Gunsmith") then "Customize"
				elseif page:GetAttribute("VFBrowsing") then "Back" else nil
			local action = body and target and body:FindFirstChild(target, true)
			if action and action:IsA("TextButton") and Components.Invoke(action) then
				return
			end
		end
	end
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
	sound(if id == "play" then "back" else "hover")
	rebuild()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad or gui:GetAttribute("VFFocusRing") == true then
		focusDestination(id)
	else
		GuiService.SelectedObject = nil
	end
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
	if id == "VFReduceShake" or id == "VFReduceFlash" then
		-- Off, Low, Full: minus keeps more effect, plus reduces more.
		player:SetAttribute(id, EffectLevels.Step(current, direction))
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
local function deploy(mapId: string, explore: string?)
	if deployHandle then
		return
	end
	if trialSelection.phase == "pending" and not player:GetAttribute("VFDeployReady") then
		say("Wait for the loadout selection to be confirmed.")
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
	local deployFlash = EffectLevels.Flash(player:GetAttribute("VFReduceFlash"), player:GetAttribute("VFReducedFlash"))
	if not (player:GetAttribute("VFReducedMotion") == true) and deployFlash > 0 then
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
	local quick = harbor and player:GetAttribute("VFQuickActive") ~= nil
	local versus = harbor and (quick or ReplicatedStorage:GetAttribute("VFPvP") == true)
	local rotation = if explore
		then require(shared.MapRotationConfig).Get(explore)
		elseif versus then require(shared.MapRotationConfig).Get(ReplicatedStorage:GetAttribute("VFRotationMap"))
		else nil
	local spec = require(shared.GameModeConfig).Get(if quick then player:GetAttribute("VFPlaylist") else ReplicatedStorage:GetAttribute("VFMatchMode"))
	local handle = DeployScreen.Show(
		{
			id = if rotation then rotation.id else map.id,
			name = if rotation then rotation.name elseif harbor then map.name else "Foundry",
			mode = if explore
				then "SOLO EXPLORE"
				elseif versus then spec.label
				elseif harbor then "SOLO RELAY"
				else "PRACTICE",
			objective = if explore
				then "Explore this existing arena at your own pace. No mission or match scoring."
				elseif versus then spec.objective
				elseif harbor then "Link all three relays and eliminate a guard with a firearm."
				else map.objective,
			modeId = if versus then spec.id else nil,
			tip = if explore then "Return to the lobby from the menu when you finish exploring."
				elseif versus then (if spec.livesPerRound then "One life per round. Watch your teammates after elimination." else "Open the match menu to change your loadout.")
				else map.tip,
			status = if explore then "Exploration" else map.status,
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
			if quick and not player:GetAttribute("VFDeployReady") then
				state.playlistExpanded = true
				rebuild()
			else
				deploy(mapId, explore)
			end
		end
	)
	deployHandle = handle
	rejected = nil

	local function valid(): boolean
		return deployHandle == handle and token == deployToken and not destroyed
	end
	handle.setStage("CONNECTING")
	task.spawn(function()
		if not valid() then
			return
		end
		local sent = quick
		local liveId = if versus and not quick then ReplicatedStorage:GetAttribute("VFSession") else nil
		local started = os.clock()
		local ready = false
		local function arenaReady(): boolean
			local arena = workspace:FindFirstChild("VF_Arena")
			if not arena or not rotation or arena:GetAttribute("MapId") ~= rotation.id then
				return false
			end
			local floorRoot = if rotation.id == "DeadHarbor" then workspace:FindFirstChild("VF_Training") else arena
			local floor = floorRoot and floorRoot:FindFirstChild("Deck")
			return floor ~= nil and floor:IsA("BasePart") and floor.CanCollide
		end
		if liveId then
			handle.setStage("PREPARING LIVE MATCH")
			if workspace.StreamingEnabled and rotation and rotation.id ~= "DeadHarbor" then
				pcall(function()
					player:RequestStreamAroundAsync(Vector3.new(450, 4, 0), 3)
				end)
			end
			while valid() and not arenaReady() and os.clock() - started < 6 do
				task.wait(0.05)
			end
			if not valid() then
				return
			end
			if not arenaReady() or liveId ~= ReplicatedStorage:GetAttribute("VFSession") then
				handle.fail("This arena is unavailable. Retry or return to the lobby.")
				return
			end
		end
		while os.clock() - started < MenuTheme.Timeout.Deploy and valid() do
			if rejected then
				handle.fail(rejected)
				return
			end
			local step =
				MenuState.DeployStep(mapId, player:GetAttribute("VFDeployReady"), player:GetAttribute("VFQueue"), sent)
			if step == "enter" and (not explore or player:GetAttribute("VFExploreMap") == explore) then
				ready = true
				break
			elseif step == "request" and resolveRemote() then
				sent = true
				handle.setStage(if explore then "OPENING ARENA" else "JOINING MATCH")
				if explore then
					send("ExploreMap", explore)
				elseif liveId then
					send("JoinLive", liveId)
				else
					send("Deploy", mapId)
				end
			end
			RunService.Heartbeat:Wait()
		end
		if not valid() then
			return
		end
		if not ready then
			handle.fail("The server did not confirm entry. Try again.")
			return
		end
		-- Resolve again once the server has admitted a second player and chosen the arena.
		if harbor and not quick and not explore and ReplicatedStorage:GetAttribute("VFPvP") then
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
		if quick then
			local admission = player:GetAttribute("VFDeploymentId")
			local function preparing(): boolean
				return valid() and player:GetAttribute("VFDeploymentId") == admission
					and player:GetAttribute("VFDeployReady") == "DeadHarbor"
			end
			handle.setStage("PREPARING ARENA")
			local function isPrepared()
				local avatar = player.Character
				local h = avatar and avatar:FindFirstChildOfClass("Humanoid")
				local placed = h and h:GetAttribute("VFSpawnAdmission")
				return arenaReady()
					and ReplicatedStorage:GetAttribute("VFMatchMode") == spec.id
					and placed and placed == admission
			end
			while preparing() and not isPrepared() and os.clock() - started < 12 do
				task.wait(0.05)
			end
			if not valid() then
				return
			end
			if not preparing() or not isPrepared() then
				handle.fail("Arena unavailable. Retry or return to the lobby.")
				return
			end
			handle.setStage("LOADING FIELD KIT")
			local essential: { any } = { "rbxasset://sounds/volume_slider.ogg" }
			local image = playerGui:FindFirstChild("VF_Deploy")
			local photo = image and image:FindFirstChild("MapImage", true)
			if photo then
				table.insert(essential, photo)
			end
			for _, part in (player.Character :: Model):GetChildren() do
				if part:IsA("MeshPart") and #essential < 10 then
					table.insert(essential, part)
				end
			end
			local loaded = false
			task.spawn(function()
				loaded = pcall(function()
					game:GetService("ContentProvider"):PreloadAsync(essential)
				end)
			end)
			while preparing() and not loaded and os.clock() - started < 16 do
				task.wait(0.05)
			end
			if not valid() then
				return
			end
			if not preparing() or not loaded then
				handle.fail("Loading timed out. Retry or return to the lobby.")
				return
			end
			send("Loaded", admission)
			handle.setStage("WAITING FOR PLAYERS")
			while preparing() and ReplicatedStorage:GetAttribute("VFWaitingForLoads") ~= 0
				and ReplicatedStorage:GetAttribute("VFMatchPhase") ~= "Active" and os.clock() - started < 32 do
				task.wait(0.1)
			end
			if not valid() then
				return
			end
			if not preparing() or (ReplicatedStorage:GetAttribute("VFWaitingForLoads") or 0) > 0 then
				handle.fail("The roster changed. Return to matchmaking.")
				return
			end
		end
		handle.finish(function()
			if deployHandle == handle then
				deployHandle = nil
			end
			MenuState.EndDeploy(state)
			if
				player:GetAttribute("VFDeployReady") == mapId
				and (not explore or player:GetAttribute("VFExploreMap") == explore)
			then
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
		button.FontFace = Components.Face(Enum.FontWeight.Bold)
		-- Pair the selected tab with the moving amber baseline.
		button.BackgroundTransparency = if active then 0.04 else 0.55
		button.BackgroundColor3 = hex(if active then "FFBD51" else "101A26")
		button.TextColor3 = hex(if active then MenuTheme.Color.Ink else "DCE8F0")
		button.TextStrokeTransparency = if active then 1 else 0.54
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = hex(if active then "FFFFFF" else MenuTheme.Color.Amber)
			local showFocus = GuiService.SelectedObject == button
				and (
					UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
					or gui:GetAttribute("VFFocusRing") == true
				)
			stroke.Transparency = if showFocus then 0.15 else 1
			stroke.Thickness = 1
		end
		local label = MenuData.NavLabel(id)
		button.Text = if layout.width < 650 or button.Size.X.Offset < button.TextSize * 5.5
			then MenuData.ShortNavLabel(id)
			else label
		button.TextXAlignment = Enum.TextXAlignment.Center
		if id == "settings" then
			-- Keep the semantic button label; the graphic is its visible face.
			button.Text = "Settings"
			button.TextTransparency = 1
			button.TextStrokeTransparency = 1
			for _, part in gearParts do
				part.BackgroundColor3 = button.TextColor3
			end
			if gearStroke then
				gearStroke.Color = button.TextColor3
			end
		end
	end
	shade.Transparency = if (state.destination == "operators" or state.destination == "play")
		then NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.03),
			NumberSequenceKeypoint.new(0.23, 0.16),
			NumberSequenceKeypoint.new(0.40, 0.93),
			NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(0.65, 0.73),
			NumberSequenceKeypoint.new(0.79, 0.23),
			NumberSequenceKeypoint.new(1, 0.06),
		})
		elseif state.destination == "loadout" or state.destination == "settings" then NumberSequence.new(0)
		elseif state.destination == "challenges" then (if layout.width < layout.height
			then portraitShade
			else NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.20),
				NumberSequenceKeypoint.new(0.30, 0.90),
				NumberSequenceKeypoint.new(if layout.width < 740 then 0.41 else 0.45, 1),
				NumberSequenceKeypoint.new(if layout.width < 740 then 0.51 else 0.64, 0.10),
				NumberSequenceKeypoint.new(1, 0.04),
			}))
		elseif state.destination == "store" then NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.005),
			NumberSequenceKeypoint.new(0.41, 0.10),
			NumberSequenceKeypoint.new(0.61, 0.78),
			NumberSequenceKeypoint.new(1, 0.24),
		})
		else NumberSequence.new(0.025, 0.18)
	ordinaryShade = shade.Transparency
	rewardShadeOn = false
	rewardWash.Visible = false
	if state.destination ~= "operators" then
		ctx.actions.preview(readProfile().operator)
	end
	Screens.Build(state.destination, content, ctx, rebuild)
	local activeBtn = navButtons[state.destination]
	-- CAREER is reached from the rank badge, so no tab is active there.
	tabUnderline.Visible = activeBtn ~= nil and nav.Visible
	if activeBtn and nav.Visible and #navOrder > 0 then
		local idx = table.find(navOrder, state.destination) or 1
		local width = activeBtn.Size.X.Offset
		local start = 0
		for i = 1, idx - 1 do
			local preceding = navButtons[navOrder[i]]
			start += preceding.Size.X.Offset + TAB_GAP
		end
		local targetPos = nav.Position + UDim2.fromOffset(start, nav.Size.Y.Offset - 2)
		local targetSize = UDim2.fromOffset(width, 2)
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
	local destinationButton: GuiObject? = navButtons[state.destination]
	local picker = content:FindFirstChild("PlaylistOverlay", true)
	if picker then
		local entry = picker:FindFirstChild("Filter_TDM",true) or picker:FindFirstChild("VoteRandom",true) or picker:FindFirstChild("ClosePlaylist")
		if entry and entry:IsA("GuiButton") then
			destinationButton = entry
		end
	end
	if state.destination == "loadout" then
		local entry = content:FindFirstChild("Class1", true) or content:FindFirstChild("Back", true)
		destinationButton = if entry and entry:IsA("GuiButton") then entry else nil
	elseif state.destination == "settings" then
		destinationButton = nil
	end
	for i, id in navOrder do
		local button = navButtons[id]
		local previous = navButtons[navOrder[i - 1]]
		local nextButton = navButtons[navOrder[i + 1]]
		button.NextSelectionLeft = previous
		button.NextSelectionRight = nextButton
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
		and root.Interactable
		and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		and destinationButton.Visible
		and destinationButton.Selectable
		and (not hasValidSelection or (picker and selected and not selected:IsDescendantOf(picker)))
	then
		GuiService.SelectedObject = destinationButton
	end
end

-- Build navigation buttons once.
do
	for index, id in navOrder do
		local label = MenuData.NavLabel(id)
		local button = Components.Button(nav, {
			text = "  " .. label,
			size = UDim2.new(1, 0, 0, 44),
			left = false,
			accent = if id == "play" then MenuTheme.Color.Amber else MenuTheme.Color.Line,
			textSize = 13,
			name = "Nav_" .. id,
			strokeOnlyHover = true,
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
		if id == "settings" then
			-- Lightweight vector gear: a ring and eight teeth, no external
			-- asset or unsupported font glyph. All children are non-interactive.
			local icon = Instance.new("Frame")
			icon.Name = "SettingsGear"
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			icon.Size = UDim2.fromOffset(24, 24)
			icon.BackgroundTransparency = 1
			icon.ZIndex = button.ZIndex + 1
			icon.Parent = button
			gearIcon = icon
			local ring = Instance.new("Frame")
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.fromScale(0.5, 0.5)
			ring.Size = UDim2.fromScale(0.53, 0.53)
			ring.BackgroundTransparency = 1
			ring.ZIndex = icon.ZIndex
			ring.Parent = icon
			local rounded = Instance.new("UICorner")
			rounded.CornerRadius = UDim.new(0.5, 0)
			rounded.Parent = ring
			local outline = Instance.new("UIStroke")
			outline.Thickness = 2
			outline.Color = button.TextColor3
			outline.Parent = ring
			gearStroke = outline
			for i = 0, 7 do
				local angle = i * math.pi / 4
				local tooth = Instance.new("Frame")
				tooth.AnchorPoint = Vector2.new(0.5, 0.5)
				tooth.Position = UDim2.fromScale(0.5 + math.sin(angle) * 0.37, 0.5 - math.cos(angle) * 0.37)
				tooth.Size = UDim2.fromScale(0.17, 0.24)
				tooth.Rotation = i * 45
				tooth.BorderSizePixel = 0
				tooth.BackgroundColor3 = button.TextColor3
				tooth.ZIndex = icon.ZIndex
				tooth.Parent = icon
				table.insert(gearParts, tooth)
			end
		end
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
	trialSelection = function()
		return trialSelection
	end,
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
		selectUtility = function(id: string)
			send("SetUtility", id)
		end,
		selectRewards = function(slots: { string })
			send("SetRewards", slots)
		end,
		trial = function(value: any, label: string?)
			local request: any = nil
			if type(value) == "table" then
				request = {
					preset = {
						primary = value.Gun,
						secondary = value.Secondary,
						melee = value.Melee,
						start = value.start,
					},
				}
			elseif type(value) == "string" then
				request = { id = value }
			end
			if not request then
				return
			end
			local token = TrialSelection.Begin(trialSelection, label)
			local event = resolveRemote()
			if event then
				event:FireServer("TrialWeapon", { id = request.id, preset = request.preset, token = token })
			else
				TrialSelection.Acknowledge(trialSelection, {
					ok = false,
					reason = "Offline",
					token = token,
					selection = trialSelection.confirmed,
				})
				say("Preset not equipped: " .. TrialSelection.ReasonText("Offline"))
			end
		end,
		build = function(code: number)
			if stage then
				stage.mount(code)
			end
			if (player:GetAttribute("VFArcBuild") or 0) ~= code then
				send("SetArcBuild", code)
			end
		end,
		opticArt = function(id: number)
			send("SetOpticArt", id)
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
		explore = function(id: string)
			deploy("DeadHarbor", id)
		end,
		vote = function(id: number, map: string)
			send("MapVote", { id = id, map = map })
		end,
		queue = function(action: string, modeId: any)
			if not queueEnabled() then
				say("Matchmaking is not active yet.")
				return
			end
			if action == "filter" then
				send("SaveSetting", { id = "VFQuickModes", value = modeId })
				return
			end
			state.playlistExpanded = false
			send(if action == "cancel" then "CancelQueue" else "Queue", modeId)
			sound("queue")
		end,
		setting = setSetting,
		resetSettings = function(ids: {string})
			for _, id in ids do
				local value = DEFAULTS[id]
				if value ~= nil and player:GetAttribute(id) ~= value and ProfileSchema.Setting(id, value) ~= nil then
					player:SetAttribute(id,value)
					persistSetting(id)
				end
			end
			sound("confirm")
			say("Settings tab restored to defaults.")
		end,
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
			local armory = content:FindFirstChild("LoadoutFrame")
			local view = state.destination
			if
				view == "loadout"
				and armory
				and not armory:GetAttribute("Gunsmith")
				and not armory:GetAttribute("VFLoadoutOverview")
			then
				view = if armory:GetAttribute("VFRewardView") == true then "rewards" else "kit"
			end
			local rewards = view == "rewards"
			local slot = if rewards and armory then armory:FindFirstChild("RewardStage", true) else nil
			local opening = if slot and slot:IsA("Frame") then slot else nil
			if rewards ~= rewardShadeOn then
				rewardShadeOn = rewards
				local tall = layout.width < layout.height
				shade.Transparency = if rewards then (if tall then portraitShade else rewardShade) else ordinaryShade
				rewardWash.Visible = rewards and tall
				if rewardWash.Visible and opening then
					local height = math.max(1, rewardWash.AbsoluteSize.Y)
					local top = math.clamp(opening.AbsolutePosition.Y / height, 0.08, 0.76)
					local bottom = math.clamp(top + opening.AbsoluteSize.Y / height, top + 0.06, 0.93)
					rewardFade.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.39),
						NumberSequenceKeypoint.new(top - 0.06, 0.38),
						NumberSequenceKeypoint.new(top, 1),
						NumberSequenceKeypoint.new(bottom - 0.03, 1),
						NumberSequenceKeypoint.new(bottom + 0.025, 0.24),
						NumberSequenceKeypoint.new(1, 0.06),
					})
				end
			end
			if view == "challenges" then
				local subject = content:FindFirstChild("ChallengeStage")
				opening = if subject and subject:IsA("Frame") then subject else nil
			end
			stage.update(dt, view, opening)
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
	-- A server-directed intermission already cleared deployment. An echo
	-- here would remove the player from their next ballot.
	if player:GetAttribute("VFDeployReady") then
		send("ReturnLobby", nil)
	end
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
	if state.destination == "loadout" or state.destination == "settings" or content:FindFirstChild("PlaylistOverlay", true) then
		for _, candidate in content:GetDescendants() do
			if candidate:IsA("GuiButton") and candidate.Selectable and candidate.Visible then
				local parent = candidate.Parent
				local visible = true
				while parent and parent ~= content do
					if parent:IsA("GuiObject") and not parent.Visible then
						visible = false
						break
					end
					parent = parent.Parent
				end
				if visible then
					table.insert(list, candidate)
				end
			end
		end
		table.sort(list, function(a, b)
			if math.abs(a.AbsolutePosition.Y - b.AbsolutePosition.Y) > 8 then
				return a.AbsolutePosition.Y < b.AbsolutePosition.Y
			end
			return a.AbsolutePosition.X < b.AbsolutePosition.X
		end)
	else
		for _, id in navOrder do
			table.insert(list, navButtons[id])
		end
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
	if not menuOpen or destroyed or deployHandle or not root.Interactable then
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
	if state.destination == "settings" and (key == Enum.KeyCode.Q or key == Enum.KeyCode.E or key == Enum.KeyCode.R) then
		local action = if key == Enum.KeyCode.Q then "PreviousCategory" elseif key == Enum.KeyCode.E then "NextCategory" else "SettingsReset"
		local target = content:FindFirstChild(action, true)
		if target and target:IsA("TextButton") and target.Visible then
			Components.Invoke(target)
		end
		return
	end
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
	elseif key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Escape then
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

local scheduleRefresh: () -> ()
-- React to server profile and queue changes.
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("VF_Menu", 15)
	if remote and remote:IsA("RemoteEvent") then
		local listener = remote.OnClientEvent:Connect(function(reason, detail)
			if reason == "TrialWeapon" and type(detail) == "table" then
				if TrialSelection.Acknowledge(trialSelection, detail) then
					if detail.ok == true then
						scheduleRefresh()
					else
						say("Preset not equipped: " .. TrialSelection.ReasonText(detail.reason))
						scheduleRefresh()
					end
				end
				return
			end
			if reason == "OpticArtSelection" and type(detail) == "table" then
				say(if detail.ok then "Optic appearance selected." else "Optic appearance unchanged.")
				return
			end
			if reason == "RewardSelection" and type(detail) == "table" then
				say(
					if detail.ok
						then "Scorestreak slots updated."
						else "Slots unchanged. Edit from the lobby before queuing."
				)
				return
			end
			if reason == "UtilitySelection" and type(detail) == "table" then
				say(
					if detail.ok == true
						then "Utility equipped."
						else "Utility unchanged. Leave the queue or match to change it."
				)
				scheduleRefresh()
				return
			end
			local message = if reason == "Unavailable"
				then "Match full or ending. Try again shortly."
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
scheduleRefresh = function()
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
		state.owned = table.clone(profile.owned)
		state.operator = profile.operator
		if stage then
			local operator = MenuData.Operator(profile.operator)
			if operator and stage.operator ~= operator.id then
				stage.setOperator(operator.id, operator.accent)
			end
		end
		rebuild()
	end)
end
playerGui:GetAttributeChangedSignal("VFOwnedOperators"):Connect(scheduleRefresh)
local trialSyncQueued = false
local function syncTrialFromAttrs()
	if trialSyncQueued then
		return
	end
	trialSyncQueued = true
	task.defer(function()
		trialSyncQueued = false
		local changed = TrialSelection.Sync(
			trialSelection,
			player:GetAttribute("VFTrialPrimary"),
			player:GetAttribute("VFSide"),
			player:GetAttribute("VFMelee"),
			player:GetAttribute("VFStartSlot")
		)
		if changed and state.destination ~= "loadout" then
			scheduleRefresh()
		end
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
		"VFUtility",
		"VFRewardSlots",
		"VFTrialPrimary",
		"VFSide",
		"VFMelee",
		"VFStartSlot",
		"VFArcBuild",
	}
do
	player:GetAttributeChangedSignal(attribute):Connect(function()
		if
			attribute == "VFTrialPrimary"
			or attribute == "VFSide"
			or attribute == "VFMelee"
			or attribute == "VFStartSlot"
		then
			syncTrialFromAttrs()
		end
		-- Armory already redrew these choices. A server echo must not close the active socket.
		if
			state.destination == "loadout"
			and (
				attribute == "VFArcBuild"
				or attribute == "VFSide"
				or attribute == "VFTrialPrimary"
				or attribute == "VFMelee"
				or attribute == "VFStartSlot"
			)
		then
			return
		end
		scheduleRefresh()
	end)
end

-- Keep the same stage when a saved profile arrives after the menu is built.
player:GetAttributeChangedSignal("VFGraphicsPreset"):Connect(function()
	if stage and not destroyed then
		stage.setLow(player:GetAttribute("VFGraphicsPreset") == "Low")
	end
end)
player:GetAttributeChangedSignal("VFPlaylist"):Connect(scheduleRefresh)
player:GetAttributeChangedSignal("VFVoteId"):Connect(scheduleRefresh)
local function refreshLobbyAccess()
	if state.destination == "play" and not content:FindFirstChild("FriendsPanel", true) then
		scheduleRefresh()
	end
end
Players.PlayerAdded:Connect(refreshLobbyAccess)
Players.PlayerRemoving:Connect(refreshLobbyAccess)
ReplicatedStorage:GetAttributeChangedSignal("VFHarborPlayers"):Connect(refreshLobbyAccess)
ReplicatedStorage:GetAttributeChangedSignal("VFMatchPhase"):Connect(refreshLobbyAccess)
for _, key in
	{
		"VFMap",
		"VFPracticeAvailable",
		"VFVoteMode",
		"VFVoteA",
		"VFVoteB",
		"VFVoteMask",
		"VFRotationMap",
		"VFNextMap",
		"VFMatchMode",
		"VFPvP",
		"VFLocalQueue",
	}
do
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

-- A skip or a retry must never also trigger the action behind the title.
local function startupChanged(child: Instance)
	if child.Name ~= "VF_Startup" then
		return
	end
	root.Interactable = playerGui:FindFirstChild("VF_Startup") == nil
	if root.Interactable and menuOpen and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		focusDestination(state.destination)
	end
end
root.Interactable = playerGui:FindFirstChild("VF_Startup") == nil
playerGui.ChildAdded:Connect(startupChanged)
playerGui.ChildRemoved:Connect(startupChanged)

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
		deploy("DeadHarbor", player:GetAttribute("VFExploreMap"))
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
		-- This path runs after server release, including intermission.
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
