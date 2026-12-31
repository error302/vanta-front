--!strict
-- MENU-04 secondary interfaces. Every screen renders real session state from
-- MenuData, player attributes and server attributes. Unbuilt features are
-- shown as unavailable, never as working controls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local shared = ReplicatedStorage:WaitForChild("shared")
local MenuTheme = require(shared:WaitForChild("Config"):WaitForChild("MenuTheme"))
local mapImages: { [string]: number } = require(shared:WaitForChild("Config"):WaitForChild("BrandAssets")).MapImages
local MenuData = require(shared:WaitForChild("MenuData"))
local MenuState = require(shared:WaitForChild("MenuState"))
local RankData = require(shared:WaitForChild("RankData"))

local Components = require(script.Parent.Components)
local Armory = require(script.Parent.Armory)
local FriendsPanel = require(script.Parent.FriendsPanel)
local PartyRoster = require(script.Parent.PartyRoster)

local Screens = {}

-- Original 28-unit silhouettes for the playlist. Keep the mode name available
-- even when a narrow cell has no space for an emblem.
local modeArt: { [string]: { { number } } } = {
	Map_DeadHarbor = {
		{ 14, 2, 26, 14 },
		{ 26, 14, 14, 26 },
		{ 14, 26, 2, 14 },
		{ 2, 14, 14, 2 },
		{ 14, 10, 14, 18, 6 },
	},
	Map_TrainingFacility = {
		{ 14, 1, 14, 9 },
		{ 14, 19, 14, 27 },
		{ 1, 14, 9, 14 },
		{ 19, 14, 27, 14 },
		{ 13, 14, 15, 14, 3 },
	},
	TDM = { { 3, 14, 14, 4 }, { 14, 4, 25, 14 }, { 3, 24, 14, 14 }, { 14, 14, 25, 24 } },
	RELAY = { { 14, 4, 14, 26, 4 }, { 6, 8, 6, 19 }, { 22, 8, 22, 19 } },
	DOMINATION = { { 6, 2, 6, 27 }, { 7, 6, 24, 6, 6 }, { 7, 12, 18, 12, 4 } },
	["KILL CONFIRMED"] = { { 9, 3, 3, 21, 7 }, { 20, 3, 26, 21, 7 }, { 11, 5, 18, 5 } },
	["SEARCH & DESTROY"] = { { 4, 4, 24, 24, 4 }, { 4, 24, 24, 4, 4 } },
	["FREE FOR ALL"] = { { 4, 21, 14, 4 }, { 14, 4, 24, 21 }, { 4, 21, 24, 21 }, { 14, 14, 14, 26 } },
}

export type Actions = {
	playlist: (string) -> (),
	preview: (string) -> (),
	turn: (number) -> (),
	build: (number) -> (),
	navigate: (string) -> (),
	selectOperator: (string) -> (),
	selectWeapon: (string) -> (),
	selectUtility: (string) -> (),
	selectRewards: ({ string }) -> (),
	deploy: (string) -> (),
	explore: (string) -> (),
	queue: (string, string?) -> (),
	vote: (number, string) -> (),
	setting: (string, number) -> (),
	back: () -> (),
	toast: (string) -> (),
}

export type Context = {
	layout: MenuTheme.Layout,
	state: MenuState.State,
	profile: () -> MenuData.Profile,
	party: () -> PartyRoster.Roster,
	setting: (string) -> any,
	queueEnabled: () -> boolean,
	placeMap: () -> string?,
	lastResult: (() -> any)?,
	bindings: () -> { [string]: string },
	gamepadBinding: (string) -> Enum.KeyCode?,
	actions: Actions,
	lowGraphics: boolean,
	textScale: () -> number,
	colorblind: () -> boolean,
}

local function fs(ctx: Context, base: number): number
	return MenuTheme.TextSize(base, ctx.layout.scale, ctx.textScale())
end

local function px(ctx: Context, value: number): number
	-- Child offsets inside cards are in reference pixels, so scaled sizes and
	-- heights must never fall below that reference or the content overlaps.
	return math.max(value, math.round(value * ctx.layout.scale))
end

local function clear(parent: Instance)
	-- Keep layout and padding objects: screens redraw their own content (the
	-- loadout re-draws into the same list) and must not lose the list layout.
	for _, child in parent:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function scroll(parent: Instance, ctx: Context?, besideActor: boolean?): ScrollingFrame
	local form = if ctx then MenuTheme.Form(ctx.layout.width, ctx.layout.height) else nil
	local compact = form ~= nil and form.compact
	local frame = Instance.new("ScrollingFrame")
	frame.Name = "ScreenScroll"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	-- Match the 2.5% inset the PLAY deployment panel uses so every page has
	-- the same left/right rhythm.
	local flank = besideActor and ctx and ctx.layout.width > 730 and ctx.layout.height >= 385
	frame.Size = UDim2.fromScale(if flank then 0.42 else 0.94, 1)
	frame.Position = UDim2.fromScale(0.03, 0)
	frame.CanvasSize = UDim2.new(0, 0, 0, 0)
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.ScrollBarThickness = 3
	frame.ScrollBarImageColor3 = Color3.fromHex(MenuTheme.Color.Line)
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.ScrollingEnabled = false
	frame.Parent = parent
	local function syncScroll()
		frame.ScrollingEnabled = frame.AbsoluteCanvasSize.Y > frame.AbsoluteWindowSize.Y + 1
	end
	frame:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(syncScroll)
	frame:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(syncScroll)
	Components.List(frame, if compact then 6 else 16)
	Components.Padding(frame, 0, 0, 12, if compact then 8 else 44)
	return frame
end

local function header(
	ctx: Context,
	list: Instance,
	title: string,
	subtitle: string,
	accent: string?,
	onBack: (() -> ())?
)
	local frame = Components.PageHeader(list, {
		title = title,
		subtitle = if MenuTheme.Form(ctx.layout.width, ctx.layout.height).compact then "" else subtitle,
		titleSize = fs(ctx, 30),
		subtitleSize = if MenuTheme.Form(ctx.layout.width, ctx.layout.height).compact then 0 else fs(ctx, 13),
		backSize = fs(ctx, 13),
		backWidth = px(ctx, 74) + 12,
		ruleWidth = px(ctx, 74),
		accent = accent,
		onBack = onBack,
		compact = MenuTheme.Form(ctx.layout.width, ctx.layout.height).short
			or MenuTheme.Form(ctx.layout.width, ctx.layout.height).compact,
	})
	-- Header stays first. CAREER and STORE cards used the default LayoutOrder 0,
	-- so UIListLayout drew those cards above the title and parked BACK on the footer.
	frame.LayoutOrder = 0
	return frame
end

local function nextOrder(list: Instance): number
	local order = 1
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			order = math.max(order, child.LayoutOrder + 1)
		end
	end
	return order
end

local function card(ctx: Context, list: Instance, height: number, color: string?): Frame
	local form = MenuTheme.Form(ctx.layout.width, ctx.layout.height)
	local floor = if form.short or form.compact then 40 else 64
	local frame = Components.Frame(list, {
		size = UDim2.new(1, -10, 0, math.max(px(ctx, height), floor)),
		color = color or MenuTheme.Color.Panel,
		transparency = 0.49,
		radius = MenuTheme.Chrome.Radius,
		name = "Card",
	})
	local wash = Instance.new("UIGradient")
	wash.Transparency = NumberSequence.new(0, 0.54)
	wash.Parent = frame
	frame.LayoutOrder = nextOrder(list)
	return frame
end

local function statTile(
	ctx: Context,
	parent: Instance,
	x: number,
	width: number,
	label: string,
	value: string,
	accent: string?
): Frame
	local tile = Components.Frame(parent, {
		size = UDim2.fromScale(width, 1),
		position = UDim2.fromScale(x, 0),
		color = MenuTheme.Color.Raised,
		transparency = 0.05,
		radius = MenuTheme.Radius.Tile,
		name = "Stat_" .. label,
	})
	Components.Label(tile, {
		text = string.upper(label),
		size = UDim2.new(1, -24, 0, 16),
		position = UDim2.fromOffset(12, 10),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 10),
	})
	Components.Label(tile, {
		text = value,
		size = UDim2.new(1, -24, 0, px(ctx, 30) + 8),
		position = UDim2.fromOffset(12, px(ctx, 28) + 10),
		color = accent or MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = fs(ctx, 24),
	})
	return tile
end

-- PLAY ---------------------------------------------------------------------
-- The map card and launch button share one column when space permits.
local function playScreen(ctx: Context, parent: Instance, rebuild: () -> ())
	local theme = MenuTheme.Color
	-- Fonts follow the full canvas. PLAY chrome is laid out in the content
	-- frame, which is shorter than the canvas once the top bar and nav sit above.
	local canvasH = ctx.layout.height
	local w, h = ctx.layout.width, canvasH
	if parent:IsA("GuiObject") then
		local abs = (parent :: GuiObject).AbsoluteSize
		if abs.X > 8 and abs.Y > 8 then
			w, h = abs.X, abs.Y
		end
	end
	local compact = canvasH < 570
	local player = game.Players.LocalPlayer
	local profile = ctx.profile()
	local active = ctx.placeMap() or "TrainingFacility"
	local practice = ReplicatedStorage:GetAttribute("VFPracticeAvailable") == true
	local selected = ctx.state.deployMap or active
	if not MenuData.InBuild(selected, active, practice) then
		selected = active
	end
	local map = MenuData.Map(selected)
	if not map then
		return
	end
	local harbor = selected == "DeadHarbor"
	local versus = harbor and ReplicatedStorage:GetAttribute("VFPvP") == true
	local queued = profile.queue == "queued"
	local pendingMode = ReplicatedStorage:GetAttribute("VFVoteMode")
	local population = ReplicatedStorage:GetAttribute("VFHarborPlayers") or 0
	local access = MenuState.HarborAction(
		population,
		ReplicatedStorage:GetAttribute("VFPvP") == true,
		ReplicatedStorage:GetAttribute("VFMatchPhase"),
		ctx.queueEnabled() and #game:GetService("Players"):GetPlayers() > 1
	)
	local occupied = access == "busy"
	local rotationConfig = require(shared.MapRotationConfig)
	local arena = if harbor and not versus and ctx.state.selectedArena then rotationConfig.Get(ctx.state.selectedArena) else nil
	local explore = arena ~= nil and arena.id ~= "DeadHarbor"
	local choose = harbor and (occupied or (access == "choose" and not explore))
	local rotationMap = if versus then ReplicatedStorage:GetAttribute("VFRotationMap") or "DeadHarbor"
		elseif explore and arena then arena.id else "DeadHarbor"
	local rotation = rotationConfig.Get(rotationMap)
	local title = if pendingMode
		then "Map vote"
		elseif not harbor then "Foundry"
		elseif rotation then rotation.name
		else map.name
	local mode = if versus then ReplicatedStorage:GetAttribute("VFMatchMode") else Armory.mode()
	local spec = require(shared.GameModeConfig).Get(mode)
	local briefingMode = if pendingMode
		then pendingMode
		elseif not harbor then "PRACTICE"
		elseif occupied then (if population >= 12 then "FULL" else "IN USE")
		elseif versus or queued then string.upper(spec.label)
		elseif explore then "SOLO EXPLORE"
		elseif choose then "MULTIPLAYER"
		else "SOLO RELAY"
	local expanded = ctx.state.playlistExpanded or queued
	local sideNav = ctx.layout.width >= 1080 and ctx.layout.height >= 605
	-- Compact landscape keeps the 11 px readable minimum from MenuTheme.TextSize.
	local body = if compact then 13 elseif sideNav then math.max(16, fs(ctx, 15)) else fs(ctx, 15)
	local small = if compact then 12 elseif sideNav then math.max(15, fs(ctx, 13)) else fs(ctx, 13)

	local function text(
		host: Instance,
		value: string,
		x: number,
		y: number,
		wide: number,
		tall: number,
		size: number,
		tint: string,
		center: boolean?
	): TextLabel
		local label = Components.Label(host, {
			text = value,
			position = UDim2.new(x, 0, 0, y),
			size = UDim2.new(wide, 0, 0, tall),
			textSize = size,
			color = tint,
			align = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
		})
		-- Heading-scale lobby labels carry Bold so the location and kit values
		-- separate from the Medium body and Mono metadata without moving layout.
		label.FontFace = Components.Face(if size >= 18 then Enum.FontWeight.Bold else Enum.FontWeight.Medium)
		-- Explicit TextSize (not TextScaled) so the accessibility text scale
		-- actually changes lobby text.
		label.TextScaled = false
		label.TextSize = size
		label.TextTruncate = Enum.TextTruncate.AtEnd
		return label
	end

	-- The mode picker and live ballot use the same surface at different times.
	if expanded then
		local rotationList = require(shared.MapRotationConfig).List()
		local fit = MenuTheme.PlaylistLayout(w, h, #rotationList)
		local view = Components.Frame(parent, {
			name = "PlaylistOverlay",
			size = UDim2.fromScale(1, 1),
			position = UDim2.fromOffset(0, 0),
			color = theme.Overlay,
			transparency = 0,
			radius = MenuTheme.Chrome.Radius,
		})
		view.Active = true
		Components.Stroke(view, theme.Line, 0.25, 1)
		local gameModes = require(shared.GameModeConfig)
		local liveMatch = ReplicatedStorage:GetAttribute("VFPvP") == true
		local canExplore = MenuData.InBuild("DeadHarbor", active, practice)
			and not liveMatch
			and not occupied
			and not pendingMode
		local localQueue = ctx.queueEnabled()
		Components.Button(view, {
			name = "ClosePlaylist",
			text = if queued then "LEAVE" else "BACK",
			size = UDim2.fromOffset(fit.backWidth, fit.backHeight),
			position = UDim2.fromOffset(fit.pad, 4),
			textSize = math.max(12, fs(ctx, 14)),
			transparent = true,
			accent = theme.Line,
			onActivate = function()
				if queued then
					ctx.actions.queue("cancel")
				else
					ctx.state.playlistExpanded = false
					rebuild()
				end
			end,
		})
		local titleLabel = Components.Label(view, {
			name = "PlaylistTitle",
			text = if queued then "VOTE FOR A MAP" else "CHOOSE MODE",
			size = UDim2.new(1, -(fit.pad * 2 + fit.backWidth + 12), 0, fit.backHeight),
			position = UDim2.fromOffset(fit.pad + fit.backWidth + 12, 4),
			color = theme.Text,
			font = MenuTheme.Font.Display,
			textSize = math.clamp(fs(ctx, if compact then 18 else 24), 14, 28),
			truncate = Enum.TextTruncate.AtEnd,
		})
		titleLabel.FontFace = Components.Face(Enum.FontWeight.Heavy)
		local bodyScroll = Instance.new("ScrollingFrame")
		bodyScroll.Name = "PlaylistScroll"
		bodyScroll.Position = UDim2.fromOffset(0, fit.headerHeight)
		bodyScroll.Size = UDim2.new(1, 0, 1, -fit.headerHeight)
		bodyScroll.BackgroundTransparency = 1
		bodyScroll.BorderSizePixel = 0
		bodyScroll.CanvasSize = UDim2.fromOffset(0, 0)
		bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		bodyScroll.ScrollBarThickness = 4
		bodyScroll.ScrollBarImageColor3 = Color3.fromHex(theme.Line)
		bodyScroll.ScrollingDirection = Enum.ScrollingDirection.Y
		bodyScroll.ScrollingEnabled = fit.scrolls
		bodyScroll.Parent = view
		local function syncScroll()
			bodyScroll.ScrollingEnabled = bodyScroll.AbsoluteCanvasSize.Y > bodyScroll.AbsoluteWindowSize.Y + 1
		end
		bodyScroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(syncScroll)
		bodyScroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(syncScroll)
		Components.List(bodyScroll, fit.gap)
		Components.Padding(bodyScroll, fit.pad, 6, fit.pad, 10)

		if not queued then
			local selector = Components.Frame(bodyScroll, {
				name = "SelectorRow",
				size = UDim2.new(1, 0, 0, fit.selectorHeight),
				transparency = 1,
			})
			local function option(
				name: string,
				label: string,
				detail: string,
				x: number,
				y: number,
				width: number,
				height: number,
				disabled: boolean,
				highlighted: boolean,
				activate: () -> ()
			)
				local tile = Components.Button(selector, {
					name = name,
					text = "",
					size = UDim2.fromOffset(width, height),
					position = UDim2.fromOffset(x, y),
					disabled = disabled,
					accent = if highlighted then theme.Amber else theme.Line,
					onActivate = activate,
				})
				local padding = if width < 200 then 8 else 16
				local large = width >= 290 and height >= 82
				local solo = name:sub(1, 4) == "Map_"
				local ink = if disabled then theme.Dim elseif highlighted or solo then theme.Amber else "8ADFED"
				Components.Fade(tile, if highlighted then "533819" elseif solo then "293746" else "162B3B")
				Components.Frame(tile, {
					name = "Accent",
					size = UDim2.new(0, 3, 1, -4),
					position = UDim2.fromOffset(0, 2),
					color = ink,
				})
				local inset = padding
				if width >= 214 and height >= 44 and modeArt[name] then
					local art = require(script.Parent.Parent.HudArt)
					for _, path in modeArt[name] do
						local cy = math.floor(height / 2) - 14
						art.line(
							tile,
							padding + path[1],
							cy + path[2],
							padding + path[3],
							cy + path[4],
							path[5] or 3,
							Color3.fromHex(ink)
						)
					end
					inset += 42
				end
				local nameLabel = Components.Label(tile, {
					name = "ModeName",
					text = label,
					size = UDim2.new(1, -inset - padding, 0, if large then 30 else 20),
					position = UDim2.fromOffset(inset, math.floor(height / 2) - (if large then 27 else 20)),
					color = if disabled then theme.Dim elseif highlighted then theme.Amber else theme.Text,
					font = MenuTheme.Font.Heading,
					textSize = if large then 20 elseif width - inset - padding < 165 then 13 else 16,
				})
				nameLabel.FontFace = Components.Face(Enum.FontWeight.Bold)
				Components.Label(tile, {
					name = "ModeDetail",
					text = detail,
					size = UDim2.new(1, -inset - padding, 0, if large then 36 else 18),
					position = UDim2.fromOffset(inset, math.floor(height / 2) + 1),
					color = if disabled then theme.Dim else "BBD0DF",
					font = MenuTheme.Font.Mono,
					textSize = if large then 13 else 11,
					wrap = large,
				})
			end
			local available = MenuData.InBuild("DeadHarbor", active, practice)
			local joining = liveMatch
				and require(shared.MapRotationConfig).Get(ReplicatedStorage:GetAttribute("VFRotationMap"))
			local soloDisabled = not available or pendingMode ~= nil or occupied
			option(
				"Map_DeadHarbor",
				if joining then "JOIN MATCH" else "SOLO RELAY",
				if soloDisabled then "UNAVAILABLE" elseif joining then string.upper(joining.name) else "DEAD HARBOR",
				0,
				0,
				fit.locationWidth,
				fit.locationHeight,
				soloDisabled,
				false,
				function()
					ctx.state.playlistExpanded = false
					ctx.state.selectedArena = nil
					ctx.state.deployMap = "DeadHarbor"
					if joining then
						ctx.actions.deploy("DeadHarbor")
					else
						rebuild()
					end
				end
			)
			local range = MenuData.InBuild("TrainingFacility", active, practice)
			option(
				"Map_TrainingFacility",
				"PRACTICE",
				if range then "FOUNDRY" else "UNAVAILABLE",
				fit.locationWidth + fit.locationGap,
				0,
				fit.locationWidth,
				fit.locationHeight,
				not range,
				false,
				function()
					ctx.state.playlistExpanded = false
					ctx.state.selectedArena = nil
					ctx.state.deployMap = "TrainingFacility"
					rebuild()
				end
			)
			if not available or liveMatch or occupied then
				selector.Size = UDim2.new(1, 0, 0, fit.locationHeight)
				return
			end
			Components.Label(selector, {
				name = "ModeHeading",
				text = if pendingMode
					then "JOIN THE OPEN MAP VOTE"
					elseif not localQueue then "MULTIPLAYER PREFERENCE"
					elseif w < 460 then "MULTIPLAYER   /   MAP VOTE NEXT"
					else "MULTIPLAYER   /   CHOOSE A MODE TO START A MAP VOTE",
				position = UDim2.fromOffset(0, fit.locationHeight + 6),
				size = UDim2.new(1, 0, 0, 18),
				color = theme.Muted,
				font = MenuTheme.Font.Mono,
				textSize = 11,
			})
			local labels = { "TDM", "RELAY", "DOMINATION", "KC", "S&D", "FFA" }
			local objectives = {
				TDM = "Team eliminations",
				RELAY = "Hold the relay",
				DOMINATION = "Control the flags",
				["KILL CONFIRMED"] = "Collect enemy tags",
				["SEARCH & DESTROY"] = "Plant or defuse",
				["FREE FOR ALL"] = "Last survivor wins",
			}
			for i, id in gameModes.Order do
				local entry = gameModes.Get(id)
				local disabled = pendingMode ~= nil and pendingMode ~= id
				local x = ((i - 1) % fit.modeColumns) * (fit.modeWidth + fit.modeGap)
				local y = fit.locationHeight
					+ 30
					+ math.floor((i - 1) / fit.modeColumns) * (fit.modeHeight + fit.modeGap)
				local detail =
					MenuTheme.ModeDetail(fit.modeWidth, entry.objective, objectives[id], disabled, pendingMode ~= nil)
				option(
					id,
					if fit.modeWidth < 144 then labels[i] else entry.label,
					detail,
					x,
					y,
					fit.modeWidth,
					fit.modeHeight,
					disabled,
					pendingMode == id or (not localQueue and Armory.mode() == id),
					function()
						if localQueue then
							ctx.actions.queue("queue", id)
						else
							ctx.actions.playlist(id)
						end
					end
				)
			end
			if not canExplore then
				return
			end
		end

		local voteId = player:GetAttribute("VFVoteId")
		local galleryLabel = Components.Label(bodyScroll, {
			name = "GalleryTitle",
			text = "",
			size = UDim2.new(1, 0, 0, 22),
			color = theme.Amber,
			font = MenuTheme.Font.Mono,
			textSize = 12,
		})
		galleryLabel.LayoutOrder = 2
		local function refreshClock()
			if not queued then
				local nextMap = require(shared.MapRotationConfig).Get(ReplicatedStorage:GetAttribute("VFNextMap"))
				galleryLabel.Text = "SOLO MAPS  /  "
					.. (if nextMap then "NEXT: " .. string.upper(nextMap.name) else "CHOOSE MAP")
				titleLabel.Text = "CHOOSE MODE / MAP"
				return
			end
			local deadline = ReplicatedStorage:GetAttribute("VFVoteEnd")
			local label = if w < 520 then spec.id else spec.label
			local remaining = if deadline then math.max(0, math.ceil(deadline - workspace:GetServerTimeNow())) else nil
			galleryLabel.Text = label
				.. "   /   "
				.. (if remaining then tostring(remaining) .. "s" else "WAITING FOR PLAYER")
			if remaining then
				titleLabel.Text = "VOTE   /   " .. tostring(remaining) .. "s"
			else
				titleLabel.Text = "VOTE FOR A MAP"
			end
		end
		refreshClock()
		task.spawn(function()
			while galleryLabel.Parent do
				task.wait(0.25)
				if galleryLabel.Parent then
					refreshClock()
				end
			end
		end)
		local function addImageSlot(host: Instance, id: string, slotText: string, visualHeight: number)
			local slot = Components.Frame(host, {
				name = "Visual",
				size = UDim2.new(1, -2, 0, visualHeight),
				position = UDim2.fromOffset(1, 1),
				color = theme.Ink,
				transparency = 0,
			})
			slot.ClipsDescendants = true
			local assetId = mapImages[id]
			local verified = if assetId and assetId > 0 then "rbxassetid://" .. tostring(assetId) else nil
			local image = Instance.new("ImageLabel")
			image.Name = "ImageSlot"
			image.BackgroundTransparency = 1
			image.BorderSizePixel = 0
			image.Size = UDim2.fromScale(1, 1)
			image.ScaleType = Enum.ScaleType.Crop
			image.Image = verified or ""
			image.Visible = verified ~= nil
			image.ZIndex = 5 -- keep decoding above the fallback, even on a slow connection
			image.Parent = slot
			slot:SetAttribute("ImageDelivery", if verified then "loading" else "text-fallback")
			-- A deliberately designed typographic fallback, not a misleading
			-- screenshot. Retain the actual asset slot for verified images.
			local palettes: { [string]: { string } } = {
				DeadHarbor = { "263D44", "BB9670" },
				Gridshift = { "2A344D", "84A4D2" },
				SectorZero = { "303C36", "9BB9A5" },
				TheGrid = { "423A4A", "C5AECF" },
				BlackoutPier = { "402C32", "D1A593" },
			}
			local palette = palettes[id] or { theme.Raised, theme.Muted }
			slot.BackgroundColor3 = Color3.new(1, 1, 1)
			local gradient = Instance.new("UIGradient")
			gradient.Color = ColorSequence.new(Color3.fromHex(palette[1]), Color3.fromHex(theme.Ink))
			gradient.Rotation = 28
			gradient.Parent = slot
			local eyebrow = Components.Label(slot, {
				name = "MapEyebrow",
				text = if id == "TrainingFacility" then "TRAINING" else "LOCATION",
				size = UDim2.new(1, -20, 0, 12),
				position = UDim2.fromOffset(10, 7),
				color = palette[2],
				font = MenuTheme.Font.Mono,
				textSize = 9,
			})
			eyebrow.TextXAlignment = Enum.TextXAlignment.Left
			local plaque = Components.Label(slot, {
				name = "TextSlot",
				text = slotText,
				size = UDim2.new(1, -20, 0, math.max(20, visualHeight - 28)),
				position = UDim2.fromOffset(10, 20),
				color = theme.Text,
				font = MenuTheme.Font.Heading,
				textSize = math.clamp(math.floor(visualHeight * 0.18), 11, 22),
				align = Enum.TextXAlignment.Left,
				wrap = true,
			})
			plaque.FontFace = Components.Face(Enum.FontWeight.Bold)
			plaque.TextYAlignment = Enum.TextYAlignment.Center
			local marker = Instance.new("Frame")
			marker.Name = "LocationAccent"
			marker.BackgroundColor3 = Color3.fromHex(palette[2])
			marker.BorderSizePixel = 0
			marker.Size = UDim2.fromOffset(24, 2)
			marker.Position = UDim2.new(0, 10, 1, -7)
			marker.Parent = slot
			if verified then
				-- A successful fetch alone can precede decoding. Leave the card
				-- readable through failures and also accept late image delivery.
				local function display()
					local loaded = image.IsLoaded
					eyebrow.Visible = not loaded
					plaque.Visible = not loaded
					marker.Visible = not loaded
					slot:SetAttribute("ImageDelivery", if loaded then "loaded" else "text-fallback")
				end
				image:GetPropertyChangedSignal("IsLoaded"):Connect(display)
				task.spawn(function()
					pcall(function()
						ContentProvider:PreloadAsync({ image })
					end)
					-- Some clients do not signal IsLoaded when decoding finishes.
					for _ = 1, 40 do
						if not image.Parent or slot.Parent ~= host then
							return
						end
						if image.IsLoaded then
							break
						end
						task.wait(0.1)
					end
					if image.Parent then
						display()
					end
				end)
			end
		end
		local galleryGrid = Instance.new("Frame")
		galleryGrid.Name = "GalleryGrid"
		galleryGrid.BackgroundTransparency = 1
		galleryGrid.BorderSizePixel = 0
		galleryGrid.Size = UDim2.new(1, 0, 0, fit.galleryHeight)
		galleryGrid.LayoutOrder = 3
		galleryGrid.Parent = bodyScroll
		local galleryLayout = Instance.new("UIGridLayout")
		galleryLayout.CellSize = UDim2.fromOffset(fit.cardWidth, fit.cardHeight)
		galleryLayout.CellPadding = UDim2.fromOffset(fit.galleryGap, fit.galleryGap)
		galleryLayout.FillDirectionMaxCells = fit.galleryColumns
		galleryLayout.SortOrder = Enum.SortOrder.LayoutOrder
		galleryLayout.Parent = galleryGrid
		for i, entry in rotationList do
			local cardFrame = Components.Button(galleryGrid, {
				name = "Gallery_" .. entry.id,
				text = "",
				size = UDim2.fromOffset(fit.cardWidth, fit.cardHeight),
				accent = theme.Amber,
				onActivate = function()
					if queued and voteId then
						ctx.actions.vote(voteId, entry.id)
					elseif canExplore then
						-- Select the arena first, then Deploy from the actual lobby card.
						-- The shared server carrier remains DeadHarbor; alternate arena
						-- identity is sent separately via the existing ExploreMap action.
						ctx.state.playlistExpanded = false
						ctx.state.deployMap = "DeadHarbor"
						ctx.state.selectedArena = if entry.id == "DeadHarbor" then nil else entry.id
						rebuild()
					end
				end,
			})
			cardFrame.LayoutOrder = i
			addImageSlot(cardFrame, entry.id, string.upper(entry.environment), fit.visualHeight)
			local nameLabel = Components.Label(cardFrame, {
				name = "MapName",
				text = string.upper(entry.name),
				size = UDim2.new(1, -16, 0, 20),
				position = UDim2.fromOffset(8, fit.visualHeight + 4),
				color = theme.Text,
				font = MenuTheme.Font.Heading,
				textSize = math.clamp(fs(ctx, if compact then 12 else 14), 11, 14),
				truncate = Enum.TextTruncate.AtEnd,
			})
			nameLabel.FontFace = Components.Face(Enum.FontWeight.Bold)
			local votesLabel = Components.Label(cardFrame, {
				name = "MapCaption",
				text = "",
				size = UDim2.new(1, -16, 0, 14),
				position = UDim2.fromOffset(8, fit.visualHeight + 25),
				color = theme.Muted,
				font = MenuTheme.Font.Mono,
				textSize = 11,
				truncate = Enum.TextTruncate.AtEnd,
			})
			local key = "VFVotes_" .. entry.id
			local function refreshVote()
				if not queued then
					local nextMap = ReplicatedStorage:GetAttribute("VFNextMap") == entry.id
					votesLabel.Text = (if entry.id == "DeadHarbor" then "SOLO RELAY" else "SOLO EXPLORE")
						.. (if nextMap then " / NEXT" else "")
					nameLabel.TextColor3 = Color3.fromHex(if nextMap then theme.Amber else theme.Text)
					return
				end
				local mine = player:GetAttribute("VFVoteChoice") == entry.id
				local count = ReplicatedStorage:GetAttribute(key) or 0
				votesLabel.Text = tostring(count)
					.. (if count == 1 then " VOTE" else " VOTES")
					.. (if mine then "  /  YOU" else "")
				nameLabel.TextColor3 = Color3.fromHex(if mine then theme.Amber else theme.Text)
				votesLabel.TextColor3 = Color3.fromHex(if mine then theme.Amber else theme.Muted)
			end
			local a = ReplicatedStorage:GetAttributeChangedSignal(key):Connect(refreshVote)
			local b = player:GetAttributeChangedSignal("VFVoteChoice"):Connect(refreshVote)
			cardFrame.Destroying:Once(function()
				a:Disconnect()
				b:Disconnect()
			end)
			refreshVote()
		end
		return
	end

	local roster = ctx.party()
	local squad = roster.members
	local partyKnown = roster.status == "solo" or roster.status == "party"
	local squadCount = #squad
	local stacked = w < 620
	local portrait = w < h and stacked
	local tight = h < 150
	local panelTop = if tight then 4 else math.clamp(math.round(h * 0.10), 4, 70)
	local replay = player:GetAttribute("VFMenuReplay") and ctx.lastResult ~= nil
	local function unbox(button: TextButton)
		button.BackgroundTransparency = 1
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = 1
		end
	end
	local function mark(
		host: GuiObject,
		x: number,
		y: number,
		width: number,
		height: number,
		angle: number,
		tint: string
	)
		local strip = Components.Frame(host, {
			position = UDim2.fromOffset(x, y),
			size = UDim2.fromOffset(width, height),
			color = tint,
		})
		strip.Rotation = angle
	end
	local deployH = if tight then 36
		elseif stacked then math.clamp(math.round(h * 0.12), 36, 46)
		else math.clamp(math.round(h * 0.115), 42, 68)
	local marginR = if portrait then 2 elseif stacked then 6 else math.round(w * 0.032)
	local marginB = if portrait then 38 elseif compact then 2 else math.max(16, math.round(h * 0.04))
	local fit = require(shared.DestinationLayout)
	local dock = fit(w, h, marginB, deployH, false, small)
	-- The right rail is one aligned column. Map and deploy occupy its foot,
	-- while the party roster is above it; keep the center clear for the operator.
	local inviteH = if tight then 30 else 34
	local rowH = math.clamp(small + 11, 24, 34)
	local rosterHeaderH = 20
	local reserveRoster = if h >= 245 then rosterHeaderH + rowH + inviteH + 3 else inviteH
	local briefingW = math.min(dock.width, math.floor(w * 0.46) - marginR)
	-- Desktop rails stay subordinate to the operator; compact layouts retain their existing geometry.
	if w >= 900 and h >= 245 and not stacked then
		briefingW = math.min(briefingW, math.max(238, math.floor(w * 0.23)))
	end
	local briefingH = math.min(dock.height, math.max(44, h - panelTop - reserveRoster - marginB - deployH - 16))
	local briefingY = math.max(0, h - marginB - deployH - 6 - briefingH)
	local briefingPhoto = math.max(0, math.min(dock.photo, briefingH - (dock.line * 3 + 18)))
	local briefing = Components.Button(parent, {
		name = "OpenPlaylist", text = "", strokeOnlyHover = true, accent = "76DEEC",
		size = UDim2.fromOffset(briefingW, briefingH),
		position = UDim2.new(1, -marginR, 0, briefingY),
		anchor = Vector2.new(1, 0),
		onActivate = function()
			ctx.state.playlistExpanded = true
			rebuild()
		end,
	})
	local destination = if harbor then rotationMap else selected
	require(script.Parent.DestinationCard)(briefing, briefingPhoto, dock.line, mapImages[destination],
		title, briefingMode, player:GetAttribute("VFMenuPerspective") or "TPS", pendingMode ~= nil)
	local launchW = briefingW
	local socialW = briefingW
	local rosterRoom = briefingY - panelTop - 7
	local visibleRows = if tight or rosterRoom < rosterHeaderH + rowH + inviteH + 3 then 0
		else math.min(squadCount, 4, math.max(1, math.floor((rosterRoom - rosterHeaderH - inviteH - 3) / rowH)))
	local socialH = if visibleRows > 0 then rosterHeaderH + visibleRows * rowH + inviteH + 3 else inviteH
	local social = Components.Frame(parent, {
		name = "TopRightSocial",
		size = UDim2.fromOffset(socialW, socialH),
		position = UDim2.new(1, -marginR, 0, panelTop),
		anchor = Vector2.new(1, 0),
		color = theme.Ink,
		transparency = 1,
	})
	if visibleRows > 0 then
		Components.Label(social, {
			name = "LobbyHeading",
			text = "LOBBY",
			size = UDim2.new(0.5, 0, 0, rosterHeaderH),
			position = UDim2.fromOffset(3, 0),
			textSize = math.max(12, small),
			color = theme.Text,
			font = MenuTheme.Font.Heading,
		})
		Components.Label(social, {
			name = "PartyCount",
			text = if partyKnown then tostring(squadCount) .. " IN PARTY" else "PARTY —",
			size = UDim2.new(0.5, -3, 0, rosterHeaderH),
			position = UDim2.fromScale(0.5, 0),
			align = Enum.TextXAlignment.Right,
			textSize = math.max(10, small - 2),
			color = theme.Muted,
			truncate = Enum.TextTruncate.AtEnd,
		})
		for i = 1, visibleRows do
			local member = squad[i]
			local own = member == player
			local level = member:GetAttribute("VFLevel")
			local verified = typeof(level) == "number" and level >= 1
			local row = Components.Frame(social, {
				name = "LobbyPlayer_" .. tostring(member.UserId),
				size = UDim2.new(1, 0, 0, rowH - 2),
				position = UDim2.fromOffset(0, rosterHeaderH + (i - 1) * rowH),
				color = "18252D",
				transparency = if own then 0.32 else 0.60,
			})
			if own then
				mark(row, 0, 0, 2, rowH - 2, 0, "F4D66C")
			end
			Components.Label(row, {
				name = "LobbyLevel",
				text = if verified then tostring(math.floor(level :: number)) else "—",
				size = UDim2.fromOffset(27, rowH - 2),
				position = UDim2.fromOffset(3, 0),
				align = Enum.TextXAlignment.Center,
				textSize = math.max(12, small),
				color = theme.Text,
			})
			if verified then
				local rank = RankData.RankForLevel(level :: number)
				local emblem = Components.Frame(row, {
					name = "RankMark",
					position = UDim2.fromOffset(34, math.floor((rowH - 2) / 2) - 5),
					size = UDim2.fromOffset(10, 10),
					color = rank.accent,
					transparency = 0.85,
				})
				emblem.Rotation = 45
				Components.Stroke(emblem, rank.accent, 0.1, 1)
			end
			Components.Label(row, {
				name = "LobbyUsername",
				text = member.Name,
				size = UDim2.new(1, -57, 1, 0),
				position = UDim2.fromOffset(51, 0),
				textSize = math.max(13, small),
				color = if own then "F4D66C" else theme.Text,
				font = MenuTheme.Font.Heading,
				truncate = Enum.TextTruncate.AtEnd,
			})
		end
	end
	local friendsButton: TextButton
	friendsButton = Components.Button(social, {
		name = "FriendsInvite",
		text = if visibleRows > 0 then "+  INVITE FRIENDS"
			elseif partyKnown and socialW >= 140 then string.format("%d  /  + FRIENDS", squadCount)
			else "+ FRIENDS",
		size = UDim2.new(1, 0, 0, inviteH),
		position = UDim2.fromOffset(0, socialH - inviteH),
		transparent = true,
		strokeOnlyHover = true,
		accent = theme.Amber,
		textSize = math.max(12, small),
		onActivate = function()
			-- Existing native invite flow and controller focus are unchanged.
			local aboveLaunch = h - panelTop - marginB - deployH - 6
			local available = if aboveLaunch >= 132 then aboveLaunch else h - panelTop - 6
			FriendsPanel.Open(
				parent,
				friendsButton,
				if portrait then w - 2 * marginR else math.min(w - marginR, math.max(230, socialW)),
				ctx.actions.toast,
				marginR,
				panelTop,
				available,
				squad,
				partyKnown
			)
		end,
	})
	unbox(friendsButton)
	friendsButton.TextXAlignment = Enum.TextXAlignment.Left
	Components.Padding(friendsButton, 5, 0, 4, 0)
	friendsButton.FontFace = Components.Face(Enum.FontWeight.Bold)
	friendsButton.TextStrokeTransparency = 0.42
	local deploy = Components.Button(parent, {
		name = "Btn_DEPLOY",
		text = if pendingMode
			then "JOIN VOTE"
			elseif choose then "MODES"
			elseif versus then "JOIN"
			elseif player:GetAttribute("VFMenuReplay") then "PLAY AGAIN"
			else "DEPLOY",
		primary = true,
		size = UDim2.fromOffset(launchW, deployH),
		position = UDim2.new(1, -marginR, 1, -marginB),
		anchor = Vector2.one,
		textSize = math.clamp(fs(ctx, 23), if sideNav then 22 else 18, 28),
		onActivate = function()
			if pendingMode then
				ctx.actions.queue("queue", pendingMode)
			elseif choose then
				ctx.state.playlistExpanded = true
				rebuild()
			elseif explore and arena and not versus then
				ctx.actions.explore(arena.id)
			else
				ctx.actions.deploy(selected)
			end
		end,
	})
	deploy.NextSelectionUp, briefing.NextSelectionDown = briefing, deploy
	briefing.NextSelectionUp, friendsButton.NextSelectionDown = friendsButton, briefing
	deploy.FontFace = Components.Face(Enum.FontWeight.Heavy)
	local deployCorner = deploy:FindFirstChildOfClass("UICorner")
	if deployCorner then
		deployCorner.CornerRadius = UDim.new(0, 2)
	end
	local amber = Color3.fromHex(theme.Amber)
	local deployStroke = deploy:FindFirstChildOfClass("UIStroke")
	if deployStroke then
		deployStroke.Color = amber
		deployStroke.Transparency = 0.18
	end
	local gold = Instance.new("UIGradient")
	deploy.BackgroundColor3 = Color3.fromHex("FFCE72")
	deploy.BackgroundTransparency = 0
	gold.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 188, 105))
	gold.Rotation = 12
	gold.Parent = deploy
	mark(deploy, 1, 0, launchW - 2, 1, 0, "FFE095")
	for i = 0, 2 do
		mark(deploy, 9 + i * 6, deployH * 0.26, 3, deployH * 0.48, 18, "CA8028")
	end
	for j = 0, 1 do
		for _, side in { -1, 1 } do
			mark(deploy, launchW - 27 + j * 6, deployH / 2 - 1 + side * 3, 10, 2, -side * 47, theme.Ink)
		end
	end
	-- Live session challenges, sourced from the same profile and definitions
	-- as Challenges. No invented daily timer, XP bonus or progress values.
	local leftW = if w >= 900 and h >= 245 and not stacked
		then math.min(briefingW, math.max(224, math.floor(w * 0.21)))
		else briefingW
	local receiptH = if replay then 68 else 0
	local challengeHeaderH = if tight then 20 else 27
	local challengeRowH = if tight then 32 else math.max(48, small * 2 + 18)
	local challengeH = math.min(h - marginB - receiptH, challengeHeaderH + #MenuData.Challenges * challengeRowH + 8)
	challengeH = math.max(26, challengeH)
	local challengeY = math.max(0, math.min(panelTop, h - marginB - receiptH - challengeH))
	local challengeButton = Components.Button(parent, {
		name = "LobbyChallenges",
		text = "",
		size = UDim2.fromOffset(leftW, challengeH),
		position = UDim2.fromOffset(dock.x, challengeY),
		strokeOnlyHover = true,
		accent = theme.Amber,
		onActivate = function() ctx.actions.navigate("challenges") end,
	})
	unbox(challengeButton)
	Components.Fade(challengeButton, "101C29", false)
	local completeCount = 0
	for _, challenge in MenuData.Challenges do
		if MenuData.ChallengeProgress(challenge, profile) >= challenge.target then
			completeCount += 1
		end
	end
	Components.Label(challengeButton, {
		name = "LobbyChallengeHeading",
		text = if leftW < 200 then "CHALLENGES" else "SESSION CHALLENGES",
		size = UDim2.new(1, -58, 0, challengeHeaderH),
		position = UDim2.fromOffset(8, 0),
		font = MenuTheme.Font.Heading,
		textSize = math.max(12, small + 1),
		color = theme.Text,
		truncate = Enum.TextTruncate.AtEnd,
	})
	Components.Label(challengeButton, {
		name = "LobbyChallengeCount",
		text = string.format("%d/%d  >", completeCount, #MenuData.Challenges),
		size = UDim2.fromOffset(53, challengeHeaderH),
		position = UDim2.new(1, -61, 0, 0),
		align = Enum.TextXAlignment.Right,
		font = MenuTheme.Font.Heading,
		textSize = math.max(11, small),
		color = theme.Amber,
	})
	local rowsShown = math.min(#MenuData.Challenges, math.max(0, math.floor((challengeH - challengeHeaderH) / challengeRowH)))
	for index = 1, rowsShown do
		local challenge = MenuData.Challenges[index]
		local value = MenuData.ChallengeProgress(challenge, profile)
		local done = value >= challenge.target
		local ink = if done then MenuTheme.StatusColor("Positive", ctx.colorblind()) else theme.Cyan
		local row = Components.Frame(challengeButton, {
			name = challenge.id,
			position = UDim2.fromOffset(8, challengeHeaderH + (index - 1) * challengeRowH),
			size = UDim2.new(1, -16, 0, challengeRowH),
			transparency = 1,
		})
		Components.Label(row, {
			name = "LobbyObjective",
			text = string.upper(challenge.name),
			size = UDim2.new(1, -47, 0, 18),
			font = MenuTheme.Font.Heading,
			textSize = math.max(12, small),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(row, {
			name = "LobbyChallengeProgress",
			text = string.format("%d / %d", value, challenge.target),
			size = UDim2.fromOffset(45, 18),
			position = UDim2.new(1, -45, 0, 0),
			font = MenuTheme.Font.Heading,
			textSize = math.max(11, small),
			color = ink,
			align = Enum.TextXAlignment.Right,
		})
		if not tight then
			Components.Label(row, {
				name = "LobbyChallengeDetail",
				text = if challenge.stat == "hits" then string.format("Land %d confirmed hits", challenge.target)
					elseif challenge.stat == "shots" then string.format("Fire %d accepted rounds", challenge.target)
					else challenge.description,
				size = UDim2.new(1, 0, 0, 17),
				position = UDim2.fromOffset(0, 19),
				textSize = math.max(11, small - 1),
				color = theme.Muted,
				truncate = Enum.TextTruncate.AtEnd,
			})
		end
		local rail, fill = Components.Bar(row, leftW - 16, 3, ink, "617285")
		rail.Position = UDim2.fromOffset(0, challengeRowH - 8)
		fill.Size = UDim2.fromScale(math.clamp(value / challenge.target, 0, 1), 1)
	end
	challengeButton.NextSelectionRight = briefing
	briefing.NextSelectionLeft = challengeButton
	deploy.NextSelectionLeft = challengeButton

	-- Network latency belongs with the currently selected destination.
	local pingLabel: TextLabel
	if briefingPhoto >= 20 then
		pingLabel = Components.Label(briefing, {
			name = "SessionStrip", text = "",
			size = UDim2.fromOffset(65, 20),
			position = UDim2.new(1, -7, 0, 5),
			anchor = Vector2.new(1, 0),
			align = Enum.TextXAlignment.Center,
			textSize = math.max(10, small - 1),
			font = MenuTheme.Font.Heading,
			color = "B6E5EF",
			zIndex = 6,
		})
		pingLabel.BackgroundColor3 = Color3.fromHex("0A121A")
		pingLabel.BackgroundTransparency = 0.18
	else
		pingLabel = briefing:FindFirstChild("Session") :: TextLabel
		pingLabel.Name = "SessionStrip"
	end
	local function refreshPing()
		local ping = math.floor((player:GetNetworkPing() or 0) * 1000 + 0.5)
		pingLabel.Text = string.format("%d ms", ping)
	end
	refreshPing()
	task.spawn(function()
		while pingLabel.Parent do
			task.wait(2)
			if pingLabel.Parent then
				refreshPing()
			end
		end
	end)
	-- Bottom-left: last match result (when available).
	if player:GetAttribute("VFMenuReplay") and ctx.lastResult then
		local last = ctx.lastResult()
		local panel = Components.Frame(parent, {
			name = "LastMatch",
			size = UDim2.fromOffset(leftW, 62),
			position = UDim2.new(0, dock.x, 1, -marginB - 62),
			transparency = 1,
		})
		local winner = tostring(last.winner)
		local verdict = if winner == "" or winner == "Draw" then "DRAW" else string.upper(winner) .. " WON"
		text(panel, string.upper(tostring(last.mode)) .. "   /   " .. verdict, 0.02, 0, 0.96, 20, small, theme.Text)
		text(panel, "VANTA  " .. tostring(tonumber(last.vanta) or 0), 0.02, 22, 0.32, 24, body, "72E4F9")
		text(panel, "LUMEN  " .. tostring(tonumber(last.lumen) or 0), 0.365, 22, 0.33, 24, body, theme.Amber)
		text(
			panel,
			string.format("%d K  %d D", tonumber(last.kills) or 0, tonumber(last.deaths) or 0),
			0.71,
			22,
			0.28,
			24,
			small,
			theme.Text
		)

	end
end
local function careerScreen(ctx: Context, parent: Instance)
	local list = scroll(parent, ctx)
	local profile = ctx.profile()
	local progress = MenuData.Progress(profile.xp)
	header(ctx, list, "Career", "Rank and combat record.", MenuTheme.Color.Cyan, ctx.actions.back)

	local rankProgress = RankData.Progress(profile.xp)
	local form = MenuTheme.Form(ctx.layout.width, ctx.layout.height)
	local compact = form.compact
	local rank = card(ctx, list, if compact then 80 else 126)
	Components.Label(rank, {
		text = string.format("LEVEL %d   /   %s", progress.level, string.upper(progress.tier)),
		size = UDim2.new(1, -32, 0, if compact then 22 else 28),
		position = UDim2.fromOffset(16, if compact then 8 else 12),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = fs(ctx, if compact then 18 else 22),
	})
	Components.Label(rank, {
		text = string.format("%d / %d XP to the next level", progress.into, progress.span),
		size = UDim2.new(1, -32, 0, 16),
		position = UDim2.fromOffset(16, if compact then 28 else 44),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 11),
	})
	local rail, fill = Components.Bar(rank, 300, math.max(5, px(ctx, 6)), MenuTheme.Color.Cyan)
	rail.Position = UDim2.fromOffset(16, if compact then 48 else 68)
	rail.Size = UDim2.new(1, -32, 0, math.max(5, px(ctx, 6)))
	fill.Size = UDim2.fromScale(progress.fraction, 1)
	Components.Label(rank, {
		text = if rankProgress.next
			then string.format("NEXT   %s   //   %d XP remaining", rankProgress.next.name, rankProgress.xpToNext)
			else "MAXIMUM RANK REACHED",
		size = UDim2.new(1, -32, 0, 16),
		position = UDim2.fromOffset(16, if compact then 56 else 82),
		color = MenuTheme.Color.Amber,
		font = MenuTheme.Font.Mono,
		textSize = fs(ctx, 10),
	})
	if not compact then
		Components.Label(rank, {
			text = "Combat statistics cover this session.",
			size = UDim2.new(1, -32, 0, 14),
			position = UDim2.fromOffset(16, 102),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 10),
		})
	end

	-- The full ladder, so a player can read what each level band means.
	local ladderCols = if compact and form.wide then 2 else 1
	local ladderRows = math.ceil(#RankData.Ladder / ladderCols)
	local ladderStep = if compact then 23 else 30
	local ladder = card(ctx, list, 40 + ladderRows * ladderStep)
	Components.Label(ladder, {
		text = "RANK LADDER",
		size = UDim2.new(1, -32, 0, 20),
		position = UDim2.fromOffset(16, 8),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 13),
	})
	for i, band in RankData.Ladder do
		local col = (i - 1) % ladderCols
		local row = math.floor((i - 1) / ladderCols)
		local rowY = 32 + row * ladderStep
		local x0 = if ladderCols == 2 then col * 0.5 else 0
		local active = band.index == rankProgress.rank.index
		local passed = band.index < rankProgress.rank.index
		Components.Frame(ladder, {
			size = UDim2.fromOffset(8, 8),
			position = UDim2.new(x0, 16, 0, rowY + 6),
			color = band.accent,
			radius = 4,
			name = "Band" .. i,
		})
		Components.Label(ladder, {
			text = string.format("%s   /   LV %d+", band.name, band.minLevel),
			size = if compact then UDim2.new(1 / ladderCols, -112, 0, 20) else UDim2.new(0.4, -32, 0, 20),
			position = UDim2.new(x0, 32, 0, rowY),
			color = if active then MenuTheme.Color.Text else MenuTheme.Color.Muted,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 12),
		})
		if not compact then
			Components.Label(ladder, {
				text = band.motto,
				size = UDim2.new(0.4, 0, 0, 22),
				position = UDim2.new(0.42, 0, 0, rowY),
				color = MenuTheme.Color.Dim,
				font = MenuTheme.Font.Body,
				textSize = fs(ctx, 10),
				truncate = Enum.TextTruncate.AtEnd,
			})
		end
		Components.Label(ladder, {
			text = if active then "CURRENT" elseif passed then "PASSED" else "LOCKED",
			size = UDim2.fromOffset(64, 20),
			position = UDim2.new(x0 + (if ladderCols == 2 then 0.5 else 1), -16, 0, rowY),
			anchor = Vector2.new(1, 0),
			color = if active
				then MenuTheme.Color.Amber
				elseif passed then MenuTheme.StatusColor("Positive", ctx.colorblind())
				else MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 10),
			align = Enum.TextXAlignment.Right,
		})
	end

	local accuracy = if profile.shots > 0
		then string.format("%d%%", math.floor(profile.hits / profile.shots * 100 + 0.5))
		else "--"
	if ctx.layout.width < 620 then
		local first = card(ctx, list, 82)
		statTile(ctx, first, 0, 0.32, "Shots", tostring(profile.shots))
		statTile(ctx, first, 0.34, 0.32, "Hits", tostring(profile.hits), MenuTheme.Color.Amber)
		statTile(ctx, first, 0.68, 0.32, "Accuracy", accuracy, MenuTheme.Color.Cyan)
		local second = card(ctx, list, 82)
		statTile(ctx, second, 0, 0.49, "Matches", tostring(profile.matches))
		statTile(ctx, second, 0.51, 0.49, "Credits", tostring(profile.credits))
		return
	end
	local stats = card(ctx, list, if compact then 82 else 96)
	local cols = { 0, 0.2, 0.4, 0.6, 0.8 }
	statTile(ctx, stats, cols[1], 0.19, "Shots", tostring(profile.shots))
	statTile(ctx, stats, cols[2], 0.19, "Hits", tostring(profile.hits), MenuTheme.Color.Amber)
	statTile(ctx, stats, cols[3], 0.19, "Accuracy", accuracy, MenuTheme.Color.Cyan)
	statTile(ctx, stats, cols[4], 0.19, "Matches", tostring(profile.matches))
	statTile(ctx, stats, cols[5], 0.19, "Credits", tostring(profile.credits))
end

-- CHALLENGES ---------------------------------------------------------------
local function challengesScreen(ctx: Context, parent: Instance)
	local profile = ctx.profile()
	local form = MenuTheme.Form(ctx.layout.width, ctx.layout.height)
	local page = Components.Frame(parent, {
		name = "ChallengePage",
		size = UDim2.fromScale(0.94, 1),
		position = UDim2.fromScale(0.03, 0),
		transparency = 1,
	})
	local w, h = page.AbsoluteSize.X, page.AbsoluteSize.Y
	local portrait = form.portrait
	local tight = h < 180
	local width = if portrait then w else math.min(w * 0.48, math.clamp(w * 0.30, 232, 440))
	local nameSize = math.max(15, fs(ctx, if form.compact then 17 else 21))
	local bodySize = math.max(13, fs(ctx, if form.compact then 15 else 16))
	local titleSize = fs(ctx, if tight then 19 elseif form.compact then 23 else 28)
	local pitch = nameSize + bodySize + (if tight then 19 elseif form.compact then 30 else 45)
	local rows = #MenuData.Challenges * pitch
	local headH = if tight then titleSize + 6 else titleSize + 22
	local left = w - width
	local top = if portrait then h - rows else math.max(0, math.floor((h - headH - rows) * 0.38))
	local headY = if portrait then 4 else top
	local rowY = if portrait then top else top + headH

	-- Reserve the actual opening for the live operator. On a phone the
	-- objectives sit below the stage instead of across the actor's chest.
	local stageX = if portrait then 0 else 92
	local stageY = if portrait then 52 else 0
	Components.Frame(parent, {
		name = "ChallengeStage",
		position = UDim2.new(0.03, stageX, 0, stageY),
		size = UDim2.fromOffset(if portrait then w else left - stageX - 8, if portrait then rowY - stageY - 10 else h),
		transparency = 1,
	})
	if portrait then
		local veil = Components.Frame(page, {
			name = "TitleFade",
			position = UDim2.fromOffset(-120, -12),
			size = UDim2.new(1, 240, 0, 72),
			color = MenuTheme.Color.Void,
		})
		local shade = Instance.new("UIGradient")
		shade.Rotation = 90
		shade.Transparency = NumberSequence.new(0.12, 1)
		shade.Parent = veil
		local wash = Components.Frame(page, {
			name = "FloorFade",
			position = UDim2.fromOffset(-120, rowY - 44),
			size = UDim2.new(1, 240, 0, rows + 180),
			color = MenuTheme.Color.Void,
		})
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(44 / (rows + 180), 0.10),
			NumberSequenceKeypoint.new(1, 0.02),
		})
		fade.Parent = wash
	end

	local back = Components.Button(page, {
		name = "Back",
		text = "BACK",
		transparent = true,
		size = UDim2.fromOffset(84, 42),
		anchor = if portrait then Vector2.xAxis else Vector2.zero,
		position = UDim2.new(if portrait then 1 else 0, 0, 0, 3),
		textSize = fs(ctx, 15),
		onActivate = ctx.actions.back,
	})
	local gui = page:FindFirstAncestorOfClass("ScreenGui")
	local focus = game:GetService("GuiService")
	local previous = focus.SelectedObject
	local input = game:GetService("UserInputService").PreferredInput
	local keyboard = input == Enum.PreferredInput.KeyboardAndMouse and gui and gui:GetAttribute("VFFocusRing")
	if keyboard or input == Enum.PreferredInput.Touch then
		if gui and previous and previous:IsDescendantOf(gui) and previous.Name:match("^Nav_") then
			local outline = previous:FindFirstChildOfClass("UIStroke")
			if outline then
				outline.Transparency = 1
			end
			focus.SelectedObject = nil
		end
		if keyboard and not focus.SelectedObject then
			focus.SelectedObject = back
		end
	end
	local nav = gui and gui:FindFirstChild("Nav_challenges", true)
	if nav and nav:IsA("GuiButton") then
		back.NextSelectionUp = nav
	end

	local showSession = not portrait and not tight and width >= titleSize * 8.6
	Components.Label(page, {
		text = "CHALLENGES",
		name = "Heading",
		position = UDim2.fromOffset(left, headY),
		size = UDim2.fromOffset(
			width - (if portrait then 94 elseif showSession then width * 0.38 else 0),
			titleSize + 5
		),
		font = MenuTheme.Font.Display,
		textSize = titleSize,
	})
	if showSession then
		Components.Label(page, {
			text = "THIS SESSION",
			position = UDim2.fromOffset(left + width * 0.62, headY),
			size = UDim2.fromOffset(width * 0.38, titleSize + 5),
			align = Enum.TextXAlignment.Right,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 13),
			color = MenuTheme.Color.Muted,
		})
	end
	if not tight then
		Components.Frame(page, {
			position = UDim2.fromOffset(left, headY + titleSize + 9),
			size = UDim2.fromOffset(34, 2),
			color = MenuTheme.Color.Amber,
		})
	end
	for index, challenge in MenuData.Challenges do
		local value = MenuData.ChallengeProgress(challenge, profile)
		local complete = value >= challenge.target
		local ink = if complete then MenuTheme.StatusColor("Positive", ctx.colorblind()) else MenuTheme.Color.Cyan
		local row = Components.Frame(page, {
			name = challenge.id,
			position = UDim2.fromOffset(left, rowY + (index - 1) * pitch),
			size = UDim2.fromOffset(width, pitch),
			transparency = 1,
		})
		local mark = Components.Frame(row, {
			size = UDim2.fromOffset(9, 9),
			position = UDim2.fromOffset(3, math.floor(nameSize / 2) - 2),
			color = ink,
			transparency = if complete then 0 else 1,
		})
		mark.Rotation = 45
		local line = Instance.new("UIStroke")
		line.Color = Color3.fromHex(ink)
		line.Parent = mark
		local x = if tight then 20 else 24
		local countW = math.ceil(bodySize * (if complete then 4.8 else 3.7))
		Components.Label(row, {
			text = string.upper(challenge.name),
			name = "Objective",
			position = UDim2.fromOffset(x, 0),
			size = UDim2.new(1, -x, 0, nameSize + 4),
			font = MenuTheme.Font.Heading,
			textSize = nameSize,
		})
		local detailY = nameSize + (if tight then 4 else 6)
		Components.Label(row, {
			text = if challenge.stat == "hits"
				then string.format("Land %d hits.", challenge.target)
				elseif challenge.stat == "shots" then string.format("Fire %d rounds.", challenge.target)
				else challenge.description,
			position = UDim2.fromOffset(x, detailY),
			size = UDim2.new(1, -x - countW - 4, 0, bodySize + 3),
			color = MenuTheme.Color.Muted,
			textSize = bodySize,
		})
		Components.Label(row, {
			name = "Progress",
			text = if complete then "COMPLETE" else string.format("%d / %d", value, challenge.target),
			position = UDim2.new(1, -countW, 0, detailY),
			size = UDim2.fromOffset(countW, bodySize + 3),
			color = ink,
			font = MenuTheme.Font.Heading,
			textSize = bodySize,
			align = Enum.TextXAlignment.Right,
		})
		local rail, fill = Components.Bar(row, 200, 3, ink, "617285")
		rail.Position = UDim2.fromOffset(x, detailY + bodySize + (if tight then 6 else 9))
		rail.Size = UDim2.new(1, -x, 0, 3)
		fill.Size = UDim2.fromScale(math.clamp(value / challenge.target, 0, 1), 1)
	end
end

local function storeScreen(ctx: Context, parent: Instance)
	local profile = ctx.profile()
	local form = MenuTheme.Form(ctx.layout.width, ctx.layout.height)
	-- Store is always discoverable. Keep the operator on stage and render
	-- the actual selection instead of inventing a purchasable product.
	local selected = MenuData.Operator(profile.operator)
	if selected then
		ctx.actions.preview(selected.id)
	end
	-- Empty catalogs have no filters or purchase affordances. Pin the
	-- operator caption and keep Back clear of the face in portrait.
	if #MenuData.Products == 0 then
		local flank = form.width > 730 and form.height >= 385
		local page = Components.Frame(parent, {
			name = "StorePreview",
			position = UDim2.new(0.03, 0, 0, 12),
			size = UDim2.new(if flank then 0.42 else 0.94, 0, 1, -24),
			transparency = 1,
		})
		local short = page.AbsoluteSize.Y < 146
		local title =
			header(ctx, page, if short then "Store closed" else "Store", "", MenuTheme.Color.Cyan, ctx.actions.back)
		local back = title:FindFirstChild("Back")
		if back and back:IsA("TextButton") then
			if form.portrait then
				back.Parent = page
				back.AnchorPoint = Vector2.one
				back.Position = UDim2.new(1, -10, 1, 0)
			end
			local gui = page:FindFirstAncestorOfClass("ScreenGui")
			local input = game:GetService("UserInputService").PreferredInput
			local focus = game:GetService("GuiService")
			local previous = focus.SelectedObject
			-- Focus the Back action when opening the empty store by controller
			-- or keyboard, clearing the prior navigation focus outline.
			local storeTab = gui and gui:FindFirstChild("Nav_store", true)
			if storeTab and storeTab:IsA("GuiButton") then
				back.NextSelectionUp = storeTab
			end
			if gui and previous and previous:IsDescendantOf(gui) and previous.Name:match("^Nav_") then
				local outline = previous:FindFirstChildOfClass("UIStroke")
				if outline then
					outline.Transparency = 1
				end
			end
			if
				input == Enum.PreferredInput.Gamepad
				or (input == Enum.PreferredInput.KeyboardAndMouse and gui and gui:GetAttribute("VFFocusRing"))
			then
				focus.SelectedObject = back
			elseif gui and previous and previous:IsDescendantOf(gui) then
				focus.SelectedObject = nil
			end
		end
		if not short then
			Components.Label(page, {
				name = "Availability",
				text = "CLOSED",
				position = UDim2.fromOffset(0, title.Size.Y.Offset + 6),
				size = UDim2.new(1, 0, 0, fs(ctx, 17) + 6),
				textSize = fs(ctx, 17),
				font = MenuTheme.Font.Heading,
				color = MenuTheme.Color.Amber,
			})
		end
		if selected and profile.owned[selected.id] then
			local reserve = if form.portrait then 120 else 0
			local caption = fs(ctx, 15) + 6
			local size = fs(ctx, if form.compact then 26 else 44)
			Components.Label(page, {
				name = "CurrentOperator",
				text = string.upper(selected.name),
				anchor = Vector2.new(0, 1),
				position = UDim2.new(0, 0, 1, -caption),
				size = UDim2.new(1, -reserve, 0, size + 6),
				font = MenuTheme.Font.Display,
				textSize = size,
				truncate = Enum.TextTruncate.AtEnd,
			})
			Components.Label(page, {
				text = "EQUIPPED",
				anchor = Vector2.new(0, 1),
				position = UDim2.fromScale(0, 1),
				size = UDim2.new(1, -reserve, 0, caption),
				font = MenuTheme.Font.Heading,
				textSize = fs(ctx, 15),
				color = MenuTheme.Color.Cyan,
			})
		end
		return
	end
	local list = scroll(parent, ctx, true)
	header(ctx, list, "Store", "", MenuTheme.Color.Cyan, ctx.actions.back)
	local function row(title: string, detail: string, accent: string)
		local item = Components.Frame(list, {
			size = UDim2.new(1, -8, 0, if form.compact then 58 else 78),
			transparency = 1,
		})
		item.LayoutOrder = nextOrder(list)
		Components.Label(item, {
			text = string.upper(title),
			size = UDim2.new(1, -8, 0, if form.compact then 26 else 36),
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, if form.compact then 18 else 24),
			color = MenuTheme.Color.Text,
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(item, {
			text = detail,
			position = UDim2.fromOffset(0, if form.compact then 27 else 37),
			size = UDim2.new(1, -8, 0, 22),
			textSize = fs(ctx, 14),
			color = accent,
			truncate = Enum.TextTruncate.AtEnd,
		})
	end
	if selected and profile.owned[selected.id] then
		row(selected.name, "EQUIPPED", MenuTheme.Color.Cyan)
	end
	for _, product in MenuData.Products do
		local state = if profile.owned[product.id]
			then "OWNED"
			else string.format("%d %s   /   UNAVAILABLE", product.price, product.currency)
		if product.id ~= profile.operator then
			row(product.name, state, MenuTheme.Color.Muted)
		end
	end
end

-- SETTINGS -----------------------------------------------------------------
type Row = {
	id: string,
	label: string,
	hint: string,
	min: number?,
	max: number?,
	step: number?,
	suffix: string?,
	values: { string }?,
	info: boolean?,
}

local SETTING_ROWS: { Row } = {
	{
		id = "VFGraphicsPreset",
		label = "Graphics preset",
		hint = "For more FPS, lower Roblox Graphics Quality too.",
		values = { "Low", "Medium", "High" },
	},
	{
		id = "VFVolumeMaster",
		label = "Master volume",
		hint = "Overall game audio.",
		min = 0,
		max = 100,
		step = 10,
		suffix = "%",
	},
	{
		id = "VFVolumeWeapons",
		label = "Weapon volume",
		hint = "Fire and reload cues.",
		min = 0,
		max = 100,
		step = 10,
		suffix = "%",
	},
	{
		id = "VFVolumeFoley",
		label = "Equipment volume",
		hint = "Movement and gear.",
		min = 0,
		max = 100,
		step = 10,
		suffix = "%",
	},
	{
		id = "VFVolumeFootsteps",
		label = "Footstep volume",
		hint = "Footfalls and surface cues.",
		min = 0,
		max = 100,
		step = 10,
		suffix = "%",
	},
	{
		id = "VFVolumeMusic",
		label = "Music volume",
		hint = "Menu music group.",
		min = 0,
		max = 100,
		step = 10,
		suffix = "%",
	},
	{
		id = "VFVolumeAmbience",
		label = "Ambience volume",
		hint = "Menu ambience group.",
		min = 0,
		max = 100,
		step = 10,
		suffix = "%",
	},
	{
		id = "VFVolumeInterface",
		label = "Interface volume",
		hint = "Hover, confirm and deploy cues.",
		min = 0,
		max = 100,
		step = 10,
		suffix = "%",
	},
	{
		id = "VFReduceFlash",
		label = "Reduce flash",
		hint = "Off keeps full muzzle flash, impact sparks and the red damage edge. Low softens them. Full removes them.",
		values = { "Off", "Low", "Full" },
	},
	{
		id = "VFReduceShake",
		label = "Reduce camera shake",
		hint = "Off keeps full fire punch, reload tap, landing dip, and hit-marker and score pops. Low softens them. Full removes them.",
		values = { "Off", "Low", "Full" },
	},
	{
		id = "VFReducedMotion",
		label = "Reduce motion",
		hint = "Removes camera bob, recoil kick and intro motion.",
		min = 0,
		max = 1,
		step = 1,
	},
	{
		id = "VFTextScale",
		label = "Text size",
		hint = "Scales menu labels and readouts. Session only.",
		min = 100,
		max = 130,
		step = 15,
		suffix = "%",
	},
	{
		id = "VFColorblind",
		label = "Color-blind palette",
		hint = "Cyan and white status labels.",
		min = 0,
		max = 1,
		step = 1,
	},
	{
		id = "VFCameraMotion",
		label = "Camera motion",
		hint = "Scales head bob and landing dip.",
		min = 0,
		max = 100,
		step = 25,
		suffix = "%",
	},
	{
		id = "VFFieldView",
		label = "Field of view",
		hint = "First-person base field of view.",
		min = 65,
		max = 90,
		step = 5,
		suffix = "°",
	},
	{
		id = "VFMenuPerspective",
		label = "Camera perspective",
		hint = "Starting perspective when you deploy.",
		values = { "TPS", "FPS", "Fists" },
	},
	{
		id = "VFSensitivity",
		label = "Mouse sensitivity",
		hint = "Scales mouse look in gameplay.",
		min = 25,
		max = 200,
		step = 5,
		suffix = "%",
	},
	{
		id = "VFAdsSensitivity",
		label = "ADS sensitivity",
		hint = "Separate focus sensitivity multiplier.",
		min = 25,
		max = 200,
		step = 5,
		suffix = "%",
	},
}

local function settingText(row: Row, value: any): string
	if row.values then
		if typeof(value) == "string" then
			return string.upper(value)
		end
		return string.upper(row.values[1])
	end
	if row.max == 1 and row.min == 0 then
		return if value == 1 or value == true then "ON" else "OFF"
	end
	local number = if typeof(value) == "number" then value else (row.min or 0)
	return tostring(number) .. (row.suffix or "")
end

local function settingsScreen(ctx: Context, parent: Instance, rebuild: () -> ())
	local list = scroll(parent, ctx)
	header(
		ctx,
		list,
		"Settings",
		"Changes take effect immediately for this session.",
		MenuTheme.Color.Amber,
		ctx.actions.back
	)
	local form = MenuTheme.Form(ctx.layout.width, ctx.layout.height)
	local columns = if ctx.layout.width >= 1100 and not form.portrait then 2 else 1
	local host: Instance = list
	local gridRow = if form.compact then 50 else fs(ctx, 15) + 2 * math.ceil(fs(ctx, 12) * 1.3) + 40
	if columns > 1 then
		local gridHost = Instance.new("Frame")
		gridHost.Name = "SettingsGrid"
		gridHost.BackgroundTransparency = 1
		gridHost.BorderSizePixel = 0
		gridHost.Size = UDim2.new(1, -10, 0, 0)
		gridHost.AutomaticSize = Enum.AutomaticSize.Y
		gridHost.LayoutOrder = 2
		gridHost.Parent = list
		local grid = Instance.new("UIGridLayout")
		grid.CellPadding = UDim2.fromOffset(12, 8)
		grid.CellSize = UDim2.new(1 / columns, -8, 0, gridRow)
		grid.FillDirectionMaxCells = columns
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = gridHost
		host = gridHost
	end
	for index, row in SETTING_ROWS do
		local value = ctx.setting(row.id)
		local narrow = ctx.layout.width < 520
		-- Hint text wraps and the row grows with the text scale, so hints do
		-- not clip at 115% or 130%.
		local labelSize = fs(ctx, 15)
		local hintSize = fs(ctx, 12)
		local labelHeight = labelSize + 8
		local hintHeight = math.ceil(hintSize * 1.3) * 2
		local controlHeight = math.max(40, fs(ctx, 16) + 18)
		local hintY = 14 + labelHeight + 4
		local rowHeight = if form.compact and not narrow
			then 50
			elseif columns > 1 then gridRow
			elseif narrow then hintY + hintHeight + 10 + controlHeight + 12
			else math.max(76, hintY + hintHeight + 14, controlHeight + 22)
		local box = if columns > 1
			then Components.Frame(host, {
				size = UDim2.fromScale(1, 1),
				color = MenuTheme.Color.Panel,
				transparency = 0.49,
				radius = MenuTheme.Chrome.Radius,
				name = "Card",
			})
			else card(ctx, host, rowHeight)
		box.LayoutOrder = index
		box.BackgroundTransparency = 1
		local edge = box:FindFirstChildOfClass("UIStroke")
		if edge then
			edge.Transparency = 1
		end
		if columns == 1 then
			box.Size = UDim2.new(1, -8, 0, rowHeight)
		end
		-- One control cluster measured from the right edge: [−] gap [value]
		-- gap [+]. The label column stops 12 px before the minus button.
		local buttonWidth = if form.compact then 41 else px(ctx, 44) + 16
		local controlGap = 8
		local valueWidth = if form.compact then 82 else px(ctx, if narrow then 80 else 110) + 20
		local valueX = buttonWidth + 14 + controlGap + valueWidth
		local minusX = valueX + controlGap + buttonWidth
		local labelWidth = UDim2.new(1, if narrow then -32 else -(minusX + 28), 0, labelHeight)
		local hintWidth = UDim2.new(1, if narrow then -32 else -(minusX + 28), 0, hintHeight)
		local controlY = if narrow then hintY + hintHeight + 8 + controlHeight / 2 else rowHeight / 2
		Components.Label(box, {
			text = row.label,
			size = labelWidth,
			position = UDim2.fromOffset(
				18,
				math.floor(if form.compact and not narrow then (rowHeight - labelHeight) / 2 else 14)
			),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = labelSize,
			truncate = Enum.TextTruncate.AtEnd,
		})
		if not form.compact or narrow then
			Components.Label(box, {
				text = row.hint,
				size = hintWidth,
				position = UDim2.fromOffset(18, hintY),
				color = MenuTheme.Color.Dim,
				font = MenuTheme.Font.Body,
				textSize = hintSize,
				wrap = true,
			})
		end
		Components.Label(box, {
			text = settingText(row, value),
			size = UDim2.fromOffset(valueWidth, controlHeight),
			position = UDim2.new(1, -valueX, 0, controlY),
			anchor = Vector2.new(0, 0.5),
			color = MenuTheme.Color.Amber,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 14),
			align = Enum.TextXAlignment.Center,
			name = "Value",
		})
		local minus = Components.Button(box, {
			text = "-",
			size = UDim2.fromOffset(buttonWidth, controlHeight),
			position = UDim2.new(1, -minusX, 0, controlY),
			anchor = Vector2.new(0, 0.5),
			textSize = fs(ctx, 16),
			accent = MenuTheme.Color.Cyan,
			onActivate = function()
				ctx.actions.setting(row.id, -1)
				rebuild()
			end,
		})
		local plus = Components.Button(box, {
			text = "+",
			size = UDim2.fromOffset(buttonWidth, controlHeight),
			position = UDim2.new(1, -buttonWidth - 14, 0, controlY),
			anchor = Vector2.new(0, 0.5),
			textSize = fs(ctx, 16),
			accent = MenuTheme.Color.Cyan,
			onActivate = function()
				ctx.actions.setting(row.id, 1)
				rebuild()
			end,
		})
		for _, step in { minus, plus } do
			step.BackgroundTransparency = 1
			step.TextSize = fs(ctx, 22)
			step.TextColor3 = Color3.fromHex(MenuTheme.Color.Cyan)
			local stepEdge = step:FindFirstChildOfClass("UIStroke")
			if stepEdge then
				stepEdge.Transparency = 1
			end
		end
	end

	-- Input reference: read-only truth about the current session bindings.
	local bindings = ctx.bindings()
	local names: { string } = {}
	for name in bindings do
		table.insert(names, name)
	end
	table.sort(names)
	local parts: { string } = {}
	for _, name in names do
		table.insert(parts, name .. " " .. bindings[name])
	end
	local keyTitleSize = fs(ctx, 15)
	local keyBodySize = fs(ctx, 12)
	local keyTitleH = keyTitleSize + 8
	local keyLine = math.ceil(keyBodySize * 1.3)
	local keyBodyH = keyLine * 2
	local keys =
		card(ctx, list, if form.compact then 32 else math.max(108, 10 + keyTitleH + 2 + keyBodyH + 4 + keyBodyH + 10))
	keys.LayoutOrder = 40
	if form.compact then
		Components.Label(keys, {
			text = "Jump near low cover to climb. Open controls with F4.",
			size = UDim2.new(1, -32, 1, 0),
			position = UDim2.fromOffset(16, 0),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 12),
			wrap = true,
		})
	else
		Components.Label(keys, {
			text = "KEYBOARD BINDINGS (SESSION)",
			size = UDim2.new(1, -32, 0, keyTitleH),
			position = UDim2.fromOffset(16, 10),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = keyTitleSize,
		})
		Components.Label(keys, {
			text = if #parts > 0 then table.concat(parts, "   /   ") else "No bindings loaded.",
			size = UDim2.new(1, -32, 0, keyBodyH),
			position = UDim2.fromOffset(16, 10 + keyTitleH + 2),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Mono,
			textSize = keyBodySize,
			wrap = true,
		})
		Components.Label(keys, {
			text = "Jump near low cover to climb. Press F4 to edit controls in practice.",
			size = UDim2.new(1, -32, 0, keyBodyH),
			position = UDim2.fromOffset(16, 10 + keyTitleH + 2 + keyBodyH + 4),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Body,
			textSize = keyBodySize,
			wrap = true,
		})
	end
	local padTitleSize = fs(ctx, 15)
	local padBodySize = fs(ctx, 13)
	local padMonoSize = fs(ctx, 12)
	local padTitleH = padTitleSize + 8
	local padTextH = math.ceil(padBodySize * 1.3) * 2
	local padMonoH = math.ceil(padMonoSize * 1.3) * 2
	if form.compact then
		return
	end
	local pad = card(
		ctx,
		list,
		math.max(if ctx.layout.width < 630 then 144 else 105, 10 + padTitleH + 2 + padTextH + 4 + padMonoH + 10)
	)
	Components.Label(pad, {
		text = "CONTROLLER AND TOUCH",
		size = UDim2.new(1, -32, 0, padTitleH),
		position = UDim2.fromOffset(16, 10),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = padTitleSize,
	})
	Components.Label(pad, {
		text = "Left stick · Move     Right stick · Look     A · Jump     Start · Lobby",
		size = UDim2.new(1, -32, 0, padTextH),
		position = UDim2.fromOffset(16, 10 + padTitleH + 2),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = padBodySize,
		wrap = true,
	})
	local padParts: { string } = {}
	for _, action in
		{ "Aim", "Pulse", "Reload", "Stow", "Sprint", "Crouch", "Roll", "Evade", "Prone", "View", "Shoulder" }
	do
		local key = ctx.gamepadBinding(action)
		if key then
			local short = string.gsub(key.Name, "^Button", "")
			short = string.gsub(short, "^DPad", "D-Pad ")
			local name = if action == "Pulse" then "Fire" elseif action == "Evade" then "Dive" else action
			table.insert(padParts, short .. " · " .. name)
		end
	end
	Components.Label(pad, {
		text = table.concat(padParts, "    "),
		size = UDim2.new(1, -32, 0, padMonoH),
		position = UDim2.fromOffset(16, 10 + padTitleH + 2 + padTextH + 4),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Mono,
		textSize = padMonoSize,
		wrap = true,
	})
end

export type Screen = { refresh: () -> (), destroy: (() -> ())? }

function Screens.Build(destination: string, parent: Instance, ctx: Context, rebuild: () -> ()): () -> ()
	clear(parent)
	if destination == "play" then
		playScreen(ctx, parent, rebuild)
	elseif destination == "loadout" then
		Armory.loadout(ctx, parent)
	elseif destination == "operators" then
		Armory.operators(ctx, parent)
	elseif destination == "career" then
		careerScreen(ctx, parent)
	elseif destination == "challenges" then
		challengesScreen(ctx, parent)
	elseif destination == "store" then
		storeScreen(ctx, parent)
	else
		settingsScreen(ctx, parent, rebuild)
	end
	return rebuild
end

return Screens
