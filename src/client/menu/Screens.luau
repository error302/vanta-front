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
}

local function fs(ctx: Context, base: number): number
	return math.max(11, math.round(base * math.max(0.76, ctx.layout.scale)))
end

local function px(ctx: Context, value: number): number
	-- Child offsets inside cards are in reference pixels, so scaled sizes and
	-- heights must never fall below that reference or the content overlaps.
	return math.max(value, math.round(value * ctx.layout.scale))
end

local function clear(parent: Instance)
	for _, child in parent:GetChildren() do
		child:Destroy()
	end
end

local function scroll(parent: Instance): ScrollingFrame
	local frame = Instance.new("ScrollingFrame")
	frame.Name = "ScreenScroll"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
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
		size = UDim2.new(1, -20, 0, 16),
		position = UDim2.fromOffset(12, 10),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Heading,
		textSize = fs(ctx, 10),
	})
	Components.Label(tile, {
		text = value,
		size = UDim2.new(1, -20, 0, px(ctx, 30) + 8),
		position = UDim2.fromOffset(12, px(ctx, 28) + 10),
		color = accent or MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = fs(ctx, 24),
	})
	return tile
end

-- PLAY ---------------------------------------------------------------------
local function playScreen(ctx: Context, parent: Instance, rebuild: () -> ())
	local current = ctx.placeMap() or "TrainingFacility"
	if MenuData.InBuild(current, current) and not ctx.queueEnabled() then
		local harbor = current == "DeadHarbor"
		local panel = Components.Frame(parent, {
			size = UDim2.fromScale(0.46, 0.9),
			position = UDim2.fromScale(0.025, 0.05),
			transparency = 1,
			color = MenuTheme.Color.Void,
		})
		Components.Frame(
			panel,
			{ size = UDim2.fromOffset(54, 3), position = UDim2.fromScale(0, 0.04), color = MenuTheme.Color.Signal }
		)
		local function line(y: number, height: number, text: string, size: number, color: string, font: string)
			Components.Label(panel, {
				text = text,
				size = UDim2.fromScale(1, height),
				position = UDim2.fromScale(0, y),
				color = color,
				font = font,
				textSize = fs(ctx, size),
				wrap = true,
			})
		end
		line(
			0.08,
			0.1,
			if harbor then "DH   /   01      RELAY RUN" else "VF   /   00      PRACTICE",
			14,
			MenuTheme.Color.Amber,
			MenuTheme.Font.Heading
		)
		line(
			0.19,
			0.21,
			if harbor then "DEAD HARBOR" else "THE FOUNDRY",
			if ctx.layout.compact then 38 else 44,
			MenuTheme.Color.Text,
			MenuTheme.Font.Heading
		)
		line(
			0.41,
			0.26,
			if harbor
				then "Link three terminals in 90 seconds. Hold each pad for two seconds."
				else "Practice movement and test the ARC-7 against moving targets.",
			20,
			MenuTheme.Color.Text,
			MenuTheme.Font.Body
		)
		Components.Button(panel, {
			text = "DEPLOY",
			size = UDim2.new(0.8, 0, 0, 44),
			position = UDim2.fromScale(0, 0.73),
			primary = true,
			accent = MenuTheme.Color.Amber,
			onActivate = function()
				ctx.actions.deploy(current)
			end,
		})
		return
	end
	local list = scroll(parent)
	local profile = ctx.profile()
	header(ctx, list, "Play", "Choose a destination. Status below comes from the server.", MenuTheme.Color.Amber)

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

	local placeMap = ctx.placeMap()
	for _, map in MenuData.Maps do
		local isHarbor = map.id == "DeadHarbor"
		local available = map.playable and MenuData.InBuild(map.id, placeMap)
		if available or (isHarbor and not placeMap) then
			local box = card(ctx, list, 122)
			Components.Label(box, {
				text = string.upper(map.name),
				size = UDim2.new(1, -250, 0, 24),
				position = UDim2.fromOffset(16, 12),
				color = MenuTheme.Color.Text,
				font = MenuTheme.Font.Heading,
				textSize = fs(ctx, 16),
			})
			Components.Label(box, {
				text = map.objective,
				size = UDim2.new(1, -250, 0, 36),
				position = UDim2.fromOffset(16, 38),
				color = MenuTheme.Color.Muted,
				font = MenuTheme.Font.Body,
				textSize = fs(ctx, 12),
				wrap = true,
			})
			chip(ctx, box, string.upper(map.mode) .. "  /  " .. string.upper(map.status), map.accent, 16, 84)
			if available then
				Components.Button(box, {
					text = "DEPLOY",
					size = UDim2.fromOffset(px(ctx, 150) + 24, 42),
					position = UDim2.new(1, -16, 0.5, 0),
					anchor = Vector2.new(1, 0.5),
					accent = map.accent,
					primary = true,
					onActivate = function()
						ctx.actions.deploy(map.id)
					end,
				})
			else
				Components.Button(box, {
					text = "NOT IN THIS BUILD",
					size = UDim2.fromOffset(px(ctx, 150) + 24, 42),
					position = UDim2.new(1, -16, 0.5, 0),
					anchor = Vector2.new(1, 0.5),
					disabled = true,
					onActivate = function() end,
				})
			end
		end
	end

	-- Active profile strip: real values only.
	local summary = card(ctx, list, 86)
	local operator = MenuData.Operator(profile.operator)
	local primary = MenuData.Weapon(profile.primary)
	local secondary = MenuData.Weapon(profile.secondary)
	chip(ctx, summary, "ACTIVE", MenuTheme.Color.Green, 16, 12)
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
	})
end

-- LOADOUT ------------------------------------------------------------------
local function loadoutScreen(ctx: Context, parent: Instance)
	local list = scroll(parent)
	local profile = ctx.profile()
	header(ctx, list, "Loadout", "Current training build. Select a weapon to inspect it.", MenuTheme.Color.Cyan)

	local selected = if ctx.state.activeSlot == "Secondary" then "side_01" else "ar_01"
	local function draw()
		clear(list)
		local weapon = MenuData.Weapon(selected) or MenuData.Weapons[1]
		-- Slot toggle.
		local tabs = Components.Frame(list, {
			size = UDim2.new(1, -10, 0, 44),
			color = MenuTheme.Color.Panel,
			transparency = 1,
			name = "Slots",
		})
		local tabWidth = px(ctx, 150) + 30
		Components.Button(tabs, {
			text = "PRIMARY",
			size = UDim2.fromOffset(tabWidth, 40),
			primary = selected == "ar_01",
			onActivate = function()
				selected = "ar_01"
				ctx.state.activeSlot = "Primary"
				draw()
			end,
		})
		Components.Button(tabs, {
			text = "SECONDARY",
			size = UDim2.fromOffset(tabWidth, 40),
			position = UDim2.fromOffset(tabWidth + 10, 0),
			primary = selected == "side_01",
			onActivate = function()
				selected = "side_01"
				ctx.state.activeSlot = "Secondary"
				draw()
			end,
		})

		-- Interactive 3D weapon preview.
		local viewport = Components.Frame(list, {
			size = UDim2.new(1, -10, 0, math.max(px(ctx, 190), 150)),
			color = MenuTheme.Color.Backdrop,
			radius = MenuTheme.Radius.Panel,
			name = "PreviewPanel",
		})
		Components.Stroke(viewport, MenuTheme.Color.Line, 0.5)
		local preview = WeaponPreview.New(viewport, UDim2.fromScale(1, 1))
		preview.setWeapon(weapon.id)
		preview.setLow(ctx.lowGraphics)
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
			accent = MenuTheme.Color.Cyan,
			onActivate = function()
				preview.rotate(38, 0)
			end,
		})
		Components.Button(controlsRow, {
			text = "ZOOM +",
			size = UDim2.fromOffset(ctrlWidth, 36),
			position = UDim2.fromOffset(ctrlWidth + 8, 0),
			accent = MenuTheme.Color.Cyan,
			onActivate = function()
				preview.setZoom(-40)
			end,
		})
		Components.Button(controlsRow, {
			text = "ZOOM -",
			size = UDim2.fromOffset(ctrlWidth, 36),
			position = UDim2.fromOffset((ctrlWidth + 8) * 2, 0),
			accent = MenuTheme.Color.Cyan,
			onActivate = function()
				preview.setZoom(40)
			end,
		})
		Components.Label(controlsRow, {
			text = "DRAG TO ROTATE",
			size = UDim2.new(1, -(ctrlWidth + 8) * 3 - 10, 0, 36),
			position = UDim2.fromOffset((ctrlWidth + 8) * 3, 0),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 10),
			align = Enum.TextXAlignment.Right,
		})
		-- The viewport drag listener sits under the controls; keep it alive
		-- through one render-step ticker stored on the screen context.
		task.spawn(function()
			while viewport.Parent do
				preview.tick(task.wait())
			end
		end)

		-- Weapon list.
		for _, item in MenuData.Weapons do
			local active = item.id == weapon.id
			local row = Components.Button(list, {
				text = string.format(
					"%s   /   %s   /   %s   /   %s",
					string.upper(item.name),
					string.upper(item.slot),
					item.classId,
					string.upper(
						if item.id == profile.primary or item.id == profile.secondary then item.status else "SELECT"
					)
				),
				size = UDim2.new(1, -10, 0, 42),
				left = true,
				primary = active,
				textSize = fs(ctx, 12),
				name = "Weapon_" .. item.id,
				onActivate = function()
					selected = item.id
					ctx.actions.selectWeapon(item.id)
					draw()
				end,
			})
			row.TextTruncate = Enum.TextTruncate.AtEnd
		end

		-- Selected weapon facts.
		local detail = card(ctx, list, 128)
		Components.Label(detail, {
			text = string.upper(weapon.name) .. "   /   " .. string.upper(weapon.slot),
			size = UDim2.new(1, -32, 0, 22),
			position = UDim2.fromOffset(16, 10),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 14),
		})
		local facts = if weapon.id == "ar_01"
			then string.format(
				"%s. Virtual capacity %d. Cycle %.3f s. Reload %.2f s. Virtual recoil and spread are active in the range.",
				weapon.role,
				WeaponFeel.Capacity,
				WeaponFeel.FireInterval,
				WeaponFeel.ReloadTime
			)
			else string.format(
				"%s. %s. Preview uses a procedural placeholder silhouette.",
				weapon.role,
				weapon.status
			)
		Components.Label(detail, {
			text = facts,
			size = UDim2.new(1, -32, 0, 54),
			position = UDim2.fromOffset(16, 34),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 12),
			wrap = true,
		})
		Components.Label(detail, {
			text = "EQUIPPED: " .. string.upper(profile.primary) .. " + " .. string.upper(profile.secondary),
			size = UDim2.new(1, -32, 0, 18),
			position = UDim2.fromOffset(16, 94),
			color = MenuTheme.Color.Cyan,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 10),
		})

		-- Gunsmith, camo. No modules exist yet, so all are labelled planned.
		local gunsmith = card(ctx, list, 104)
		Components.Label(gunsmith, {
			text = "GUNSMITH",
			size = UDim2.new(1, -32, 0, 22),
			position = UDim2.fromOffset(16, 10),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 14),
		})
		Components.Label(gunsmith, {
			text = "Slots planned: "
				.. table.concat(MenuData.GunsmithSlots, ", ")
				.. ". No modules are available in this build.",
			size = UDim2.new(1, -32, 0, 40),
			position = UDim2.fromOffset(16, 34),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 11),
			wrap = true,
		})
		Components.Label(gunsmith, {
			text = "RETICLE OPTIONS (PLANNED): " .. table.concat(MenuData.ReticleOptions, "  /  "),
			size = UDim2.new(1, -32, 0, 18),
			position = UDim2.fromOffset(16, 78),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 10),
		})
		local camo = card(ctx, list, 60)
		Components.Label(camo, {
			text = "CAMO: no camos are available yet. Camos never change hitbox, collision or visibility.",
			size = UDim2.new(1, -32, 1, 0),
			position = UDim2.fromOffset(16, 0),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 12),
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
		Components.Stroke(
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
			Components.Bind(hit, function()
				ctx.actions.selectOperator(operator.id)
			end)
			hit.MouseEnter:Connect(function()
				tile.BackgroundColor3 = Color3.fromHex(MenuTheme.Color.Raised)
			end)
			hit.MouseLeave:Connect(function()
				tile.BackgroundColor3 =
					Color3.fromHex(if equipped then MenuTheme.Color.Raised else MenuTheme.Color.Panel)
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
			color = if value >= challenge.target then MenuTheme.Color.Green else MenuTheme.Color.Amber,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 13),
			align = Enum.TextXAlignment.Right,
		})
		local rail, fill = Components.Bar(
			box,
			200,
			math.max(5, px(ctx, 6)),
			if value >= challenge.target then MenuTheme.Color.Green else MenuTheme.Color.Amber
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
	local box = card(ctx, list, 150)
	Components.Frame(box, {
		size = UDim2.fromOffset(px(ctx, 64), 3),
		position = UDim2.fromOffset(16, 44),
		color = MenuTheme.Color.Amber,
		name = "Rule",
	})
	Components.Label(box, {
		text = "STORE CLOSED",
		size = UDim2.new(1, -32, 0, 30),
		position = UDim2.fromOffset(16, 12),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = fs(ctx, 22),
	})
	Components.Label(box, {
		text = "No cosmetic products are approved or available. Purchases stay disabled until approved items, prices and server receipt handling exist (M7-05).",
		size = UDim2.new(1, -32, 0, 56),
		position = UDim2.fromOffset(16, 60),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = fs(ctx, 12),
		wrap = true,
	})
	for _, product in MenuData.Products do
		local row = card(ctx, list, 78)
		Components.Label(row, {
			text = product.name,
			size = UDim2.new(1, -180, 1, 0),
			position = UDim2.fromOffset(16, 0),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 13),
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
		Components.Label(box, {
			text = row.label,
			size = UDim2.new(1, -240, 0, 22),
			position = UDim2.fromOffset(16, 10),
			color = MenuTheme.Color.Text,
			font = MenuTheme.Font.Heading,
			textSize = fs(ctx, 13),
		})
		Components.Label(box, {
			text = row.hint,
			size = UDim2.new(1, -240, 0, 18),
			position = UDim2.fromOffset(16, 34),
			color = MenuTheme.Color.Dim,
			font = MenuTheme.Font.Body,
			textSize = fs(ctx, 10),
		})
		Components.Label(box, {
			text = settingText(row, value),
			size = UDim2.fromOffset(px(ctx, 110) + 20, 36),
			position = UDim2.new(1, -px(ctx, 170) - 20, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
			color = MenuTheme.Color.Amber,
			font = MenuTheme.Font.Mono,
			textSize = fs(ctx, 13),
			align = Enum.TextXAlignment.Center,
			name = "Value",
		})
		local btn = px(ctx, 44) + 16
		local minusX = 1 - (btn * 2 + 14 + px(ctx, 110) + 24)
		Components.Button(box, {
			text = "-",
			size = UDim2.fromOffset(btn, 36),
			position = UDim2.fromScale(minusX, 0.5),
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
			size = UDim2.fromOffset(btn, 36),
			position = UDim2.new(1, -btn - 14, 0.5, 0),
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
