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

export type Actions = {
	playlist: (string) -> (),
	preview: (string) -> (),
	turn: (number) -> (),
	build: (number) -> (),
	navigate: (string) -> (),
	selectOperator: (string) -> (),
	selectWeapon: (string) -> (),
	deploy: (string) -> (),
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

local function scroll(parent: Instance, ctx: Context?): ScrollingFrame
	local form = if ctx then MenuTheme.Form(ctx.layout.width, ctx.layout.height) else nil
	local compact = form ~= nil and form.compact
	local frame = Instance.new("ScrollingFrame")
	frame.Name = "ScreenScroll"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	-- Match the 2.5% inset the PLAY deployment panel uses so every page has
	-- the same left/right rhythm.
	frame.Size = UDim2.fromScale(0.94, 1)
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
		transparency = MenuTheme.Chrome.CardTransparency,
		radius = MenuTheme.Chrome.Radius,
		name = "Card",
	})
	frame.LayoutOrder = nextOrder(list)
	return frame
end

local function pill(object: Instance, color: string)
	Components.Corner(object, MenuTheme.Radius.Pill)
	Components.Stroke(object, color, 0.65, 1)
end

local function chip(ctx: Context, parent: Instance, text: string, accent: string, x: number, y: number): TextLabel
	local label = Components.Label(parent, {
		text = text,
		size = UDim2.fromOffset(math.max(px(ctx, 84), #text * fs(ctx, 9)), px(ctx, 20) + 2),
		position = UDim2.fromOffset(x, y),
		color = accent,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 10),
		align = Enum.TextXAlignment.Center,
	})
	pill(label, accent)
	return label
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
-- Reference composition: a minimal briefing card on the left (map, mode,
-- squad, one objective), the operator in the centre, and the kit + single
-- dominant DEPLOY action bottom-right. Playlist, map choice, queue and mode
-- rotation live in a dedicated overlay, not in the briefing card.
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
	local rotationMap = if versus then ReplicatedStorage:GetAttribute("VFRotationMap") or "DeadHarbor" else "DeadHarbor"
	local rotation = require(shared.MapRotationConfig).Get(rotationMap)
	local title = if pendingMode then "Map vote" elseif not harbor then "Foundry" elseif rotation then rotation.name else map.name
	local mode = if versus then ReplicatedStorage:GetAttribute("VFMatchMode") else Armory.mode()
	local spec = require(shared.GameModeConfig).Get(mode)
	local briefingMode = if pendingMode then pendingMode elseif not harbor then "PRACTICE"
		elseif versus or queued then string.upper(spec.label)
		else "SOLO RELAY"
	local expanded = ctx.state.playlistExpanded or queued
	local catalog = require(shared.TrialArsenal)
	local primary = catalog.get(player:GetAttribute("VFTrialPrimary") or profile.primary)
	local secondary = catalog.get(player:GetAttribute("VFSide") or profile.secondary)
	local operator = MenuData.Operator(profile.operator)
	local operatorName = if operator then operator.name else "ZERO"
	local heading = math.clamp(fs(ctx, 34), 24, 58)
	-- Compact landscape keeps the 11 px readable minimum from MenuTheme.TextSize.
	local body = if compact then 13 else fs(ctx, 15)
	local small = if compact then 12 else fs(ctx, 13)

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
			local function option(name: string, label: string, detail: string, x: number, y: number,
				width: number, height: number, disabled: boolean, highlighted: boolean, activate: () -> ())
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
				local nameLabel = Components.Label(tile, {
					name = "ModeName",
					text = label,
					size = UDim2.new(1, -2 * padding, 0, if large then 30 else 20),
					position = UDim2.fromOffset(padding, math.floor(height / 2) - (if large then 27 else 20)),
					color = if disabled then theme.Dim elseif highlighted then theme.Amber else theme.Text,
					font = MenuTheme.Font.Heading,
					textSize = if large then 20 elseif width < 205 then 13 else 16,
				})
				nameLabel.FontFace = Components.Face(Enum.FontWeight.Bold)
				Components.Label(tile, {
					name = "ModeDetail",
					text = detail,
					size = UDim2.new(1, -2 * padding, 0, if large then 36 else 18),
					position = UDim2.fromOffset(padding, math.floor(height / 2) + 1),
					color = theme.Muted,
					font = MenuTheme.Font.Mono,
					textSize = if large then 13 else 11,
					wrap = large,
				})
			end
			local available = MenuData.InBuild("DeadHarbor", active, practice)
			local joining = liveMatch and require(shared.MapRotationConfig).Get(ReplicatedStorage:GetAttribute("VFRotationMap"))
			local soloDisabled = not available or pendingMode ~= nil
			option("Map_DeadHarbor", if joining then "JOIN MATCH" else "SOLO RELAY",
				if soloDisabled then "UNAVAILABLE" elseif joining then string.upper(joining.name) else "DEAD HARBOR",
				0, 0, fit.locationWidth, fit.locationHeight, soloDisabled, false, function()
					ctx.state.playlistExpanded = false
					ctx.actions.deploy("DeadHarbor")
				end)
			local range = MenuData.InBuild("TrainingFacility", active, practice)
			option("Map_TrainingFacility", "PRACTICE", if range then "FOUNDRY" else "UNAVAILABLE",
				fit.locationWidth + fit.locationGap, 0, fit.locationWidth, fit.locationHeight, not range, false, function()
					ctx.state.playlistExpanded = false
					ctx.actions.deploy("TrainingFacility")
				end)
			if not available or liveMatch then
				selector.Size = UDim2.new(1, 0, 0, fit.locationHeight)
				return
			end
			Components.Label(selector, {
				name = "ModeHeading",
				text = if pendingMode then "JOIN THE OPEN MAP VOTE"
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
			for i, id in gameModes.Order do
				local entry = gameModes.Get(id)
				local disabled = pendingMode ~= nil and pendingMode ~= id
				local x = ((i - 1) % fit.modeColumns) * (fit.modeWidth + fit.modeGap)
				local y = fit.locationHeight + 30 + math.floor((i - 1) / fit.modeColumns) * (fit.modeHeight + fit.modeGap)
				local detail = if disabled then "UNAVAILABLE" elseif pendingMode then "JOIN VOTE"
					elseif fit.modeWidth >= 290 and fit.modeHeight >= 82 then entry.objective
					else labels[i]
				option(id, if fit.modeWidth < 144 then labels[i] else entry.label,
					if not disabled and not pendingMode and fit.modeWidth < 144 then "PVP" else detail,
					x, y, fit.modeWidth, fit.modeHeight, disabled, pendingMode == id or (not localQueue and Armory.mode() == id),
					function()
						if localQueue then
							ctx.actions.queue("queue", id)
						else
							ctx.actions.playlist(id)
						end
					end)
			end
			return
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
			local deadline = ReplicatedStorage:GetAttribute("VFVoteEnd")
			local label = if w < 520 then spec.id else spec.label
			local remaining = if deadline then math.max(0, math.ceil(deadline - workspace:GetServerTimeNow())) else nil
			galleryLabel.Text = label .. "   /   " .. (if remaining then tostring(remaining) .. "s" else "WAITING FOR PLAYER")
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
					if voteId then
						ctx.actions.vote(voteId, entry.id)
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
				local mine = player:GetAttribute("VFVoteChoice") == entry.id
				local count = ReplicatedStorage:GetAttribute(key) or 0
				votesLabel.Text = tostring(count) .. (if count == 1 then " VOTE" else " VOTES") .. (if mine then "  /  YOU" else "")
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

	-- One transparent target keeps map and mode together over the live harbor.
	local roster = ctx.party()
	local squad = roster.members
	local partyKnown = roster.status == "solo" or roster.status == "party"
	local squadCount = #squad
	local stacked = w < 620
	local portrait = w < h and stacked
	local tight = h < 150
	local briefingW = math.floor(w * (if portrait then 0.58 else 0.35))
	local panelTop = math.clamp(math.round(h * 0.06), 3, 36)
	local replay = player:GetAttribute("VFMenuReplay") and ctx.lastResult ~= nil
	local twoLines = h >= 154 and not replay and title:find(" ") ~= nil and #title <= 16
	local words = if twoLines then string.upper(title):gsub(" ", "\n", 1) else string.upper(title)
	local longest = 1
	for line in words:gmatch("[^\n]+") do
		longest = math.max(longest, #line)
	end
	local titleSize = math.floor(math.min(heading * (if twoLines then 2.2 else 1.45),
		briefingW / (0.58 * longest), h * (if twoLines then 0.256 else 0.30)))
	local lineH = math.ceil(titleSize * (if twoLines then 1.85 else 1.1))
	local briefingH = math.max(44, lineH + 34)
	local briefing = Components.Button(parent, {
		name = "OpenPlaylist",
		text = "",
		size = UDim2.fromOffset(briefingW, briefingH),
		position = UDim2.fromOffset(math.floor(w * 0.02), panelTop),
		onActivate = function()
			ctx.state.playlistExpanded = true
			rebuild()
		end,
	})
	local function unbox(button: TextButton)
		button.BackgroundTransparency = 1
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = 1
		end
	end
	unbox(briefing)
	local function mark(host: GuiObject, x: number, y: number, width: number, height: number, angle: number, tint: string)
		local strip = Components.Frame(host, {
			position = UDim2.fromOffset(x, y),
			size = UDim2.fromOffset(width, height),
			color = tint,
		})
		strip.Rotation = angle
	end
	local location = text(briefing, words, 0, 0, 1, lineH, titleSize, "F6FAFF")
	location.Name = "Location"
	location.TextTruncate = Enum.TextTruncate.None
	location.LineHeight = 0.89
	location.FontFace = Components.Face(Enum.FontWeight.Heavy)
	location.TextStrokeTransparency = 0.68
	local modeH = math.clamp(small + 2, 13, 20)
	for i = 0, 1 do
		mark(briefing, 3 + i * 6, lineH + 6, 3, modeH, 18, theme.Amber)
	end
	local modeLabel = text(briefing, briefingMode, 0, lineH, 1, modeH + 12, modeH, theme.Amber)
	modeLabel.Position = UDim2.fromOffset(20, lineH)
	modeLabel.Size = UDim2.fromOffset(math.min(briefingW - 36, math.ceil(#briefingMode * modeH * 0.62)), modeH + 12)
	local drop = Components.Frame(modeLabel, {
		name = "ModeChevron",
		size = UDim2.fromOffset(14, 12),
		transparency = 1,
	})
	local function placeArrow()
		drop.Position = UDim2.fromOffset(math.min(modeLabel.TextBounds.X, modeLabel.AbsoluteSize.X) + 6, modeH / 2)
	end
	modeLabel:GetPropertyChangedSignal("TextBounds"):Connect(placeArrow)
	placeArrow()
	mark(drop, 0, 5, 7, 2, 40, theme.Amber)
	mark(drop, 5, 5, 7, 2, -40, theme.Amber)
	modeLabel.FontFace = Components.Face(Enum.FontWeight.Bold)
	modeLabel.TextStrokeTransparency = 0.36
	-- Bottom-right: kit summary and the single dominant action ------------------
	-- Tight landscape keeps DEPLOY on the right so the operator stays visible
	-- in the centre band instead of sitting behind a full-width action bar.
	-- Narrow PLAY keeps DEPLOY on the right, but the previous 240 px bar
	-- covered the operator. Cap the action column so the hero stays readable.
	local rightW = if portrait
		then math.floor(w * 0.48)
		elseif tight then math.clamp(math.round(w * 0.34), 148, 176)
		elseif stacked then math.clamp(math.round(w * 0.34), 164, 200)
		else math.clamp(math.round(w * 0.238), 180, 332)
	local deployH = if tight
		then 36
		elseif stacked then math.clamp(math.round(h * 0.12), 36, 46)
		else math.clamp(math.round(h * 0.115), 42, 68)
	-- Two compact rows need 50px; three 16px rows need 58px with padding.
	local kitH = if portrait
		then 54
		elseif tight then 54
		elseif stacked then math.max(58, math.round(h * 0.20))
		else math.clamp(math.round(h * 0.12), 58, 72)
	local marginR = if portrait then 2 elseif stacked then 6 else math.round(w * 0.032)
	-- Footer band stays inside the safe area so the launch caption and
	-- session strip never touch the screen edge.
	local marginB = if portrait then 38 elseif compact then -8 else math.max(16, math.round(h * 0.04))
	-- Social is independent of the map card, aligned with its top edge.
	-- A compact closed state protects the hero and avoids eager presence calls.
	local socialW = math.min(rightW, math.max(88, w - briefingW - marginR - 12))
	local socialH = if tight then 30 else 40
	local social = Components.Frame(parent, {
		name = "TopRightSocial",
		size = UDim2.fromOffset(socialW, socialH),
		position = UDim2.new(1, -marginR, 0, panelTop),
		anchor = Vector2.new(1, 0),
		color = theme.Ink,
		transparency = 1,
		radius = MenuTheme.Chrome.Radius,
	})
	local friendsButton: TextButton
	friendsButton = Components.Button(social, {
		name = "FriendsInvite",
		text = if portrait
			then "+ FRIENDS"
			elseif partyKnown then string.format("SQUAD %d  /  + FRIENDS", squadCount)
			else "PARTY --  /  + FRIENDS",
		size = UDim2.fromScale(1, 1),
		transparent = true,
		textSize = small,
		onActivate = function()
			local room = h - panelTop - marginB - deployH - kitH - 24
			-- Very short viewports use a transient right-aligned overlay instead
			-- of squeezing the online list into an unreadable few pixels.
			local available = if room >= 132 then room else h - panelTop - 6
			FriendsPanel.Open(
				parent,
				friendsButton,
				math.min(w - marginR, math.max(230, socialW)),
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
	friendsButton.TextXAlignment = Enum.TextXAlignment.Right
	friendsButton.FontFace = Components.Face(Enum.FontWeight.Bold)
	friendsButton.TextStrokeTransparency = 0.42
	local deploy = Components.Button(parent, {
		name = "Btn_DEPLOY",
		text = if pendingMode then "JOIN VOTE" elseif player:GetAttribute("VFMenuReplay") then "PLAY AGAIN" else "DEPLOY",
		primary = true,
		size = UDim2.fromOffset(rightW, deployH),
		position = UDim2.new(1, -marginR, 1, -marginB),
		anchor = Vector2.new(1, 1),
		textSize = math.clamp(fs(ctx, 25), 18, 34),
		onActivate = function()
			if pendingMode then
				ctx.actions.queue("queue", pendingMode)
			else
				ctx.actions.deploy(selected)
			end
		end,
	})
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
	gold.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(249, 206, 158))
	gold.Parent = deploy
	for j = 0, 1 do
		for _, side in { -1, 1 } do
			mark(deploy, rightW - 27 + j * 6, deployH / 2 - 1 + side * 3, 10, 2, side * 47, theme.Ink)
		end
	end
	local kit = Components.Frame(parent, {
		name = "EquippedKit",
		size = UDim2.fromOffset(rightW, kitH),
		position = UDim2.new(1, -marginR, 1, -marginB - deployH - 12),
		anchor = Vector2.new(1, 1),
		transparency = 1,
	})
	kit.Visible = not portrait and h >= panelTop + socialH + kitH + 12 + deployH + marginB
	local canSwitch = catalog.available(game:GetService("RunService"):IsStudio(), game.PlaceId, game.GameId)
	local gunName = if canSwitch then primary.name .. "   /   " .. secondary.name else catalog.get("ar_01").name
	local info = text(kit, string.upper(operatorName), 0, kitH - 48, 1, 20, small + 1, "71E3F2")
	local weapons = text(kit, string.upper(gunName), 0, kitH - 28, 1, 27, math.clamp(body + 4, 16, 24), theme.Text)
	for _, line in { info, weapons } do
		line.TextXAlignment = Enum.TextXAlignment.Right
		line.TextStrokeTransparency = 0.45
		line.FontFace = Components.Face(Enum.FontWeight.Bold)
	end

	-- Bottom-left: last match result or a truthful session strip --------------
	local ping = math.floor((player:GetNetworkPing() or 0) * 1000 + 0.5)
	if player:GetAttribute("VFMenuReplay") and ctx.lastResult then
		local last = ctx.lastResult()
		local panel = Components.Frame(parent, {
			name = "LastMatch",
			size = UDim2.fromOffset(if portrait then w - 4 else math.clamp(math.round(w * 0.34), 210, 430), 62),
			position = UDim2.new(0, 2, 1, if portrait then -marginB - math.max(kitH, deployH) - 68 else -66),
			color = theme.GlassDeep,
			transparency = MenuTheme.Chrome.DeepTransparency,
			radius = MenuTheme.Chrome.Radius,
		})
		Components.Stroke(panel, theme.Amber, 0.45, 1)
		local winner = tostring(last.winner)
		text(panel, "LAST MATCH   //   " .. string.upper(tostring(last.mode)), 0.04, 5, 0.92, 14, small, theme.Muted)
		text(
			panel,
			(if winner == "" or winner == "Draw" then "DRAW" else string.upper(winner) .. " WON")
				.. string.format("   //   %d - %d", tonumber(last.lumen) or 0, tonumber(last.vanta) or 0),
			0.04,
			22,
			0.6,
			22,
			body,
			theme.Text
		)
		text(
			panel,
			string.format("YOU   //   %d K   %d D", tonumber(last.kills) or 0, tonumber(last.deaths) or 0),
			0.66,
			24,
			0.3,
			16,
			small,
			theme.Amber
		)
	else
		local signal = text(parent, string.format("%d ms", ping), 0.02, h - 24, 0.26, 24, small, "B6CADB")
		signal.Name = "SessionStrip"
		signal.Position = UDim2.new(0.02, 22, 1, -24)
		signal.TextStrokeTransparency = 0.45
		signal.Visible = h >= briefingH + panelTop + 28
		if signal.Visible then
			for i = 1, 3 do
				mark(signal, -23 + i * 4, 17 - i * 3, 2, i * 3, 0, "71E3F2")
			end
		end
	end
end
local function careerScreen(ctx: Context, parent: Instance)
	local list = scroll(parent, ctx)
	local profile = ctx.profile()
	local progress = MenuData.Progress(profile.xp)
	header(
		ctx,
		list,
		"Career",
		"Session record. The server profile saves progress when API access is available.",
		MenuTheme.Color.Cyan,
		ctx.actions.back
	)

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
			text = "Session values. Level and XP save when server storage is available.",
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

	if compact then
		return
	end
	local medals = card(ctx, list, 92)
	Components.Label(medals, {
		text = "MEDALS AND MASTERY",
		size = UDim2.new(1, -32, 0, 20),
		position = UDim2.fromOffset(16, 10),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 13),
	})
	Components.Label(medals, {
		text = if compact
			then "No medals earned. Mastery is not tracked yet."
			else "No medals earned. Weapon mastery and medal persistence are not tracked yet. Confirmed hits and shots in this session are recorded by the server.",
		size = UDim2.new(1, -32, 0, if compact then 18 else 44),
		position = UDim2.fromOffset(16, if compact then 24 else 34),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 11),
		wrap = true,
	})
end

-- CHALLENGES ---------------------------------------------------------------
local function challengesScreen(ctx: Context, parent: Instance)
	local list = scroll(parent, ctx)
	local profile = ctx.profile()
	header(
		ctx,
		list,
		"Challenges",
		"Session objectives. Rewards are not active yet.",
		MenuTheme.Color.Amber,
		ctx.actions.back
	)
	local form = MenuTheme.Form(ctx.layout.width, ctx.layout.height)
	local columns = if form.wide and not form.portrait then 2 else 1
	local host: Instance = list
	if columns == 2 then
		local gridHost = Instance.new("Frame")
		gridHost.Name = "ChallengeGrid"
		gridHost.BackgroundTransparency = 1
		gridHost.BorderSizePixel = 0
		gridHost.Size = UDim2.new(1, -10, 0, 0)
		gridHost.AutomaticSize = Enum.AutomaticSize.Y
		gridHost.LayoutOrder = 2
		gridHost.Parent = list
		local grid = Instance.new("UIGridLayout")
		grid.CellPadding = UDim2.fromOffset(12, 10)
		grid.CellSize = UDim2.new(0.5, -6, 0, 88)
		grid.FillDirectionMaxCells = 2
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = gridHost
		host = gridHost
	end
	for index, challenge in MenuData.Challenges do
		local value = MenuData.ChallengeProgress(challenge, profile)
		local box = if columns == 2
			then Components.Frame(host, {
				size = UDim2.fromScale(1, 1),
				color = MenuTheme.Color.Panel,
				transparency = MenuTheme.Chrome.CardTransparency,
				radius = MenuTheme.Chrome.Radius,
				name = "Card",
			})
			else card(ctx, host, 96)
		box.LayoutOrder = index
		Components.Label(box, {
			text = challenge.name,
			size = UDim2.new(1, -32, 0, 22),
			position = UDim2.fromOffset(16, 10),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 14),
		})
		Components.Label(box, {
			text = challenge.description,
			size = UDim2.new(1, if columns == 2 then -32 else -140, 0, 20),
			position = UDim2.fromOffset(16, 34),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 11),
		})
		Components.Label(box, {
			text = string.format("%d / %d", value, challenge.target),
			size = UDim2.fromOffset(100, 22),
			position = UDim2.new(1, -116, 0, 10),
			color = if value >= challenge.target
				then MenuTheme.StatusColor("Positive", ctx.colorblind())
				else MenuTheme.Color.Amber,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 13),
			align = Enum.TextXAlignment.Right,
		})
		local rail, fill = Components.Bar(
			box,
			200,
			math.max(5, px(ctx, 6)),
			if value >= challenge.target
				then MenuTheme.StatusColor("Positive", ctx.colorblind())
				else MenuTheme.Color.Amber
		)
		rail.Position = UDim2.fromOffset(16, 66)
		rail.Size = UDim2.new(1, -32, 0, math.max(5, px(ctx, 6)))
		fill.Size = UDim2.fromScale(value / challenge.target, 1)
	end
	local note = card(ctx, list, if form.compact then 40 else 64)
	note.LayoutOrder = 10
	Components.Label(note, {
		text = "Reward grants arrive with the progression service (M7-02). Progress shown is from this server session.",
		size = UDim2.new(1, -32, 1, 0),
		position = UDim2.fromOffset(16, 0),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 11),
		wrap = true,
	})
end

-- STORE --------------------------------------------------------------------
local function storeScreen(ctx: Context, parent: Instance)
	local list = scroll(parent, ctx)
	header(
		ctx,
		list,
		"Store",
		"Cosmetics only. No pay-to-win and no randomized paid rewards.",
		MenuTheme.Color.Cyan,
		ctx.actions.back
	)
	local profile = ctx.profile()
	local form = MenuTheme.Form(ctx.layout.width, ctx.layout.height)
	local wallet = card(ctx, list, if form.compact then 64 else 84)
	Components.Label(wallet, {
		text = "CREDITS",
		size = UDim2.new(0.5, -32, 0, 18),
		position = UDim2.fromOffset(16, 12),
		color = MenuTheme.Color.Cyan,
		font = MenuTheme.Font.Mono,
		textSize = fs(ctx, 10),
	})
	Components.Label(wallet, {
		text = tostring(profile.credits) .. " CR",
		size = UDim2.new(0.5, -32, 0, 34),
		position = UDim2.fromOffset(16, 31),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = fs(ctx, 26),
	})
	if not form.compact then
		Components.Label(wallet, {
			text = "Session balance from the server. No top-up, purchase or trade exists.",
			size = UDim2.new(1, -32, 0, 18),
			position = UDim2.fromOffset(16, 60),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 11),
		})
	end
	local box = card(ctx, list, if form.compact then 124 else 142)
	Components.Label(box, {
		text = "CATALOG  /  COSMETICS",
		size = UDim2.new(1, -32, 0, 18),
		position = UDim2.fromOffset(16, 12),
		color = MenuTheme.Color.Cyan,
		font = MenuTheme.Font.Mono,
		textSize = fs(ctx, 10),
	})
	Components.Label(box, {
		text = "STORE CLOSED",
		size = UDim2.new(1, -32, 0, 30),
		position = UDim2.fromOffset(16, 32),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = fs(ctx, 22),
	})
	Components.Frame(box, {
		size = UDim2.fromOffset(px(ctx, 64), 3),
		position = UDim2.fromOffset(16, if form.compact then 58 else 70),
		color = MenuTheme.Color.Amber,
		name = "Rule",
	})
	Components.Label(box, {
		text = if form.compact
			then "No approved cosmetics. Purchases stay disabled."
			else "No cosmetic products are approved or available. Purchases stay disabled until approved items, prices and server receipt handling exist (M7-05).",
		size = UDim2.new(1, -32, 0, if form.compact then 18 else 40),
		position = UDim2.fromOffset(16, if form.compact then 64 else 82),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 12),
		wrap = true,
	})
	local chipY = if form.compact then 92 else 112
	local approved = chip(ctx, box, "0 APPROVED ITEMS", MenuTheme.Color.Cyan, 16, chipY)
	chip(
		ctx,
		box,
		"NO RANDOMIZED REWARDS",
		MenuTheme.StatusColor("Positive", ctx.colorblind()),
		16 + approved.Size.X.Offset + 8,
		chipY
	)
	for _, product in MenuData.Products do
		local row = card(ctx, list, 78)
		Components.Label(row, {
			text = product.name,
			size = UDim2.new(1, -254, 1, 0),
			position = UDim2.fromOffset(16, 0),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 13),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Button(row, {
			text = string.format("%d %s  /  UNAVAILABLE", product.price, product.currency),
			size = UDim2.fromOffset(px(ctx, 180) + 30, 38),
			position = UDim2.new(1, -16, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			disabled = true,
			onActivate = function() end,
		})
	end
	if form.compact then
		return
	end
	local catalogCard = card(ctx, list, 150)
	Components.Label(catalogCard, {
		text = "CATALOG   //   PLANNED CATEGORIES",
		size = UDim2.new(1, -32, 0, 18),
		position = UDim2.fromOffset(16, 10),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 12),
	})
	for i, name in { "OPERATOR SKINS", "WEAPON CAMOS", "EMOTES", "CHARMS" } do
		local tile = Components.Frame(catalogCard, {
			size = UDim2.new(0.23, 0, 0, if form.compact then 48 else 86),
			position = UDim2.new((i - 1) * 0.25 + 0.02, 0, 0, if form.compact then 32 else 40),
			color = MenuTheme.Color.Raised,
			transparency = 0.05,
			radius = MenuTheme.Radius.Tile,
			name = "Category" .. i,
		})
		Components.Label(tile, {
			text = name,
			size = UDim2.new(1, -16, 0, if form.compact then 20 else 34),
			position = UDim2.fromOffset(8, if form.compact then 4 else 8),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 10),
			wrap = true,
		})
		Components.Label(tile, {
			text = "PLANNED",
			size = UDim2.new(1, -16, 0, 18),
			position = UDim2.fromOffset(8, if form.compact then 26 else 58),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 9),
		})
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
		hint = "Low uses a static lobby and fewer lights.",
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
		"Settings apply immediately and last for this session.",
		MenuTheme.Color.Amber,
		ctx.actions.back
	)
	local form = MenuTheme.Form(ctx.layout.width, ctx.layout.height)
	local columns = if form.wide
			and form.compact
			and not form.portrait
		then 4
		elseif form.wide and not form.portrait then 2
		else 1
	local host: Instance = list
	local gridRow = if columns == 4 then 46 elseif form.laptop then 68 elseif form.compact then 60 else 72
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
		grid.CellPadding = UDim2.fromOffset(if columns == 4 then 8 else 12, 8)
		grid.CellSize = UDim2.new(1 / columns, -8, 0, gridRow)
		grid.FillDirectionMaxCells = columns
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = gridHost
		host = gridHost
	end
	for index, row in SETTING_ROWS do
		local value = ctx.setting(row.id)
		local narrow = ctx.layout.width < 500
		-- Hint text wraps and the row grows with the text scale, so hints do
		-- not clip at 115% or 130%.
		local labelSize = fs(ctx, 15)
		local hintSize = fs(ctx, 12)
		local labelHeight = labelSize + 8
		local hintHeight = math.ceil(hintSize * 1.3) * (if columns > 1 then 1 else 2)
		local controlHeight = if columns == 4 then 28 else math.max(40, fs(ctx, 16) + 18)
		local hintY = 14 + labelHeight + 4
		local rowHeight = if columns > 1
			then gridRow
			elseif narrow then hintY + hintHeight + 10 + controlHeight + 12
			else math.max(76, hintY + hintHeight + 14, controlHeight + 22)
		local box = if columns > 1
			then Components.Frame(host, {
				size = UDim2.fromScale(1, 1),
				color = MenuTheme.Color.Panel,
				transparency = MenuTheme.Chrome.CardTransparency,
				radius = MenuTheme.Chrome.Radius,
				name = "Card",
			})
			else card(ctx, host, rowHeight)
		box.LayoutOrder = index
		local actualHeight = if columns > 1 then gridRow else math.max(px(ctx, rowHeight), 54)
		-- One control cluster measured from the right edge: [−] gap [value]
		-- gap [+]. The label column stops 12 px before the minus button.
		local stackedControls = columns == 4
		local buttonWidth = if stackedControls then 32 else px(ctx, 44) + 16
		local controlGap = if stackedControls then 6 else 8
		local valueWidth = if stackedControls then 64 else px(ctx, if narrow then 80 else 110) + 20
		local valueX = buttonWidth + 14 + controlGap + valueWidth
		local minusX = valueX + controlGap + buttonWidth
		local labelWidth = if stackedControls
			then UDim2.new(1, -16, 0, 18)
			else UDim2.new(1, if narrow then -32 else -(minusX + 28), 0, labelHeight)
		local hintWidth = UDim2.new(1, if narrow then -32 else -(minusX + 28), 0, hintHeight)
		local controlY = if stackedControls
			then 34
			elseif narrow then hintY + hintHeight + 8 + controlHeight / 2
			else actualHeight / 2
		Components.Label(box, {
			text = row.label,
			size = labelWidth,
			position = UDim2.fromOffset(if stackedControls then 8 else 18, if stackedControls then 4 else 14),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = if stackedControls then fs(ctx, 12) else labelSize,
			truncate = Enum.TextTruncate.AtEnd,
		})
		if not stackedControls then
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
		Components.Button(box, {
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
		Components.Button(box, {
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
			text = "Bindings stay on F4. Controller: sticks move and look, A jumps, Start returns to the lobby.",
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
			text = "Remap keys and edit the touch layout in the range Controls panel (F4). Changes last for the session.",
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
