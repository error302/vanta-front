--!strict
-- MENU-04 secondary interfaces. Every screen renders real session state from
-- MenuData, player attributes and server attributes. Unbuilt features are
-- shown as unavailable, never as working controls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("shared")
local MenuTheme = require(shared:WaitForChild("Config"):WaitForChild("MenuTheme"))
local MenuData = require(shared:WaitForChild("MenuData"))
local MenuState = require(shared:WaitForChild("MenuState"))
local WeaponFeel = require(shared:WaitForChild("WeaponFeel"))
local Components = require(script.Parent.Components)
local WeaponPreview = require(script.Parent.WeaponPreview)

local Screens = {}

export type Actions = {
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
	local panel = card(ctx, list, if compact then 205 else 304)
	panel.Name = "Briefing"
	panel.BackgroundTransparency = 0.17
	Components.Frame(panel, { size = UDim2.new(0.24, 0, 0, 3), color = map.accent, name = "Signal" })
	local function line(value: string, y: number, height: number, font: string, size: number, color: string)
		return Components.Label(panel, {
			text = value,
			size = UDim2.new(1, -32, 0, height),
			position = UDim2.fromOffset(16, y),
			font = font,
			textSize = fs(ctx, size),
			color = color,
			truncate = Enum.TextTruncate.AtEnd,
		})
	end
	line(
		if selected == "DeadHarbor"
			then "SOLO   /   RELAY        2+   /   TEAM DEATHMATCH"
			else "VF   /   00      PRACTICE",
		if compact then 9 else 19,
		18,
		MenuTheme.Font.Mono,
		11,
		map.accent
	)
	line(
		string.upper(map.name),
		if compact then 27 else 42,
		if compact then 31 else 46,
		MenuTheme.Font.Display,
		if compact then 23 else 30,
		MenuTheme.Color.Text
	)
	if not compact then
		local objective = line(
			if selected == "DeadHarbor"
				then "Capture three relays solo. Deploy with a friend in this server to face off on opposing teams."
				else map.objective,
			90,
			44,
			MenuTheme.Font.Body,
			12,
			MenuTheme.Color.Muted
		)
		objective.TextWrapped = true
	end
	line(
		string.format(
			"%s    /    %s",
			if operator then operator.name else "",
			if primary then string.upper(primary.name) else ""
		),
		if compact then 60 else 143,
		22,
		MenuTheme.Font.Heading,
		13,
		MenuTheme.Color.Text
	)
	for i, id in { "DeadHarbor", "TrainingFacility" } do
		local available = MenuData.InBuild(id, active, practice)
		local chosen = selected == id
		local button = Components.Button(panel, {
			text = if id == "DeadHarbor" then "HARBOR" else "PRACTICE",
			name = "Map_" .. id,
			size = UDim2.new(0.5, -20, 0, 40),
			position = UDim2.new((i - 1) * 0.5, if i == 1 then 16 else 4, 0, if compact then 87 else 181),
			accent = if chosen then map.accent else MenuTheme.Color.Line,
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
			button.TextColor3 = Color3.fromHex(map.accent)
			Components.Frame(
				button,
				{ size = UDim2.new(1, -24, 0, 2), position = UDim2.new(0, 12, 1, -3), color = map.accent }
			)
		end
	end
	Components.Button(panel, {
		text = "DEPLOY",
		primary = true,
		size = UDim2.new(1, -32, 0, if compact then 48 else 52),
		position = UDim2.new(0, 16, 1, if compact then -63 else -70),
		onActivate = function()
			ctx.actions.deploy(selected)
		end,
	})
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
	header(ctx, list, "Game modes", "", map.accent)
	for _, entry in
		{
			{ "Harbor Relay", if active == "DeadHarbor" then "SOLO" else "OTHER MAP", "Capture three relay pads." },
			{
				"Team Deathmatch",
				if active == "DeadHarbor" then "2+ PLAYERS" else "OTHER MAP",
				"Deploy with another player in this server to start a team match.",
			},
			{
				"Practice",
				if MenuData.InBuild("TrainingFacility", active, practice) then "SOLO" else "OTHER MAP",
				"Warm up at the range.",
			},
			{ "Domination", "PLANNED", "Control energy nodes to score." },
			{ "Gridshift", "PLANNED", "Contest objectives as the grid cycles." },
		}
	do
		local row = card(ctx, list, px(ctx, 74))
		local statusColor = if entry[2] == "PLANNED" or entry[2] == "OTHER MAP"
			then MenuTheme.Color.Muted
			else map.accent
		Components.Frame(row, { size = UDim2.new(0, 2, 1, 0), color = statusColor })
		Components.Label(row, {
			text = entry[1],
			size = UDim2.new(1, -109, 0, px(ctx, 23)),
			position = UDim2.fromOffset(12, 7),
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, if ctx.layout.width >= 1400 then 17 else 14),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(row, {
			text = entry[2],
			size = UDim2.fromOffset(85, px(ctx, 23)),
			position = UDim2.new(1, -96, 0, 7),
			align = Enum.TextXAlignment.Right,
			font = MenuTheme.Font.Mono,
			color = statusColor,
			textSize = fs(ctx, if ctx.layout.width >= 1400 then 11 else 9),
		})
		Components.Label(row, {
			text = entry[3],
			size = UDim2.new(1, -24, 1, -px(ctx, 28) - 8),
			position = UDim2.fromOffset(12, px(ctx, 26)),
			textSize = fs(ctx, if ctx.layout.width >= 1400 then 13 else 11),
			color = MenuTheme.Color.Muted,
			wrap = true,
		})
	end
end

-- LOADOUT ------------------------------------------------------------------
local function loadoutScreen(ctx: Context, parent: Instance)
	local list = scroll(parent)
	local split = ctx.layout.width >= 790
	if split then
		list.Size = UDim2.fromScale(0.6, 1)
	end
	local profile = ctx.profile()

	local accents: { [string]: string } = {
		Primary = MenuTheme.Color.Amber,
		Secondary = MenuTheme.Color.Cyan,
	}
	local slot: string = if ctx.state.activeSlot == "Secondary" then "Secondary" else "Primary"

	local function weaponsFor(target: string): { MenuData.Weapon }
		local found: { MenuData.Weapon } = {}
		for _, item in MenuData.Weapons do
			if item.slot == target then
				table.insert(found, item)
			end
		end
		return found
	end

	local function equippedIn(target: string): string
		return if target == "Secondary" then profile.secondary else profile.primary
	end

	local function weaponName(id: string): string
		local item = MenuData.Weapon(id)
		return if item then item.name else id
	end

	local selectedId: string = equippedIn(slot)

	local function selectSlot(target: string)
		if slot == target then
			return
		end
		local first = weaponsFor(target)[1]
		if not first then
			return
		end
		slot = target
		selectedId = first.id
		-- Same path as a weapon card: local state plus the server slot request.
		ctx.actions.selectWeapon(first.id)
	end

	-- A transparent button over a composed card gives hover, focus (controller
	-- and keyboard) and activation without hiding the labels underneath.
	local function interactive(
		parent2: Instance,
		name: string,
		onActivate: () -> (),
		onHover: (boolean) -> (),
		onFocus: (boolean) -> ()
	): TextButton
		local hit = Instance.new("TextButton")
		hit.Name = name
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.BorderSizePixel = 0
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 3
		hit.Selectable = true
		hit.AutoButtonColor = false
		local template = Instance.new("Frame")
		template.BackgroundTransparency = 1
		template.BorderSizePixel = 0
		template.Size = UDim2.fromScale(1, 1)
		hit.SelectionImageObject = template
		Components.Bind(hit, onActivate)
		hit.MouseEnter:Connect(function()
			onHover(true)
		end)
		hit.MouseLeave:Connect(function()
			onHover(false)
		end)
		hit.SelectionGained:Connect(function()
			onFocus(true)
		end)
		hit.SelectionLost:Connect(function()
			onFocus(false)
		end)
		hit.Parent = parent2
		return hit
	end

	-- One readout inside the hero. Fixed heights keep the value inside the tile.
	local function spec(parent2: Instance, x: number, width: number, label: string, value: string, color: string)
		local tile = Components.Frame(parent2, {
			size = UDim2.fromScale(width, 1),
			position = UDim2.fromScale(x, 0),
			color = MenuTheme.Color.Raised,
			transparency = 0.15,
			radius = MenuTheme.Radius.Tile,
			name = "Spec_" .. label,
		})
		Components.Label(tile, {
			text = string.upper(label),
			size = UDim2.new(1, -16, 0, 12),
			position = UDim2.fromOffset(8, 4),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 9),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(tile, {
			text = value,
			size = UDim2.new(1, -16, 0, 20),
			position = UDim2.fromOffset(8, 16),
			color = color,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 13),
			truncate = Enum.TextTruncate.AtEnd,
		})
		return tile
	end

	-- Section caption with an accent rule and a right-aligned note.
	local function section(text: string, note: string, accent: string)
		local row = Components.Frame(list, {
			size = UDim2.new(1, -10, 0, 22),
			color = MenuTheme.Color.Panel,
			transparency = 1,
			name = "Section_" .. text:gsub("%s+", "_"),
		})
		Components.Frame(row, {
			size = UDim2.fromOffset(3, 14),
			position = UDim2.fromOffset(0, 4),
			color = accent,
			name = "Rule",
		})
		Components.Label(row, {
			text = string.upper(text),
			size = UDim2.fromScale(0.55, 1),
			position = UDim2.fromOffset(12, 0),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 11),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(row, {
			text = note,
			size = UDim2.new(0.45, -12, 1, 0),
			position = UDim2.fromScale(0.55, 0),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 9),
			align = Enum.TextXAlignment.Right,
			truncate = Enum.TextTruncate.AtEnd,
		})
	end

	local draw: () -> ()

	-- One weapon card. The overlay owns hover, focus and activation; the labels
	-- underneath stay readable and never receive input themselves.
	local function weaponCard(item: MenuData.Weapon)
		local accent = accents[item.slot] or MenuTheme.Color.Cyan
		local active = item.id == selectedId
		local equipped = item.id == profile.primary or item.id == profile.secondary
		local built = item.status == "In training build"
		local row = Components.Frame(list, {
			size = UDim2.new(1, -10, 0, px(ctx, 58)),
			color = if active then MenuTheme.Color.Raised else MenuTheme.Color.Panel,
			transparency = 0.06,
			radius = MenuTheme.Radius.Tile,
			name = "Weapon_" .. item.id,
		})
		local stroke =
			Components.Stroke(row, if active then accent else MenuTheme.Color.Line, if active then 0.1 else 0.65)
		local band = Components.Frame(row, {
			size = UDim2.fromOffset(3, px(ctx, 34)),
			position = UDim2.fromOffset(10, px(ctx, 12)),
			color = accent,
			radius = 2,
			name = "Accent",
		})
		band.BackgroundTransparency = if built then 0.1 else 0.6
		Components.Label(row, {
			text = string.upper(item.name),
			size = UDim2.new(0.5, -34, 0, 22),
			position = UDim2.fromOffset(22, 7),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 15),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(row, {
			text = item.classId .. "  /  " .. item.role,
			size = UDim2.new(0.62, -34, 0, 16),
			position = UDim2.fromOffset(22, 30),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 10),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(row, {
			text = string.format("%d ROUNDS", item.capacity),
			size = UDim2.fromOffset(110, 16),
			position = UDim2.new(1, -122, 0, 7),
			color = accent,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 10),
			align = Enum.TextXAlignment.Right,
		})
		local stateText = if not built then "NOT IMPLEMENTED" elseif equipped then "EQUIPPED" else "AVAILABLE"
		local stateColor = if not built
			then MenuTheme.Color.Dim
			elseif equipped then MenuTheme.StatusColor("Positive", ctx.colorblind())
			else accent
		Components.Label(row, {
			text = if active then "SELECTED  /  " .. stateText else stateText,
			size = UDim2.fromOffset(200, 16),
			position = UDim2.new(1, -212, 0, 30),
			color = stateColor,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 9),
			align = Enum.TextXAlignment.Right,
			truncate = Enum.TextTruncate.AtEnd,
		})
		local focused = false
		interactive(row, "Select", function()
			selectedId = item.id
			slot = item.slot
			ctx.actions.selectWeapon(item.id)
			draw()
		end, function(hovered)
			if active then
				return
			end
			row.BackgroundColor3 = Color3.fromHex(if hovered then MenuTheme.Color.Raised else MenuTheme.Color.Panel)
			if not focused then
				stroke.Transparency = if hovered then 0.25 else 0.65
			end
		end, function(onFocus)
			focused = onFocus
			stroke.Color = Color3.fromHex(if onFocus then accent else if active then accent else MenuTheme.Color.Line)
			stroke.Transparency = if onFocus then 0 else if active then 0.1 else 0.65
			stroke.Thickness = if onFocus then 2 else 1
		end)
	end

	draw = function()
		clear(list)
		if not ctx.layout.compact then
			header(ctx, list, "Loadout", "Inspect your equipment. Drag the model to rotate it.", MenuTheme.Color.Cyan)
		end
		local items = weaponsFor(slot)
		local exists = false
		for _, item in items do
			if item.id == selectedId then
				exists = true
			end
		end
		if not exists and items[1] then
			selectedId = items[1].id
		end
		local weapon = MenuData.Weapon(selectedId) or items[1] or MenuData.Weapons[1]
		local accent = accents[slot] or MenuTheme.Color.Cyan
		local built = weapon.id == "ar_01"

		-- Slot switch. Each tab names the weapon the profile holds in that slot.
		local tabs = Components.Frame(list, {
			size = UDim2.new(1, -10, 0, 44),
			color = MenuTheme.Color.Panel,
			transparency = 1,
			name = "Slots",
		})
		local tabGap = 8
		local function slotTab(target: string, index: number)
			local active = slot == target
			local tint = accents[target] or MenuTheme.Color.Cyan
			local tab = Components.Frame(tabs, {
				size = UDim2.new(0.5, -tabGap / 2, 0, 40),
				position = if index == 1 then UDim2.fromOffset(0, 2) else UDim2.new(0.5, tabGap / 2, 0, 2),
				color = if active then tint else MenuTheme.Color.Raised,
				transparency = if active then 0 else 0.15,
				radius = MenuTheme.Radius.Button,
				name = "Slot_" .. target,
			})
			local stroke = Components.Stroke(tab, tint, if active then 0.1 else 0.65)
			if active then
				Components.Frame(tab, {
					size = UDim2.fromOffset(3, 18),
					position = UDim2.fromOffset(0, 11),
					color = MenuTheme.Color.Ink,
					name = "Marker",
				}).BackgroundTransparency =
					0.35
			end
			Components.Label(tab, {
				text = string.upper(target),
				size = UDim2.new(0.55, -14, 0, 16),
				position = UDim2.fromOffset(12, 3),
				color = if active then MenuTheme.Color.Ink else MenuTheme.Color.Text,
				font = MenuTheme.Font.Heading,
				textSize = fs(ctx, 11),
				truncate = Enum.TextTruncate.AtEnd,
			})
			Components.Label(tab, {
				text = string.upper(weaponName(equippedIn(target))),
				size = UDim2.new(0.55, -14, 0, 14),
				position = UDim2.fromOffset(12, 20),
				color = if active then MenuTheme.Color.Ink else MenuTheme.Color.Muted,
				font = MenuTheme.Font.Mono,
				textSize = fs(ctx, 9),
				truncate = Enum.TextTruncate.AtEnd,
			})
			Components.Label(tab, {
				text = if active then "ACTIVE" else "SWITCH",
				size = UDim2.new(0.45, -20, 1, 0),
				position = UDim2.new(0.55, 8, 0, 0),
				color = if active then MenuTheme.Color.Ink else MenuTheme.Color.Dim,
				font = MenuTheme.Font.Mono,
				textSize = fs(ctx, 9),
				align = Enum.TextXAlignment.Right,
			})
			interactive(tab, "Switch", function()
				if slot ~= target then
					selectSlot(target)
					draw()
				end
			end, function(hovered)
				if active then
					return
				end
				stroke.Transparency = if hovered then 0.3 else 0.65
			end, function(focused)
				stroke.Transparency = if focused then 0 else if active then 0.1 else 0.65
				stroke.Thickness = if focused then 2 else 1
			end)
		end
		slotTab("Primary", 1)
		slotTab("Secondary", 2)

		-- Hero: the procedural preview framed by the selected weapon's readout.
		local hero = Components.Frame(list, {
			size = UDim2.new(1, -10, 0, px(ctx, 202)),
			color = MenuTheme.Color.Backdrop,
			radius = MenuTheme.Radius.Panel,
			name = "Hero",
		})
		Components.Stroke(hero, if built then accent else MenuTheme.Color.Line, 0.5)
		local accentBar = Components.Frame(hero, {
			size = UDim2.new(1, 0, 0, 2),
			color = accent,
			name = "Accent",
		})
		accentBar.BackgroundTransparency = 0.2
		local tightHero = ctx.layout.width < 500 or (split and ctx.layout.width < 1000)
		local stageWidth = if tightHero then 0.39 else 0.54
		local stage = Components.Frame(hero, {
			size = UDim2.new(stageWidth, 0, 1, -2),
			position = UDim2.fromOffset(0, 2),
			color = MenuTheme.Color.Void,
			transparency = 1,
			name = "HeroStage",
		})
		local preview = WeaponPreview.New(stage, UDim2.fromScale(1, 1))
		preview.setWeapon(weapon.id)
		preview.setLow(ctx.lowGraphics or ctx.setting("VFReducedMotion") == true)
		-- Frame the model tighter than the default inspection distance.
		preview.setZoom(-55)
		task.spawn(function()
			while stage.Parent do
				local dt = task.wait()
				if stage.Parent then
					preview.tick(dt)
				end
			end
		end)
		local info = Components.Frame(hero, {
			size = UDim2.new(1 - stageWidth, 0, 1, -2),
			position = UDim2.new(stageWidth, 0, 0, 2),
			color = MenuTheme.Color.Backdrop,
			transparency = 1,
			name = "HeroInfo",
		})
		Components.Frame(info, {
			size = UDim2.new(0, 1, 1, 0),
			color = accent,
			name = "Divider",
		}).BackgroundTransparency =
			0.6
		local padX = if tightHero then 8 else 14
		Components.Label(info, {
			text = string.upper(weapon.classId),
			size = UDim2.new(1, -padX * 2, 0, 14),
			position = UDim2.fromOffset(padX, 8),
			color = accent,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 9),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(info, {
			text = string.upper(weapon.name),
			size = UDim2.new(1, -padX * 2, 0, 32),
			position = UDim2.fromOffset(padX, 24),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Display,
			textSize = fs(ctx, 28),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(info, {
			text = weapon.role,
			size = UDim2.new(1, -padX * 2, 0, 14),
			position = UDim2.fromOffset(padX, 58),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 10),
			truncate = Enum.TextTruncate.AtEnd,
		})
		local specs = Components.Frame(info, {
			size = UDim2.new(1, -padX * 2, 0, px(ctx, 40)),
			position = UDim2.fromOffset(padX, 78),
			color = MenuTheme.Color.Panel,
			transparency = 1,
			name = "Specs",
		})
		if weapon.id == "ar_01" then
			spec(specs, 0, 0.32, if tightHero then "MAG" else "Capacity", tostring(weapon.capacity), accent)
			spec(specs, 0.34, 0.32, "Cycle", string.format("%.2f s", WeaponFeel.FireInterval), MenuTheme.Color.Text)
			spec(specs, 0.68, 0.32, "Reload", string.format("%.2f s", WeaponFeel.ReloadTime), MenuTheme.Color.Text)
		else
			spec(specs, 0, 0.48, "Capacity", tostring(weapon.capacity), accent)
			spec(specs, 0.52, 0.48, "Runtime", "Not built", MenuTheme.Color.Dim)
		end
		local statusColor = if built then MenuTheme.StatusColor("Positive", ctx.colorblind()) else MenuTheme.Color.Dim
		Components.Frame(info, {
			size = UDim2.fromOffset(6, 6),
			position = UDim2.fromOffset(padX + 1, 132),
			color = statusColor,
			radius = 3,
			name = "StatusDot",
		})
		Components.Label(info, {
			text = string.upper(weapon.status),
			size = UDim2.new(1, -padX * 2 - 12, 0, 12),
			position = UDim2.fromOffset(padX + 12, 129),
			color = statusColor,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 9),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(info, {
			text = if weapon.id == "ar_01"
				then "Ready for Dead Harbor and practice."
				else "Preview only. Unavailable in the field.",
			size = UDim2.new(1, -padX * 2, 0, 30),
			position = UDim2.fromOffset(padX, 148),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 9),
			wrap = true,
		})

		-- Preview controls. Buttons work for touch and controller; drag for mouse.
		local controlsRow = Components.Frame(list, {
			size = UDim2.new(1, -10, 0, 40),
			color = MenuTheme.Color.Panel,
			transparency = 1,
			name = "PreviewControls",
		})
		local ctrlWidth = math.min(px(ctx, 96) + 26, math.floor((ctx.layout.width * 0.95 - 72) / 3))
		Components.Button(controlsRow, {
			text = "ROTATE",
			size = UDim2.fromOffset(ctrlWidth, 36),
			position = UDim2.fromOffset(0, 2),
			accent = accent,
			onActivate = function()
				preview.rotate(38, 0)
			end,
		})
		Components.Button(controlsRow, {
			text = "ZOOM +",
			size = UDim2.fromOffset(ctrlWidth, 36),
			position = UDim2.fromOffset(ctrlWidth + 8, 2),
			accent = accent,
			onActivate = function()
				preview.setZoom(-40)
			end,
		})
		Components.Button(controlsRow, {
			text = "ZOOM -",
			size = UDim2.fromOffset(ctrlWidth, 36),
			position = UDim2.fromOffset((ctrlWidth + 8) * 2, 2),
			accent = accent,
			onActivate = function()
				preview.setZoom(40)
			end,
		})
		Components.Label(controlsRow, {
			text = if ctx.layout.width >= 560 and (not split or ctx.layout.width >= 1060) then "DRAG TO ROTATE" else "",
			size = UDim2.new(1, -(ctrlWidth + 8) * 3 - 10, 0, 36),
			position = UDim2.fromOffset((ctrlWidth + 8) * 3, 2),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 10),
			align = Enum.TextXAlignment.Right,
		})

		-- Weapons that fill the active slot.
		section(slot .. " weapons", string.format("%d IN SLOT   /   %d TOTAL", #items, #MenuData.Weapons), accent)
		if #items == 0 then
			local empty = card(ctx, list, 64)
			Components.Label(empty, {
				text = "No weapon is assigned to this slot in the current build.",
				size = UDim2.new(1, -32, 1, 0),
				position = UDim2.fromOffset(16, 0),
				color = MenuTheme.Color.Muted,
				font = MenuTheme.Font.Body,
				textSize = fs(ctx, 11),
			})
		else
			for _, item in items do
				weaponCard(item)
			end
		end
		local primaryName = MenuData.Weapon(profile.primary)
		local secondaryName = MenuData.Weapon(profile.secondary)
		Components.Label(list, {
			text = string.format(
				"SESSION LOADOUT    /    %s    +    %s",
				if primaryName then string.upper(primaryName.name) else string.upper(profile.primary),
				if secondaryName then string.upper(secondaryName.name) else string.upper(profile.secondary)
			),
			size = UDim2.new(1, -10, 0, 18),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 9),
			truncate = Enum.TextTruncate.AtEnd,
		})

		section("Weapon families", "", accent)
		local familyRowHeight = px(ctx, 39)
		local families = card(ctx, list, familyRowHeight * #MenuData.WeaponFamilies + 12)
		for index, family in MenuData.WeaponFamilies do
			local y = (index - 1) * familyRowHeight + 6
			local familyColor = if family.detail == "Planned" then MenuTheme.Color.Muted else accent
			Components.Label(families, {
				text = family.code,
				size = UDim2.fromOffset(47, familyRowHeight),
				position = UDim2.fromOffset(11, y),
				color = familyColor,
				font = MenuTheme.Font.Mono,
				textSize = fs(ctx, 10),
			})
			Components.Label(families, {
				text = family.name,
				size = UDim2.new(1, -175, 0, familyRowHeight),
				position = UDim2.fromOffset(59, y),
				font = MenuTheme.Font.Heading,
				textSize = fs(ctx, 12),
				truncate = Enum.TextTruncate.AtEnd,
			})
			Components.Label(families, {
				text = family.detail,
				size = UDim2.fromOffset(111, familyRowHeight),
				position = UDim2.new(1, -122, 0, y),
				color = familyColor,
				align = Enum.TextXAlignment.Right,
				textSize = fs(ctx, 10),
				truncate = Enum.TextTruncate.AtEnd,
			})
			if index < #MenuData.WeaponFamilies then
				Components.Frame(families, {
					size = UDim2.new(1, -22, 0, 1),
					position = UDim2.fromOffset(11, y + familyRowHeight),
					color = MenuTheme.Color.Line,
					transparency = 0.45,
				})
			end
		end

		-- Gunsmith: every category is a locked planning slot, never a fake module.
		local moduleRows = math.ceil(#MenuData.GunsmithSlots / 3)
		local tileHeight = px(ctx, 28)
		local gridTop = px(ctx, 56)
		local footerTop = gridTop + moduleRows * tileHeight + (moduleRows - 1) * 6 + px(ctx, 6)
		local gunsmith = Components.Frame(list, {
			size = UDim2.new(1, -10, 0, footerTop + px(ctx, 36)),
			color = MenuTheme.Color.Panel,
			transparency = 0.1,
			radius = MenuTheme.Radius.Panel,
			name = "Gunsmith",
		})
		Components.Label(gunsmith, {
			text = "GUNSMITH   /   MODULE SLOTS",
			size = UDim2.new(1, -150, 0, 18),
			position = UDim2.fromOffset(16, 10),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 13),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(gunsmith, {
			text = "0 AVAILABLE",
			size = UDim2.fromOffset(110, 18),
			position = UDim2.new(1, -126, 0, 10),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 9),
			align = Enum.TextXAlignment.Right,
		})
		Components.Label(gunsmith, {
			text = "No Gunsmith modules exist in this build. Every category below is locked for planning.",
			size = UDim2.new(1, -32, 0, 18),
			position = UDim2.fromOffset(16, 32),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 10),
			truncate = Enum.TextTruncate.AtEnd,
		})
		local grid = Components.Frame(gunsmith, {
			size = UDim2.new(1, -32, 0, 0),
			position = UDim2.fromOffset(16, gridTop),
			color = MenuTheme.Color.Panel,
			transparency = 1,
			name = "ModuleGrid",
		})
		grid.AutomaticSize = Enum.AutomaticSize.Y
		Components.Grid(grid, UDim2.new(1 / 3, -4, 0, tileHeight), 6)
		for index, moduleName in MenuData.GunsmithSlots do
			local tile = Components.Frame(grid, {
				size = UDim2.new(1 / 3, -4, 0, tileHeight),
				color = MenuTheme.Color.Raised,
				transparency = 0.4,
				radius = MenuTheme.Radius.Tile,
				name = "Module_" .. index,
			})
			Components.Stroke(tile, MenuTheme.Color.Line, 0.7)
			Components.Label(tile, {
				text = string.upper(moduleName),
				size = UDim2.new(1, -58, 1, 0),
				position = UDim2.fromOffset(8, 0),
				color = MenuTheme.Color.Muted,
				font = MenuTheme.Font.Body,
				textSize = fs(ctx, 9),
				truncate = Enum.TextTruncate.AtEnd,
			})
			Components.Label(tile, {
				text = "LOCKED",
				size = UDim2.new(0, 50, 1, 0),
				position = UDim2.new(1, -54, 0, 0),
				color = MenuTheme.Color.Dim,
				font = MenuTheme.Font.Mono,
				textSize = fs(ctx, 8),
				align = Enum.TextXAlignment.Right,
			})
		end
		Components.Label(gunsmith, {
			text = "CAMO / RETICLE: none available. Planned reticles: "
				.. table.concat(MenuData.ReticleOptions, ", ")
				.. ". Cosmetics never change hitbox, collision or visibility.",
			size = UDim2.new(1, -32, 0, px(ctx, 28)),
			position = UDim2.fromOffset(16, footerTop),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 9),
			wrap = true,
		})
	end
	draw()
end

-- OPERATORS ----------------------------------------------------------------
local function operatorsScreen(ctx: Context, parent: Instance)
	local list = scroll(parent)
	local inspect = ctx.layout.width >= 560
	if inspect then
		list.Size = UDim2.fromScale(0.44, 1)
	end
	local profile = ctx.profile()
	local current = MenuData.Operator(profile.operator)
	header(
		ctx,
		list,
		"Operators",
		if current then current.collection .. "  /  " .. current.availability else "Choose your operator.",
		MenuTheme.Color.Amber
	)
	local grid = Components.Frame(list, {
		size = UDim2.new(1, -10, 0, 0),
		color = MenuTheme.Color.Panel,
		transparency = 1,
		name = "OperatorGrid",
	})
	grid.AutomaticSize = Enum.AutomaticSize.Y
	local columns = if ctx.layout.width >= 810 and ctx.textScale() <= 1.1 then 3 else 2
	Components.Grid(grid, UDim2.new(1 / columns, -6, 0, px(ctx, 106)), 5)
	for _, operator in MenuData.Operators do
		local owned = MenuState.Owns(ctx.state, operator.id)
		local equipped = profile.operator == operator.id
		local tile = Components.Frame(grid, {
			size = UDim2.fromOffset(106, 106),
			color = if equipped then MenuTheme.Color.Raised else MenuTheme.Color.Panel,
			transparency = if equipped then 0.16 else 0.38,
			name = "Op_" .. operator.id,
		})
		local tileStroke = Components.Stroke(
			tile,
			if equipped then MenuTheme.Color.Amber else operator.accent,
			if equipped then 0.2 else 0.76
		)
		local picture = false
		if operator.starter then
			local view = Instance.new("ViewportFrame")
			view.Size = UDim2.new(1, 0, 1, -31)
			view.BackgroundTransparency = 1
			view.Ambient = Color3.fromRGB(166, 186, 210)
			view.LightColor = Color3.fromRGB(255, 232, 201)
			view.LightDirection = Vector3.new(-0.6, -0.4, -1)
			local camera = Instance.new("Camera")
			camera.FieldOfView = 28
			camera.CFrame = CFrame.lookAt(Vector3.new(0.36, 5.26, 3.78), Vector3.new(0, 5.08, 0))
			camera.Parent = view
			view.CurrentCamera = camera
			local folder = Instance.new("Folder")
			folder.Parent = view
			local draw = require(script.Parent.ZeroPreview)(folder, CFrame.identity, operator.id, true)
			if draw then
				draw(true, 0, false)
				view.Parent = tile
				picture = true
			else
				view:Destroy()
			end
		end
		if not picture then
			Components.Label(tile, {
				text = operator.collection,
				size = UDim2.new(1, -14, 1, -34),
				position = UDim2.fromOffset(7, 0),
				color = MenuTheme.Color.Muted,
				font = MenuTheme.Font.Body,
				textSize = fs(ctx, 11),
				wrap = true,
			})
		end
		local name = Components.Label(tile, {
			text = operator.name,
			size = UDim2.new(1, -12, 0, 17),
			position = UDim2.new(0, 6, 1, -34),
			color = MenuTheme.Color.Text,
			textSize = fs(ctx, 14),
			zIndex = 2,
		})
		name.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
		Components.Label(tile, {
			text = if equipped then "EQUIPPED" elseif owned then "SELECT" else "LOCKED",
			size = UDim2.new(1, -12, 0, 15),
			position = UDim2.new(0, 6, 1, -17),
			color = if equipped
				then MenuTheme.Color.Amber
				elseif owned then MenuTheme.Color.Cyan
				else MenuTheme.Color.Muted,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 10),
			zIndex = 2,
		})
		if owned then
			local hit = Instance.new("TextButton")
			hit.Name = "Select"
			hit.BackgroundTransparency = 1
			hit.Text = ""
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 3
			hit.Selectable = true
			hit.AutoButtonColor = false
			local focusTemplate = Instance.new("Frame")
			focusTemplate.BackgroundTransparency = 1
			focusTemplate.BorderSizePixel = 0
			focusTemplate.Size = UDim2.fromScale(1, 1)
			hit.SelectionImageObject = focusTemplate
			local focused = false
			Components.Bind(hit, function()
				ctx.actions.selectOperator(operator.id)
			end)
			hit.MouseEnter:Connect(function()
				tile.BackgroundColor3 = Color3.fromHex(MenuTheme.Color.Raised)
				if not focused then
					tileStroke.Transparency = 0.2
				end
			end)
			hit.MouseLeave:Connect(function()
				tile.BackgroundColor3 =
					Color3.fromHex(if equipped then MenuTheme.Color.Raised else MenuTheme.Color.Panel)
				if not focused then
					tileStroke.Transparency = if equipped then 0.2 else 0.62
				end
			end)
			hit.SelectionGained:Connect(function()
				focused = true
				tileStroke.Color = Color3.fromHex(MenuTheme.Color.Amber)
				tileStroke.Transparency = 0
				tileStroke.Thickness = 2
			end)
			hit.SelectionLost:Connect(function()
				focused = false
				tileStroke.Color = Color3.fromHex(if equipped then MenuTheme.Color.Amber else operator.accent)
				tileStroke.Transparency = if equipped then 0.2 else 0.62
				tileStroke.Thickness = 1
			end)
			hit.Parent = tile
		end
	end
	local footer = card(ctx, list, 84)
	Components.Label(footer, {
		text = "SELECTED: " .. (if current then current.name else string.upper(profile.operator)),
		size = UDim2.new(1, -32, 0, 22),
		position = UDim2.fromOffset(16, 10),
		color = MenuTheme.Color.Amber,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 14),
	})
	Components.Label(footer, {
		text = (if current then current.brief else "") .. "  Session only. Preview outfits.",
		size = UDim2.new(1, -32, 0, 40),
		position = UDim2.fromOffset(16, 34),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 11),
		wrap = true,
	})
end

-- CAREER -------------------------------------------------------------------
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
		loadoutScreen(ctx, parent)
	elseif destination == "operators" then
		operatorsScreen(ctx, parent)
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
