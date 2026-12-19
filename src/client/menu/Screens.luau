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
	-- The server stages one runtime map per server session. "Active" is that
	-- map; a staged map is listed but needs a Play restart to become active.
	local active = ctx.placeMap() or "TrainingFacility"
	local poolValue = ReplicatedStorage:GetAttribute("VFMapPool")
	local pool = if typeof(poolValue) == "string" then poolValue else nil
	header(ctx, list, "Play", "Choose a destination. Map access below comes from the server.", MenuTheme.Color.Amber)

	-- Quick Play and the unified matchmaking queue.
	local quick = card(ctx, list, 112)
	Components.Label(quick, {
		text = "QUICK PLAY",
		size = UDim2.new(1, -40, 0, 22),
		position = UDim2.fromOffset(16, 12),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 16),
	})
	local enabled = ctx.queueEnabled()
	local queueState = if enabled then profile.queue else "unavailable"
	Components.Label(quick, {
		text = MenuData.QueueStatus(queueState, enabled),
		size = UDim2.new(1, -230, 0, 34),
		position = UDim2.fromOffset(16, 38),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 12),
		wrap = true,
	})
	chip(ctx, quick, "UNIFIED QUEUE", MenuTheme.Color.Cyan, 16, 78)
	if enabled then
		local queued = queueState == "queued"
		Components.Button(quick, {
			text = if queued then "CANCEL QUEUE" else "FIND MATCH",
			size = UDim2.fromOffset(px(ctx, 150) + 24, 40),
			position = UDim2.new(1, -16, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			primary = not queued,
			onActivate = function()
				ctx.actions.queue(if queued then "cancel" else "queue")
				rebuild()
			end,
		})
	else
		Components.Button(quick, {
			text = "NOT ACTIVE YET",
			size = UDim2.fromOffset(px(ctx, 150) + 24, 40),
			position = UDim2.new(1, -16, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			disabled = true,
			onActivate = function() end,
		})
	end

	-- Selection lives in the shared menu state so a rebuild (viewport, queue or
	-- profile update) does not lose it.
	local selected = ctx.state.deployMap
	if not selected or not MenuData.Map(selected) then
		selected = active
	end
	local selectedMap = MenuData.Map(selected)

	Components.Label(list, {
		text = "MAP SELECT",
		size = UDim2.new(1, -10, 0, 20),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 11),
	})
	local columnWidth = UDim2.new(1, -196, 0, 24)
	for _, map in MenuData.Maps do
		local access = MenuData.MapAccess(map, active, pool)
		local chosen = map.id == selected
		local open = access == "active" or access == "standby"
		local box = card(ctx, list, 126, if chosen then MenuTheme.Color.Raised else nil)
		Components.Stroke(
			box,
			if chosen then map.accent else MenuTheme.Color.Line,
			if chosen then 0.05 else 0.7,
			if chosen then 2 else 1
		)
		local band = Components.Frame(box, {
			size = UDim2.fromOffset(3, px(ctx, 44)),
			position = UDim2.fromOffset(10, 12),
			color = map.accent,
			radius = 2,
			name = "Accent",
		})
		band.BackgroundTransparency = if open then 0.05 else 0.6
		Components.Label(box, {
			text = string.upper(map.name),
			size = columnWidth,
			position = UDim2.fromOffset(22, 10),
			color = if open then MenuTheme.Color.Text else MenuTheme.Color.Muted,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 16),
			truncate = Enum.TextTruncate.AtEnd,
		})
		chip(ctx, box, string.upper(map.mode), map.accent, 22, 36)
		Components.Label(box, {
			text = map.objective,
			size = UDim2.new(1, -196, 0, 34),
			position = UDim2.fromOffset(22, 62),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 11),
			wrap = true,
		})
		Components.Label(box, {
			text = MenuData.MapAccessHint(map, access, active),
			size = UDim2.new(1, -196, 0, 22),
			position = UDim2.fromOffset(22, 98),
			color = if access == "active"
				then MenuTheme.StatusColor("Positive", ctx.colorblind())
				else MenuTheme.Color.Dim,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 9),
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Label(box, {
			text = MenuData.MapAccessLabel(access) .. "   /   " .. string.upper(map.status),
			size = UDim2.fromOffset(150, 20),
			position = UDim2.new(1, -166, 0, 10),
			color = if access == "active" then MenuTheme.StatusColor("Positive", ctx.colorblind()) else map.accent,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 9),
			align = Enum.TextXAlignment.Right,
			truncate = Enum.TextTruncate.AtEnd,
		})
		Components.Button(box, {
			text = if chosen then "SELECTED" elseif open then "SELECT" else "LOCKED",
			size = UDim2.fromOffset(140, 38),
			position = UDim2.new(1, -16, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			accent = map.accent,
			disabled = not open,
			onActivate = function()
				ctx.state.deployMap = MenuData.SelectMap(selected, map.id)
				rebuild()
			end,
		})
	end

	local deployBar = card(ctx, list, 92)
	local selectedAccess = if selectedMap then MenuData.MapAccess(selectedMap, active, pool) else "planned"
	local canDeploy = MenuData.CanDeploy(selected, active)
	Components.Label(deployBar, {
		text = if selectedMap then string.upper(selectedMap.name) else "NO MAP SELECTED",
		size = UDim2.new(1, -236, 0, 22),
		position = UDim2.fromOffset(16, 10),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 14),
		truncate = Enum.TextTruncate.AtEnd,
	})
	Components.Label(deployBar, {
		text = if selectedMap then MenuData.MapAccessHint(selectedMap, selectedAccess, active) else "",
		size = UDim2.new(1, -236, 0, 32),
		position = UDim2.fromOffset(16, 36),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 10),
		wrap = true,
	})
	Components.Button(deployBar, {
		text = if canDeploy then "DEPLOY" elseif selectedAccess == "standby" then "RESTART TO LOAD" else "UNAVAILABLE",
		size = UDim2.fromOffset(200, 44),
		position = UDim2.new(1, -16, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		accent = if selectedMap then selectedMap.accent else MenuTheme.Color.Amber,
		primary = canDeploy,
		disabled = not canDeploy,
		onActivate = function()
			if canDeploy and selectedMap then
				ctx.actions.deploy(selectedMap.id)
			end
		end,
	})

	-- Active profile strip: real values only.
	local summary = card(ctx, list, 86)
	local operator = MenuData.Operator(profile.operator)
	local primary = MenuData.Weapon(profile.primary)
	local secondary = MenuData.Weapon(profile.secondary)
	chip(ctx, summary, "ACTIVE", MenuTheme.StatusColor("Positive", ctx.colorblind()), 16, 12)
	Components.Label(summary, {
		text = string.format(
			"%s   /   %s   +   %s   /   LEVEL %d",
			if operator then operator.name else string.upper(profile.operator),
			if primary then string.upper(primary.name) else string.upper(profile.primary),
			if secondary then string.upper(secondary.name) else string.upper(profile.secondary),
			MenuData.Progress(profile.xp).level
		),
		size = UDim2.new(1, -32, 0, 24),
		position = UDim2.fromOffset(16, 40),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 13),
		truncate = Enum.TextTruncate.AtEnd,
	})
end

-- LOADOUT ------------------------------------------------------------------
local function loadoutScreen(ctx: Context, parent: Instance)
	local list = scroll(parent)
	local profile = ctx.profile()
	header(
		ctx,
		list,
		"Loadout",
		"Two weapons in the training build. Selecting a weapon sets the active slot on your session profile.",
		MenuTheme.Color.Cyan
	)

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
		local built = weapon.status == "In training build"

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
		local stage = Components.Frame(hero, {
			size = UDim2.new(0.54, 0, 1, -2),
			position = UDim2.fromOffset(0, 2),
			color = MenuTheme.Color.Void,
			transparency = 1,
			name = "HeroStage",
		})
		local preview = WeaponPreview.New(stage, UDim2.fromScale(1, 1))
		preview.setWeapon(weapon.id)
		preview.setLow(ctx.lowGraphics)
		-- Frame the model tighter than the default inspection distance.
		preview.setZoom(-55)
		task.spawn(function()
			while stage.Parent do
				preview.tick(task.wait())
			end
		end)
		local info = Components.Frame(hero, {
			size = UDim2.new(0.46, 0, 1, -2),
			position = UDim2.new(0.54, 0, 0, 2),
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
		local padX = 14
		Components.Label(info, {
			text = string.upper(slot) .. " SLOT   /   " .. string.upper(weapon.classId),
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
			text = weapon.role .. "   /   " .. string.upper(weapon.status),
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
			spec(specs, 0, 0.32, "Capacity", tostring(weapon.capacity), accent)
			spec(specs, 0.34, 0.32, "Cycle", string.format("%.3f s", WeaponFeel.FireInterval), MenuTheme.Color.Text)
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
				then "Virtual recoil, spread and reload are active in the range."
				else "Placeholder silhouette only. No runtime behaviour yet.",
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
		local ctrlWidth = px(ctx, 96) + 26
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
			text = "DRAG TO ROTATE",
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
				"EQUIPPED IN PROFILE: %s + %s   /   SELECTING A WEAPON SETS THE ACTIVE SLOT (SESSION ONLY)",
				if primaryName then string.upper(primaryName.name) else string.upper(profile.primary),
				if secondaryName then string.upper(secondaryName.name) else string.upper(profile.secondary)
			),
			size = UDim2.new(1, -10, 0, 18),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 9),
			truncate = Enum.TextTruncate.AtEnd,
		})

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
	header(
		ctx,
		list,
		"Operators",
		"Eight original contenders. Starters are free; earned operators arrive with progression.",
		MenuTheme.Color.Amber
	)
	local profile = ctx.profile()
	local grid = Components.Frame(list, {
		size = UDim2.new(1, -10, 0, 0),
		color = MenuTheme.Color.Panel,
		transparency = 1,
		name = "OperatorGrid",
	})
	grid.AutomaticSize = Enum.AutomaticSize.Y
	Components.Grid(grid, UDim2.new(0.5, -6, 0, math.max(px(ctx, 118), 96)), px(ctx, 10))
	for _, operator in MenuData.Operators do
		local owned = MenuState.Owns(ctx.state, operator.id)
		local equipped = profile.operator == operator.id
		local tile = Components.Frame(grid, {
			size = UDim2.new(0.5, -6, 0, math.max(px(ctx, 118), 96)),
			color = if equipped then MenuTheme.Color.Raised else MenuTheme.Color.Panel,
			transparency = 0.04,
			radius = MenuTheme.Radius.Tile,
			name = "Op_" .. operator.id,
		})
		local tileStroke = Components.Stroke(
			tile,
			if equipped then MenuTheme.Color.Amber else operator.accent,
			if equipped then 0.2 else 0.62
		)
		local band = Components.Frame(tile, {
			size = UDim2.new(0, 4, 1, -16),
			position = UDim2.fromOffset(8, 8),
			color = operator.accent,
			name = "Accent",
		})
		band.BackgroundTransparency = if owned then 0.1 else 0.55
		Components.Label(tile, {
			text = operator.name,
			size = UDim2.new(1, -30, 0, 22),
			position = UDim2.fromOffset(20, 8),
			color = if owned then MenuTheme.Color.Text else MenuTheme.Color.Muted,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 15),
			zIndex = 2,
		})
		Components.Label(tile, {
			text = operator.collection .. "  /  " .. operator.availability,
			size = UDim2.new(1, -30, 0, 16),
			position = UDim2.fromOffset(20, 30),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 10),
			zIndex = 2,
		})
		Components.Label(tile, {
			text = operator.brief,
			size = UDim2.new(1, -30, 0, 34),
			position = UDim2.fromOffset(20, 46),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 10),
			wrap = true,
			zIndex = 2,
		})
		Components.Label(tile, {
			text = if equipped then "EQUIPPED" elseif owned then "TAP TO SELECT" else "LOCKED",
			size = UDim2.new(1, -30, 0, 16),
			position = UDim2.new(0, 20, 1, -20),
			color = if equipped
				then MenuTheme.Color.Amber
				elseif owned then MenuTheme.Color.Cyan
				else MenuTheme.Color.Dim,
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
	local current = MenuData.Operator(profile.operator)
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
		text = "Selection updates the lobby preview and your profile attribute. Ownership is session-only until M7-01. Operator outfits and rigs are placeholders in this build.",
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
		values = { "TPS", "FPS" },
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
		local box = card(ctx, list, 64)
		-- One control cluster measured from the right edge: [−] gap [value]
		-- gap [+]. The label column stops 12 px before the minus button.
		local buttonWidth = px(ctx, 44) + 16
		local controlGap = 8
		local valueWidth = px(ctx, 110) + 20
		local valueX = buttonWidth + 14 + controlGap + valueWidth
		local minusX = valueX + controlGap + buttonWidth
		local labelWidth = UDim2.new(1, -(minusX + 28), 0, 22)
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
			position = UDim2.new(1, -valueX, 0.5, 0),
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
			position = UDim2.new(1, -minusX, 0.5, 0),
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
			position = UDim2.new(1, -buttonWidth - 14, 0.5, 0),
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
	local pad = card(ctx, list, 76)
	Components.Label(pad, {
		text = "CONTROLLER AND TOUCH",
		size = UDim2.new(1, -32, 0, 20),
		position = UDim2.fromOffset(16, 10),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 13),
	})
	Components.Label(pad, {
		text = "Gamepad uses the fixed default bindings. Controller dead zone, inversion and remapping are not implemented yet. Touch layout editing uses the Controls panel.",
		size = UDim2.new(1, -32, 0, 36),
		position = UDim2.fromOffset(16, 32),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 11),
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
