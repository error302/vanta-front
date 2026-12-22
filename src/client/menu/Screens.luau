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
	playlist: (string) -> (),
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
	local theme = MenuTheme.Color
	local w, h = ctx.layout.width, ctx.layout.height
	local width = math.min(math.max(220, w * 0.225), w * 0.38)
	local compact = h < 570
	local height = if compact then 202 else math.clamp(h * 0.34, 255, 370)
	list.Size = UDim2.fromOffset(width + 12, 0) + UDim2.fromScale(0, 1)
	list.Position = UDim2.fromOffset(2, 2)
	local panel = Components.Frame(
		list,
		{ name = "Briefing", size = UDim2.new(1, -2, 0, height), color = theme.Void, transparency = 0.18 }
	)
	Components.Stroke(panel, theme.Steel, 0.55, 1)
	local function line(host: Instance, value: string, y: number, size: number, tint: string)
		local t = Components.Label(host, {
			text = value,
			position = UDim2.fromOffset(12, y),
			size = UDim2.new(1, -24, 0, size + 5),
			textSize = size,
			color = tint,
		})
		t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
		t.TextScaled = true
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = size
		cap.Parent = t
	end
	local rotation = require(shared.MapRotationConfig).Get(ReplicatedStorage:GetAttribute("VFRotationMap"))
	local harbor = selected == "DeadHarbor"
	local id = if harbor and rotation then rotation.id else selected
	local mode = Armory.mode()
	local spec = require(shared.GameModeConfig).Get(mode)
	local title = if harbor and rotation then rotation.name else map.name
	local objective = spec.objective
	local heading = if compact then 16 else fs(ctx, 21)
	local body = if compact then 12 else fs(ctx, 15)
	line(panel, if harbor then "MULTIPLAYER    /    ROTATION" else "TRAINING    /    SOLO", 8, body, theme.Amber)
	line(panel, string.upper(title), 14 + body, heading, theme.Text)
	local start = 24 + body + heading
	local banner = Components.Frame(panel, {
		name = "MapPreview",
		position = UDim2.fromOffset(12, start),
		size = UDim2.new(1, -24, 0, height - start - 105 - body),
		color = "506573",
	})
	banner.ClipsDescendants = true
	if harbor then
		Armory.preview(banner, id, true)
	else
		for i = 1, 5 do
			Components.Frame(banner, {
				size = UDim2.fromScale(0.10, 0.65),
				position = UDim2.fromScale(i * 0.17 - 0.06, 0.23),
				color = "243442",
			})
			Components.Frame(banner, {
				size = UDim2.fromScale(0.04, 0.32),
				position = UDim2.fromScale(i * 0.17 - 0.03, 0.34),
				color = theme.Amber,
			})
		end
	end
	line(panel, if harbor then spec.label else "FIRING RANGE", height - 99 - body, body, theme.Text)
	line(
		panel,
		if harbor then objective or map.objective else "Practice movement and aim.",
		height - 74,
		body,
		theme.Muted
	)
	for i, key in { "DeadHarbor", "TrainingFacility" } do
		local b = Components.Button(panel, {
			name = "Map_" .. key,
			text = if i == 1 then "HARBOR" else "PRACTICE",
			size = UDim2.new(0.5, -15, 0, 42),
			position = UDim2.new((i - 1) * 0.5, if i == 1 then 12 else 3, 1, -50),
			disabled = ctx.profile().queue == "queued" or not MenuData.InBuild(key, active, practice),
			textSize = body,
			onActivate = function()
				ctx.state.deployMap = key
				rebuild()
			end,
		})
		if selected == key then
			b.TextColor3 = Color3.fromHex(theme.Amber)
			b.BackgroundColor3 = Color3.fromHex("473620")
		end
	end
	if harbor then
		Armory.playlists(list, ctx)
	end
	local queued = ctx.profile().queue == "queued"
	local action = Components.Frame(parent, {
		name = "Deployment",
		size = UDim2.fromOffset(math.min(math.max(w * 0.24, 170), w * 0.4), if compact then 82 else 118),
		color = theme.Void,
		transparency = 0.17,
	})
	action.AnchorPoint = Vector2.one
	action.Position = UDim2.fromScale(0.995, 1)
	if harbor and ctx.queueEnabled() and not queued and not ReplicatedStorage:GetAttribute("VFPvP") then
		Components.Button(action, {
			text = "WAIT FOR PLAYER  /  LOCAL",
			textSize = body,
			size = UDim2.new(1, 0, 0, 42),
			position = UDim2.fromOffset(0, -49),
			onActivate = function()
				ctx.actions.queue("queue")
			end,
		})
	end
	line(
		action,
		if queued
			then "WAITING  /  THIS SERVER"
			elseif harbor then (if ReplicatedStorage:GetAttribute("VFPvP")
				then spec.label
				else "SOLO  /  DEAD HARBOR")
			else "SOLO  /  PRACTICE",
		6,
		body,
		theme.Text
	)
	local deploy = Components.Button(action, {
		name = "Btn_DEPLOY",
		text = if queued
			then "CANCEL"
			elseif harbor and game.Players.LocalPlayer:GetAttribute("VFMenuReplay") then "PLAY AGAIN"
			else "DEPLOY",
		primary = true,
		size = UDim2.new(1, -12, 1, if compact then -34 else -46),
		position = UDim2.fromOffset(6, if compact then 28 else 40),
		textSize = math.clamp(fs(ctx, 27), 20, 34),
		onActivate = function()
			if queued then
				ctx.actions.queue("cancel")
			else
				ctx.actions.deploy(selected)
			end
		end,
	})
	deploy.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Heavy)
	local corner = deploy:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0, 3)
	end
	for i = 0, 2 do
		local slash = Components.Frame(deploy, {
			size = UDim2.fromScale(0.015, 0.58),
			position = UDim2.fromScale(0.84 + i * 0.04, 0.21),
			color = theme.Void,
			transparency = 0.52 - i * 0.13,
		})
		slash.Rotation = 18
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
