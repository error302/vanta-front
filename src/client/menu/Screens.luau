--!strict
-- MENU-04 secondary interfaces. Every screen renders real session state from
-- MenuData, player attributes and server attributes. Unbuilt features are
-- shown as unavailable, never as working controls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("shared")
local MenuTheme = require(shared:WaitForChild("Config"):WaitForChild("MenuTheme"))
local MenuData = require(shared:WaitForChild("MenuData"))
local MenuState = require(shared:WaitForChild("MenuState"))

local Components = require(script.Parent.Components)
local Armory = require(script.Parent.Armory)

local Screens = {}

export type Actions = {
	preview: (string) -> (),
	turn: (number) -> (),
	build: (number) -> (),
	navigate: (string) -> (),
	selectOperator: (string) -> (),
	selectWeapon: (string) -> (),
	deploy: (string) -> (),
	queue: (string) -> (),
	setting: (string, number) -> (),
	toast: (string) -> (),
}

export type Context = {
	layout: MenuTheme.Layout,
	state: MenuState.State,
	profile: () -> MenuData.Profile,
	setting: (string) -> any,
	queueEnabled: () -> boolean,
	placeMap: () -> string?,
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

local function scroll(parent: Instance): ScrollingFrame
	local frame = Instance.new("ScrollingFrame")
	frame.Name = "ScreenScroll"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	-- Match the 2.5% inset the PLAY deployment panel uses so every page has
	-- the same left/right rhythm.
	frame.Size = UDim2.fromScale(0.95, 1)
	frame.Position = UDim2.fromScale(0.025, 0)
	frame.CanvasSize = UDim2.new(0, 0, 0, 0)
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.ScrollBarThickness = 3
	frame.ScrollBarImageColor3 = Color3.fromHex(MenuTheme.Color.Line)
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.Parent = parent
	local gap = 12
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.Padding = UDim.new(0, gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 18)
	pad.Parent = frame
	return frame
end

local function header(ctx: Context, list: Instance, title: string, subtitle: string, accent: string?)
	local box = Components.Frame(list, {
		size = UDim2.new(1, -10, 0, px(ctx, 56) + 6),
		color = MenuTheme.Color.Panel,
		transparency = 1,
		name = "Header",
	})
	Components.Label(box, {
		text = string.upper(title),
		size = UDim2.new(0.7, 0, 0, px(ctx, 30) + 10),
		position = UDim2.fromOffset(0, 0),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = fs(ctx, 28),
	})
	Components.Label(box, {
		text = subtitle,
		size = UDim2.new(1, 0, 0, px(ctx, 18) + 6),
		position = UDim2.fromOffset(0, px(ctx, 32) + 8),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 12),
	})
	local rule = Components.Frame(box, {
		size = UDim2.fromOffset(px(ctx, 74), 2),
		position = UDim2.fromOffset(0, px(ctx, 54) + 6),
		color = accent or MenuTheme.Color.Amber,
		name = "Rule",
	})
	rule.BackgroundTransparency = 0.1
	return box
end

local function card(ctx: Context, list: Instance, height: number, color: string?): Frame
	return Components.Frame(list, {
		size = UDim2.new(1, -10, 0, math.max(px(ctx, height), 54)),
		color = color or MenuTheme.Color.Panel,
		transparency = 0.1,
		radius = MenuTheme.Radius.Panel,
		name = "Card",
	})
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
local function playScreen(ctx: Context, parent: Instance, rebuild: () -> ())
	local list = scroll(parent)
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
	local operator = MenuData.Operator(profile.operator)
	local primary = MenuData.Weapon(profile.primary)
	local compact = ctx.layout.compact or ctx.layout.height < 540
	-- Keep the right side of the hangar open for the actual equipped rig.
	list.Size = UDim2.fromScale(if ctx.layout.width < 540 then 1 elseif compact then 0.48 else 0.46, 1)
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(math.min(292, ctx.layout.width - 24), 0)
	limit.MaxSize = Vector2.new(478, 10000)
	limit.Parent = list
	local panel = card(ctx, list, 205)
	local height = if compact then math.clamp(ctx.layout.height * 0.52, 177, 218) else 312
	panel.Size = UDim2.new(1, -8, 0, height)
	panel.Name = "Briefing"
	panel.BackgroundColor3 = Color3.fromRGB(16, 20, 26)
	panel.BackgroundTransparency = 0.22
	Components.Stroke(panel, "8E9DA5", 0.6, 1)
	local amber = "EBAF41"
	local function text(host: Instance, value: string, y: number, h: number, size: number, color: string)
		local t = Components.Label(host, {
			text = value,
			position = UDim2.fromOffset(12, y),
			size = UDim2.new(1, -24, 0, h),
			font = MenuTheme.Font.Heading,
			textSize = size,
			color = color,
		})
		t.TextScaled = true
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = size
		cap.Parent = t
	end
	text(panel, "CURRENT PLAYLIST   //   " .. string.upper(map.name), 5, 19, 13, "CDD8DF")
	local banner = Components.Frame(panel, {
		name = "MapPreview",
		size = UDim2.new(1, -24, 0, height - 132),
		position = UDim2.fromOffset(12, 27),
		color = "FFFFFF",
	})
	banner.ClipsDescendants = true
	local sky = Instance.new("UIGradient")
	sky.Color = ColorSequence.new(Color3.fromHex("314658"), Color3.fromHex("95A8AD"))
	sky.Rotation = 80
	sky.Parent = banner
	local function shape(x: number, y: number, w: number, h: number, tint: string, angle: number?)
		local f =
			Components.Frame(banner, { size = UDim2.fromScale(w, h), position = UDim2.fromScale(x, y), color = tint })
		f.Rotation = angle or 0
	end
	for i = 0, 8 do
		shape(i * 0.12, 0.45 + (i % 3) * 0.06, 0.115, 0.54, if i % 2 == 0 then "435360" else "5E6A72")
	end
	if selected == "DeadHarbor" then
		for _, x in { 0.48, 0.77 } do
			shape(x, 0.13, 0.017, 0.68, "1B2A36")
			shape(x - 0.14, 0.23, 0.325, 0.046, "213340")
			shape(x + 0.125, 0.26, 0.004, 0.26, "233341")
			shape(x + 0.106, 0.49, 0.044, 0.09, "C28B4D")
			shape(x - 0.12, 0.27, 0.025, 0.035, "FFD38B")
		end
	else
		for _, x in { 0.55, 0.73, 0.91 } do
			shape(x, 0.25, 0.009, 0.55, "344755")
			shape(x - 0.037, 0.29, 0.08, 0.28, "C0834B")
			shape(x - 0.012, 0.38, 0.03, 0.09, "F6DFB5")
		end
	end
	for i = 0, 6 do
		shape(i * 0.15, 0.71 - (i % 2) * 0.1, 0.146, 0.4, if i % 3 == 0 then "704740" else "253D4C")
	end
	local veil = Components.Frame(banner, { size = UDim2.fromScale(1, 1), color = "081019" })
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(0.06, 0.85)
	fade.Parent = veil
	text(
		banner,
		if selected == "DeadHarbor" then "HARBOR RELAY   /   SOLO      +      TDM   /   2+" else "PRACTICE   /   SOLO",
		4,
		19,
		13,
		"FFFFFF"
	)
	text(
		banner,
		(if operator then operator.name else "") .. "   //   " .. (if primary then primary.name else ""),
		height - 155,
		18,
		12,
		"FAD28C"
	)
	for i, id in { "DeadHarbor", "TrainingFacility" } do
		local available = MenuData.InBuild(id, active, practice)
		local chosen = selected == id
		local button = Components.Button(panel, {
			text = if id == "DeadHarbor" then "HARBOR" else "PRACTICE",
			name = "Map_" .. id,
			size = UDim2.new(0.5, -20, 0, 40),
			position = UDim2.new((i - 1) * 0.5, if i == 1 then 16 else 4, 0, height - 98),
			accent = if chosen then amber else MenuTheme.Color.Line,
			disabled = not available,
			textSize = fs(ctx, 12),
			onActivate = function()
				if not chosen then
					ctx.state.deployMap = id
					rebuild()
				end
			end,
		})
		if chosen then
			button.TextColor3 = Color3.fromHex(amber)
			button.BackgroundColor3 = Color3.fromHex("49381E")
			Components.Frame(
				button,
				{ size = UDim2.new(1, -24, 0, 2), position = UDim2.new(0, 12, 1, -3), color = amber }
			)
		end
	end
	local deploy = Components.Button(panel, {
		text = "DEPLOY",
		primary = true,
		size = UDim2.new(1, -32, 0, 42),
		position = UDim2.new(0, 16, 1, -51),
		onActivate = function()
			ctx.actions.deploy(selected)
		end,
	})
	local sheen = Instance.new("UIGradient")
	sheen.Color = ColorSequence.new(Color3.fromHex("FFE8B4"), Color3.new(1, 1, 1))
	sheen.Rotation = 24
	sheen.Parent = deploy
	if ctx.queueEnabled() then
		local queued = profile.queue == "queued"
		Components.Button(list, {
			text = if queued then "CANCEL QUEUE" else "FIND MATCH",
			size = UDim2.new(1, -10, 0, 44),
			onActivate = function()
				ctx.actions.queue(if queued then "cancel" else "queue")
				rebuild()
			end,
		})
	end
	Components.Label(list, {
		text = "GAME MODES",
		size = UDim2.new(1, 0, 0, 16),
		font = MenuTheme.Font.Heading,
		textSize = 14,
		color = "FFFFFF",
	})
	local row = Components.Frame(list, { size = UDim2.new(1, -6, 0, 62), transparency = 1 })
	for i, entry in { { "RELAY", "SOLO" }, { "TDM", "2+" }, { "DOMINATION", "PLANNED" }, { "GRIDSHIFT", "PLANNED" } } do
		local chosen = selected == "DeadHarbor" and i == (if ReplicatedStorage:GetAttribute("VFPvP") then 2 else 1)
		local tile = Components.Frame(row, {
			size = UDim2.new(0.25, -5, 1, 0),
			position = UDim2.fromScale((i - 1) * 0.25, 0),
			color = if chosen then "45371F" else "10141A",
			transparency = 0.16,
			radius = 4,
		})
		Components.Stroke(tile, if chosen then amber else "55636E", 0.25, 1)
		text(tile, entry[1], 9, 19, 14, "FFFFFF")
		text(
			tile,
			if i < 3 and active ~= "DeadHarbor" then "HARBOR" else entry[2],
			33,
			15,
			11,
			if chosen then amber else "C0CBD2"
		)
	end
end

local function careerScreen(ctx: Context, parent: Instance)
	local list = scroll(parent)
	local profile = ctx.profile()
	local progress = MenuData.Progress(profile.xp)
	header(
		ctx,
		list,
		"Career",
		"Session record. A persistent profile service is not implemented yet.",
		MenuTheme.Color.Cyan
	)

	local rank = card(ctx, list, 108)
	Components.Label(rank, {
		text = string.format("LEVEL %d   /   %s", progress.level, string.upper(progress.tier)),
		size = UDim2.new(1, -32, 0, 28),
		position = UDim2.fromOffset(16, 12),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = fs(ctx, 22),
	})
	Components.Label(rank, {
		text = string.format("%d / %d XP to the next level", progress.into, progress.span),
		size = UDim2.new(1, -32, 0, 16),
		position = UDim2.fromOffset(16, 44),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 11),
	})
	local rail, fill = Components.Bar(rank, 300, math.max(5, px(ctx, 6)), MenuTheme.Color.Cyan)
	rail.Position = UDim2.fromOffset(16, 68)
	rail.Size = UDim2.new(1, -32, 0, math.max(5, px(ctx, 6)))
	fill.Size = UDim2.fromScale(progress.fraction, 1)
	Components.Label(rank, {
		text = "XP and level are stored for this session only.",
		size = UDim2.new(1, -32, 0, 14),
		position = UDim2.fromOffset(16, 82),
		color = MenuTheme.Color.Dim,
		font = MenuTheme.Font.Mono,
		textSize = fs(ctx, 10),
	})

	local accuracy = if profile.shots > 0
		then string.format("%d%%", math.floor(profile.hits / profile.shots * 100 + 0.5))
		else "--"
	local stats = card(ctx, list, 96)
	local cols = { 0, 0.2, 0.4, 0.6, 0.8 }
	statTile(ctx, stats, cols[1], 0.19, "Shots", tostring(profile.shots))
	statTile(ctx, stats, cols[2], 0.19, "Hits", tostring(profile.hits), MenuTheme.Color.Amber)
	statTile(ctx, stats, cols[3], 0.19, "Accuracy", accuracy, MenuTheme.Color.Cyan)
	statTile(ctx, stats, cols[4], 0.19, "Matches", tostring(profile.matches))
	statTile(ctx, stats, cols[5], 0.19, "Credits", tostring(profile.credits))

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
		text = "No medals earned. Weapon mastery and medal persistence are not tracked yet. Confirmed hits and shots in this session are recorded by the server.",
		size = UDim2.new(1, -32, 0, 44),
		position = UDim2.fromOffset(16, 34),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 11),
		wrap = true,
	})
end

-- CHALLENGES ---------------------------------------------------------------
local function challengesScreen(ctx: Context, parent: Instance)
	local list = scroll(parent)
	local profile = ctx.profile()
	header(ctx, list, "Challenges", "Session objectives. Rewards are not active yet.", MenuTheme.Color.Amber)
	for _, challenge in MenuData.Challenges do
		local value = MenuData.ChallengeProgress(challenge, profile)
		local box = card(ctx, list, 96)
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
			size = UDim2.new(1, -140, 0, 20),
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
	local note = card(ctx, list, 64)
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
	local list = scroll(parent)
	header(ctx, list, "Store", "Cosmetics only. No pay-to-win and no randomized paid rewards.", MenuTheme.Color.Cyan)
	local box = card(ctx, list, 176)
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
		position = UDim2.fromOffset(16, 70),
		color = MenuTheme.Color.Amber,
		name = "Rule",
	})
	Components.Label(box, {
		text = "No cosmetic products are approved or available. Purchases stay disabled until approved items, prices and server receipt handling exist (M7-05).",
		size = UDim2.new(1, -32, 0, 40),
		position = UDim2.fromOffset(16, 82),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 12),
		wrap = true,
	})
	local approved = chip(ctx, box, "0 APPROVED ITEMS", MenuTheme.Color.Cyan, 16, 130)
	chip(
		ctx,
		box,
		"NO RANDOMIZED REWARDS",
		MenuTheme.StatusColor("Positive", ctx.colorblind()),
		16 + approved.Size.X.Offset + 8,
		130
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
		hint = "Status uses cyan and white instead of green and red. Labels stay.",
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
	local list = scroll(parent)
	header(ctx, list, "Settings", "Settings apply immediately and last for this session.", MenuTheme.Color.Amber)
	for _, row in SETTING_ROWS do
		local value = ctx.setting(row.id)
		local narrow = ctx.layout.width < 630
		local box = card(ctx, list, if narrow then 103 else 64)
		-- One control cluster measured from the right edge: [−] gap [value]
		-- gap [+]. The label column stops 12 px before the minus button.
		local buttonWidth = px(ctx, 44) + 16
		local controlGap = 8
		local valueWidth = px(ctx, if narrow then 80 else 110) + 20
		local valueX = buttonWidth + 14 + controlGap + valueWidth
		local minusX = valueX + controlGap + buttonWidth
		local labelWidth = UDim2.new(1, if narrow then -32 else -(minusX + 28), 0, 22)
		local controlY = if narrow then UDim.new(0, 75) else UDim.new(0.5, 0)
		Components.Label(box, {
			text = row.label,
			size = labelWidth,
			position = UDim2.fromOffset(16, 10),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 13),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(box, {
			text = row.hint,
			size = labelWidth,
			position = UDim2.fromOffset(16, 34),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 10),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(box, {
			text = settingText(row, value),
			size = UDim2.fromOffset(valueWidth, 36),
			position = UDim2.new(1, -valueX, controlY.Scale, controlY.Offset),
			anchor = Vector2.new(0, 0.5),
			color = MenuTheme.Color.Amber,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 13),
			align = Enum.TextXAlignment.Center,
			name = "Value",
		})
		Components.Button(box, {
			text = "-",
			size = UDim2.fromOffset(buttonWidth, 36),
			position = UDim2.new(1, -minusX, controlY.Scale, controlY.Offset),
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
			size = UDim2.fromOffset(buttonWidth, 36),
			position = UDim2.new(1, -buttonWidth - 14, controlY.Scale, controlY.Offset),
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
	local keys = card(ctx, list, 108)
	Components.Label(keys, {
		text = "KEYBOARD BINDINGS (SESSION)",
		size = UDim2.new(1, -32, 0, 20),
		position = UDim2.fromOffset(16, 10),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 13),
	})
	Components.Label(keys, {
		text = if #parts > 0 then table.concat(parts, "   /   ") else "No bindings loaded.",
		size = UDim2.new(1, -32, 0, 42),
		position = UDim2.fromOffset(16, 32),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Mono,
		textSize = fs(ctx, 10),
		wrap = true,
	})
	Components.Label(keys, {
		text = "Remap keys and edit the touch layout in the range Controls panel (F4). Changes last for the session.",
		size = UDim2.new(1, -32, 0, 18),
		position = UDim2.fromOffset(16, 80),
		color = MenuTheme.Color.Dim,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 10),
	})
	local pad = card(ctx, list, if ctx.layout.width < 630 then 144 else 105)
	Components.Label(pad, {
		text = "CONTROLLER AND TOUCH",
		size = UDim2.new(1, -32, 0, 20),
		position = UDim2.fromOffset(16, 10),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 13),
	})
	Components.Label(pad, {
		text = "Left stick · Move     Right stick · Look     A · Jump     Start · Lobby",
		size = UDim2.new(1, -32, 0, 28),
		position = UDim2.fromOffset(16, 32),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 11),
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
		size = UDim2.new(1, -32, 1, -66),
		position = UDim2.fromOffset(16, 61),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Mono,
		textSize = fs(ctx, 10),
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
