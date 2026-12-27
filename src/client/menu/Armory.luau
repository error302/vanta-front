--!strict
local shared = game:GetService("ReplicatedStorage").shared
local data = require(shared.MenuData)
local MenuTheme = require(shared.Config.MenuTheme)
local arc = require(shared.ArcBuild)
local ui = require(script.Parent.Components)
local weapon = require(script.Parent.WeaponPreview)
local GameAudio = require(script.Parent.Parent:WaitForChild("GameAudio"))
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local gui = game:GetService("GuiService")
local Armory = {}
local scale = UDim2.fromScale
local rgb = Color3.fromHex
local gold, white, muted = MenuTheme.Color.Amber, MenuTheme.Color.Text, MenuTheme.Color.Muted
local slateGlass = Color3.fromHex(MenuTheme.Color.Glass)
local function box(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	action: (() -> ())?,
	active: boolean?,
	solid: boolean?
): any
	local b: any = Instance.new(if action then "TextButton" else "Frame")
	b.Name = name
	b.Position = scale(x, y)
	b.Size = scale(w, h)
	b.BackgroundColor3 = if solid then rgb(gold) elseif active then Color3.fromRGB(58, 43, 24) else slateGlass
	b.BackgroundTransparency = if solid then 0 elseif active then 0.12 elseif action then 0.34 else 0.56
	b.BorderSizePixel = 0
	b.Parent = parent
	if action then
		b.Text = ""
		b.Selectable = true
		-- Empty focus template: focus feedback is the border colour change below.
		local selection = Instance.new("Frame")
		selection.BackgroundTransparency = 1
		selection.BorderSizePixel = 0
		selection.Size = UDim2.fromScale(1, 1)
		b.SelectionImageObject = selection
		ui.Bind(b, function()
			GameAudio.Play("RelayLink", { speed = 1.65, volume = 0.28 })
			action()
		end)
	end
	local rest = if solid then 1 elseif active then 0.75 else 0.92
	local border = ui.Stroke(b, if active or solid then gold else "829AA9", rest, 1)
	if active and not solid then
		local line = Instance.new("Frame")
		line.Name = "Selected"
		line.Size = UDim2.new(0, 3, 1, 0)
		line.BorderSizePixel = 0
		line.BackgroundColor3 = rgb(gold)
		line.Parent = b
	end
	if action then
		local hoverInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		b.MouseEnter:Connect(function()
			GameAudio.Play("RelayLink", { speed = 2.0, volume = 0.14 })
			TweenService:Create(border, hoverInfo, { Color = rgb(gold), Transparency = 0 }):Play()
		end)
		b.MouseLeave:Connect(function()
			local restColor = if active or solid then rgb(gold) else rgb("596974")
			local restTrans = if gui.SelectedObject == b then 0 else rest
			TweenService:Create(border, hoverInfo, { Color = restColor, Transparency = restTrans }):Play()
		end)
		b.SelectionGained:Connect(function()
			border.Transparency = 0
			border.Color = rgb(white)
		end)
		b.SelectionLost:Connect(function()
			border.Transparency = rest
			border.Color = rgb(if active or solid then gold else "829AA9")
		end)
	end
	return b
end
local function flat(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: string?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = scale(w, h)
	f.Position = scale(x, y)
	f.BackgroundTransparency = if color then 0 else 1
	f.BackgroundColor3 = rgb(color or "10141A")
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function fs(ctx: any, base: number, minimum: number?): number
	return MenuTheme.TextSize(base, ctx.layout.scale, ctx.textScale(), minimum)
end
local function label(
	ctx: any,
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: string?,
	base: number?,
	center: boolean?
)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = rgb(color or white)
	t.FontFace = ui.Face(Enum.FontWeight.Bold)
	-- Explicit TextSize (not TextScaled) so the accessibility text scale
	-- changes LOADOUT and OPERATORS text just like the other pages.
	t.TextScaled = false
	t.TextSize = fs(ctx, base or 14)
	t.TextXAlignment = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	t.Size = scale(w, h)
	t.Position = scale(x, y)
	t.Parent = parent
	return t
end
local function caption(ctx: any, b: Instance, text: string, color: string?)
	return label(ctx, b, text, 0.04, 0.1, 0.92, 0.8, color, 16, true)
end
local function focus(root: Instance, name: string)
	local target = root:FindFirstChild(name, true)
	if target and target:IsA("TextButton") then
		gui.SelectedObject = target
	end
end
-- Shared page frame: title block with BACK, then a responsive vertical scroll
-- area. The canvas never drops below a readable minimum and grows with the
-- accessibility text scale.
local function page(ctx: any, parent: Instance, frameName: string, bodyName: string, title: string, subtitle: string)
	local root = flat(parent, frameName, 0, 0, 1, 1)
	local hostH = MenuTheme.ContentHeight(ctx.layout)
	if parent:IsA("GuiObject") and (parent :: GuiObject).AbsoluteSize.Y > 8 then
		hostH = (parent :: GuiObject).AbsoluteSize.Y
	end
	local compactPage = hostH < 240
	local railLayout = ctx.layout.width >= ctx.layout.height
		and ((bodyName == "LoadoutBody" and hostH < 365) or (bodyName == "OperatorsBody" and hostH < 240))
	local titleSize = fs(ctx, if compactPage then 22 else 30)
	local subtitleSize = fs(ctx, if compactPage then 12 else 13)
	local headerHeight = MenuTheme.HeaderHeight(titleSize, subtitleSize, nil, compactPage)
	local backSize = fs(ctx, 12)
	local header = ui.PageHeader(root, {
		title = title,
		subtitle = subtitle,
		titleSize = titleSize,
		subtitleSize = subtitleSize,
		backSize = backSize,
		backWidth = math.max(86, backSize * 4 + 26),
		accent = MenuTheme.Color.Amber,
		onBack = ctx.actions.back,
		width = UDim2.new(0.95, 0, 0, headerHeight),
		compact = compactPage,
		name = "PageHeader",
	})
	header.Position = UDim2.fromScale(0.025, 0)
	header.Visible = not railLayout
	local top = if railLayout then 0 else headerHeight + (if compactPage then 8 else 16)
	-- Keep the canvas inside the actual content frame. A 160 px floor overflowed
	-- short landscape views and clipped OPERATORS / SETTINGS actions.
	local available = math.max(96, hostH - top)
	-- At 100% text the original scale layout must stay fully on screen, including
	-- the LOADOUT tray and OPERATORS equip row. Larger text still grows the canvas.
	local canvas = if railLayout
		then MenuTheme.PageBodyHeight(available, if bodyName == "OperatorsBody" then 128 else 148, ctx.textScale())
		elseif ctx.textScale() > 100 then MenuTheme.PageBodyHeight(available, 360, ctx.textScale())
		else available
	local view = Instance.new("ScrollingFrame")
	view.Name = bodyName .. "Scroll"
	view.BackgroundTransparency = 1
	view.BorderSizePixel = 0
	view.Position = UDim2.fromOffset(0, top)
	view.Size = UDim2.new(1, 0, 1, -top)
	view.CanvasSize = UDim2.fromOffset(0, canvas)
	view.ScrollBarThickness = 3
	view.ScrollBarImageColor3 = rgb(MenuTheme.Color.Line)
	view.ScrollingDirection = Enum.ScrollingDirection.Y
	view.ScrollingEnabled = canvas > available + 1
	view.Parent = root
	local body = flat(view, bodyName, 0, 0, 1, 1)
	body.Size = UDim2.new(1, 0, 0, canvas)
	return root, body, railLayout
end
-- Modal sheet with its own scroll canvas, so pickers and inspection remain
-- readable at compact sizes and 130% text scale.
local function modal(
	ctx: any,
	parent: Instance,
	name: string,
	transparency: number,
	minBase: number
): (ScrollingFrame, Frame)
	local available = math.max(120, math.round(MenuTheme.ContentHeight(ctx.layout) * 0.98))
	local canvas = MenuTheme.PageBodyHeight(available, minBase, ctx.textScale())
	local sheet = Instance.new("ScrollingFrame")
	sheet.Name = name
	sheet.Position = scale(0.01, 0.01)
	sheet.Size = scale(0.98, 0.98)
	sheet.BackgroundColor3 = slateGlass
	sheet.BackgroundTransparency = if name == "Trials"
		then 0.035
		else math.max(transparency, MenuTheme.Chrome.DeepTransparency)
	sheet.BorderSizePixel = 0
	sheet.ZIndex = 5
	sheet.Active = true
	sheet.ScrollBarThickness = 3
	sheet.ScrollBarImageColor3 = rgb(MenuTheme.Color.Line)
	sheet.ScrollingDirection = Enum.ScrollingDirection.Y
	sheet.CanvasSize = UDim2.fromOffset(0, canvas)
	sheet.ScrollingEnabled = canvas > available + 1
	sheet.Parent = parent
	ui.Corner(sheet, 4)
	ui.Stroke(sheet, "596974", 0.36, 1)
	local content = flat(sheet, name .. "Content", 0, 0, 1, 1)
	content.Size = UDim2.new(1, 0, 0, canvas)
	return sheet, content
end
local catalog = require(shared.TrialArsenal)
local trial = catalog.available(game:GetService("RunService"):IsStudio(), game.PlaceId, game.GameId)
local presets = {}
for i = 1, 5 do
	presets[i] = { Gun = "ar_01", Secondary = "side_01", Melee = "Knife", start = "Gun" }
end
-- Slot 1 is the live, server-persisted build. Starting from the saved code
-- keeps the first draw from overwriting it with the factory build.
local savedBuild = game.Players.LocalPlayer:GetAttribute("VFArcBuild")
local classes = { if arc.valid(savedBuild) then savedBuild else 0, 1, 3, 9, 0 }
local current = 1
local function meters(ctx: any, parent: Instance, code: number, previous: number)
	local stats = arc.stats(code).meters
	local old = arc.stats(previous).meters
	label(ctx, parent, "ARC-7   //   ASSAULT", 0.07, 0.035, 0.86, 0.12, white, 20)
	flat(parent, "Rule", 0.07, 0.18, 0.86, 0.004, "52606B")
	for i, title in { "DAMAGE", "FIRE RATE", "ACCURACY", "RECOIL CONTROL", "MOBILITY" } do
		local y = 0.206 + (i - 1) * 0.155
		local value = stats[i]
		local diff = value - old[i]
		local color = if diff == 0
			then white
			elseif ctx.colorblind() then (if diff > 0 then "62E9FF" else white)
			elseif diff > 0 then "46D778"
			else "EB4B4B"
		label(ctx, parent, title, 0.07, y, 0.62, 0.093, muted, 14)
		local num = label(
			ctx,
			parent,
			tostring(value) .. (if diff == 0 then "" else string.format("  %+d", diff)),
			0.68,
			y,
			0.25,
			0.093,
			color,
			14
		)
		num.TextXAlignment = Enum.TextXAlignment.Right
		local bar = flat(parent, title, 0.07, y + 0.102, 0.86, 0.016, "42505A")
		flat(bar, "Meter", 0, 0, value / 100, 1, "DDE6EB")
		if diff ~= 0 then
			flat(bar, "Delta", math.min(value, old[i]) / 100, -0.35, math.abs(diff) / 100, 1.7, color)
			flat(bar, "Tick", value / 100, -0.8, 0.009, 2.6, color)
		end
	end
end
function Armory.loadout(ctx: any, parent: Instance)
	local portrait = ctx.layout.width < ctx.layout.height
	local small = ctx.layout.width < 1100
	local root, body, compact = page(
		ctx,
		parent,
		"LoadoutFrame",
		"LoadoutBody",
		"Loadout",
		"Slot 01 holds your saved build. Other slots last this session."
	)
	local node = 0
	local previous = classes[current]
	local function draw()
		local selected = gui.SelectedObject
		local restore = selected and selected:IsDescendantOf(root)
		local key = if selected then selected.Name else ""
		body:ClearAllChildren()
		local code = classes[current]
		local preset = presets[current]
		local primaryInfo = catalog.get(preset.Gun)
		local function sync()
			for _, slot in { "Gun", "Secondary", "Melee" } do
				if slot ~= preset.start then
					ctx.actions.trial(preset[slot])
				end
			end
			ctx.actions.trial(preset[preset.start])
		end
		ctx.actions.build(code)
		local y = if portrait then 0.45 elseif ctx.layout.height < 540 then 0.025 else 0.075
		local h = if compact then 0.95 elseif portrait then 0.315 else 0.68 - y
		local left = box(body, "Classes", 0.016, y, if compact then 0.257 elseif portrait then 0.465 else 0.19, h)
		label(
			ctx,
			left,
			if node == 0 then "LOADOUTS" else "MODS   //   " .. arc.nodes[node],
			0.06,
			0.025,
			0.88,
			0.085,
			muted,
			13
		)
		local list = Instance.new("ScrollingFrame")
		list.ClipsDescendants = true
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.Position = scale(0.055, 0.13)
		list.Size = scale(0.89, 0.84)
		list.ScrollBarThickness = 3
		list.CanvasSize = UDim2.new(0, 0, 0, 0)
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.Parent = left
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 2)
		pad.Parent = list
		local layout = ui.List(list, 0)
		layout.Padding = UDim.new(0.025, 0)
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		if node == 0 then
			for i = 1, 5 do
				local b = box(
					list,
					"Class" .. i,
					0,
					0,
					0.97,
					if compact then 0.27 elseif small then 0.15 else 0.17,
					function()
						previous = classes[current]
						current = i
						if trial then
							preset = presets[i]
							sync()
						end
						draw()
					end,
					i == current
				)
				b.LayoutOrder = i
				if i == current then
					flat(b, "Accent", 0, 0.1, 0.016, 0.8, gold)
				end
				label(
					ctx,
					b,
					if compact
						then string.format("%02d   /   %s", i, catalog.get(presets[i].Gun).name)
						else string.format("LOADOUT  %02d", i),
					0.07,
					0.08,
					0.88,
					if small then 0.84 else 0.49,
					if i == current then gold else white,
					17
				)
				if not small and not compact then
					label(
						ctx,
						b,
						catalog.get(presets[i].Gun).name .. "  /  " .. catalog.get(presets[i].Secondary).name,
						0.07,
						0.56,
						0.85,
						0.34,
						muted,
						12
					)
				end
			end
		else
			for i = 1, 3 do
				local option = arc.option(node, i - 1)
				if not option then
					continue
				end
				local equipped = arc.choice(code, node) == i - 1
				local b = box(list, "Option" .. i, 0, 0, 0.97, 0.306, function()
					previous = code
					classes[current] = arc.swap(code, node, i - 1)
					draw()
				end, equipped)
				b.LayoutOrder = i
				label(
					ctx,
					b,
					option.name,
					0.07,
					0.035,
					0.86,
					if compact then 0.45 else 0.28,
					if equipped then gold else white,
					16
				)
				if not compact then
					label(ctx, b, option.detail, 0.07, 0.33, 0.86, 0.23, muted, 12)
				end
				local diff = arc.stats(arc.swap(code, node, i - 1)).meters
				local now = arc.stats(code).meters
				local diffLabel = label(
					ctx,
					b,
					if equipped
						then "EQUIPPED"
						else string.format(
							"RATE %+d   ACC %+d   CTRL %+d",
							diff[2] - now[2],
							diff[3] - now[3],
							diff[4] - now[4]
						),
					0.07,
					0.60,
					0.87,
					0.32,
					gold,
					11
				)
				diffLabel.TextWrapped = true
			end
		end
		local function picker()
			local sheet, content = modal(ctx, root, "Trials", 0.015, 360)
			sheet.SelectionGroup = true
			label(ctx, content, "SELECT WEAPON    /    SESSION ONLY", 0.035, 0.015, 0.91, 0.085, gold, 18)
			for i, id in catalog.order do
				local w = catalog.get(id)
				local b = box(
					content,
					id,
					0.03 + ((i - 1) % 3) * 0.316,
					0.12 + math.floor((i - 1) / 3) * 0.173,
					0.30,
					0.153,
					function()
						preset.Gun, preset.Secondary, preset.Melee, preset.start =
							catalog.select(id, preset.Gun, preset.Secondary, preset.Melee)
						sync()
						sheet:Destroy()
						node = 0
						draw()
						if gui.SelectedObject or restore then
							focus(root, "Choose")
						end
					end,
					preset[preset.start] == id
				)
				label(ctx, b, w.kind .. "   /   " .. w.name, 0.05, 0.06, 0.9, 0.42, white, 17)
				label(
					ctx,
					b,
					("%d DMG    %d MAG    %.2fs"):format(w.damage, w.capacity, w.interval)
						.. (if w.quiet then "   QUIET" else ""),
					0.05,
					0.52,
					0.9,
					0.40,
					muted,
					13
				)
			end
			caption(
				ctx,
				box(content, "Close", 0.662, 0.812, 0.3, 0.153, function()
					local returnFocus = gui.SelectedObject ~= nil
					sheet:Destroy()
					if returnFocus then
						focus(root, "Choose")
					end
				end, false, true),
				"BACK",
				"151A21"
			)
			if gui.SelectedObject then
				focus(sheet, preset[preset.start])
			end
		end
		if compact then
			-- A short landscape screen has room for two rails and the bench.
			-- Keep the socket choices and actions on screen together.
			local actions = flat(body, "Actions", 0.711, y, 0.28, h)
			if node == 0 then
				local starting = catalog.get(preset[preset.start])
				label(ctx, actions, starting.name .. "   /   " .. starting.kind, 0, 0, 1, 0.18, white, 16, true)
				if trial then
					caption(ctx, box(actions, "Choose", 0, 0.2, 1, 0.23, picker, true), "CHANGE WEAPON", gold)
				end
				if preset.Gun == "ar_01" then
					caption(
						ctx,
						box(actions, "Customize", 0, 0.47, 1, 0.24, function()
							node = 1
							previous = code
							draw()
							if restore then
								focus(root, "Node1")
							end
						end, false, true),
						"GUNSMITH",
						"151A21"
					)
				end
				caption(ctx, box(actions, "Back", 0, 0.75, 1, 0.24, ctx.actions.back), "BACK")
			else
				for i, name in arc.nodes do
					local b = box(
						actions,
						"Node" .. i,
						((i - 1) % 2) * 0.51,
						math.floor((i - 1) / 2) * 0.25,
						0.49,
						0.22,
						function()
							node = i
							previous = code
							draw()
						end,
						node == i
					)
					label(ctx, b, name, 0, 0, 1, 1, if node == i then gold else white, 13, true)
				end
				caption(
					ctx,
					box(actions, "Customize", 0, 0.76, 1, 0.23, function()
						node = 0
						draw()
					end, false, true),
					"DONE",
					"151A21"
				)
			end
			if restore then
				focus(root, key)
			end
			return
		end
		local x, width = if portrait then 0.51 else 0.792, if portrait then 0.47 else 0.192
		local panel = box(body, "Stats", x, y, width, h * (if trial and node == 0 then 0.81 else 0.92))
		if node > 0 or preset[preset.start] == "ar_01" then
			meters(ctx, panel, code, previous)
		else
			local w = catalog.get(preset[preset.start])
			for i, line in
				{
					w.name .. "   /   " .. w.kind,
					"DAMAGE    " .. w.damage,
					"INTERVAL    " .. w.interval .. " s",
					"RANGE    " .. w.range,
					"MAGAZINE    " .. w.capacity,
					"RELOAD    " .. w.reload .. " s",
				}
			do
				label(ctx, panel, line, 0.07, 0.035 + (i - 1) * 0.16, 0.86, 0.12, if i == 1 then gold else white, 17)
			end
		end
		if trial and node == 0 then
			caption(ctx, box(body, "Choose", x, y + 0.84 * h, width, 0.16 * h, picker, true), "CHANGE WEAPON", gold)
		end
		if node > 0 then
			local nodes = flat(
				body,
				"AttachmentNodes",
				if portrait then 0.02 else 0.222,
				if portrait then 0.035 else y,
				if portrait then 0.96 else 0.535,
				if portrait then 0.075 else 0.112
			)
			for i, name in arc.nodes do
				local step = 1 / #arc.nodes
				local b = box(nodes, "Node" .. i, (i - 1) * step, 0, step - 0.008, 1, function()
					node = i
					previous = code
					draw()
				end, node == i)
				label(ctx, b, name, 0.04, 0.09, 0.92, 0.42, white, 14, true)
				local choice = arc.choice(code, i)
				label(
					ctx,
					b,
					if choice == 0 then "FACTORY" else arc.label(code, i),
					0.04,
					0.55,
					0.92,
					0.33,
					if choice == 0 then muted else gold,
					12,
					true
				)
			end
		end
		local tray = flat(
			body,
			"Equipment",
			if small then 0.017 else 0.153,
			if portrait then 0.79 else 0.70,
			if small then 0.966 else 0.694,
			if portrait then 0.2 else 0.27
		)
		local function inspect(id: string)
			if root:FindFirstChild("Inspect") then
				root.Inspect:Destroy()
			end
			ctx.actions.selectWeapon(id)
			local sheet, content = modal(ctx, root, "Inspect", 0.08, 620)
			local item = data.Weapon(id)
			local view = weapon.New(content, scale(0.68, 0.62))
			view.frame.Position = scale(0.29, 0.11)
			view.setWeapon(id, code)
			view.setLow(ctx.lowGraphics)
			local tickConn = RunService.RenderStepped:Connect(function(dt: number)
				view.tick(dt)
			end)
			sheet.Destroying:Connect(function()
				tickConn:Disconnect()
			end)
			label(
				ctx,
				content,
				string.upper(item.name) .. "   //   3D GUNSMITH INSPECTION",
				0.29,
				0.02,
				0.68,
				0.075,
				gold,
				18
			)
			-- Left vertical attachment slot stack, driven by ArcBuild so the
			-- sheet can never disagree with the sockets the build uses.
			local slotNames = arc.nodes
			local activeSlot: string? = "OPTIC"
			local perkCard = box(content, "PerkSummary", 0.61, 0.75, 0.36, 0.13)
			local perkTitle = label(ctx, perkCard, "OPTIC", 0.05, 0.1, 0.9, 0.32, gold, 14)
			local perkBody = label(ctx, perkCard, "", 0.05, 0.44, 0.9, 0.46, muted, 12)
			perkBody.TextWrapped = true
			local statBox = box(content, "InspectStats", 0.29, 0.75, 0.3, 0.21)
			if id == "ar_01" then
				meters(ctx, statBox, code, previous)
			else
				local kit = catalog.get(id)
				for i, line in
					{
						"DAMAGE    " .. kit.damage,
						"MAGAZINE    " .. kit.capacity,
						"INTERVAL    " .. kit.interval .. " s",
						"RANGE    " .. kit.range,
					}
				do
					label(
						ctx,
						statBox,
						line,
						0.07,
						0.06 + (i - 1) * 0.22,
						0.86,
						0.16,
						if i == 1 then gold else white,
						14
					)
				end
			end
			local slotButtons: { [string]: TextButton } = {}
			local function selectSlot(slotName: string)
				activeSlot = slotName
				view.focusSlot(slotName)
				local slotIndex = table.find(arc.nodes, slotName) or 1
				local option = arc.option(slotIndex, arc.choice(code, slotIndex))
				perkTitle.Text = slotName
				perkBody.Text = if option then option.name .. " // " .. option.detail else ""
				for name, btn in slotButtons do
					local chosen = name == slotName
					local stroke = btn:FindFirstChildOfClass("UIStroke")
					if stroke then
						stroke.Color = if chosen then rgb(gold) else rgb("596974")
						stroke.Transparency = if chosen then 0 else 0.36
					end
					btn.BackgroundColor3 = if chosen then Color3.fromRGB(58, 43, 24) else slateGlass
				end
			end
			label(ctx, content, "ATTACHMENTS", 0.025, 0.02, 0.24, 0.075, white, 16)
			for i, slotName in slotNames do
				local y0 = 0.11 + (i - 1) * 0.115
				local btn = box(content, "Slot_" .. slotName, 0.025, y0, 0.24, 0.098, function()
					selectSlot(slotName)
				end, slotName == activeSlot)
				label(ctx, btn, slotName, 0.07, 0.18, 0.86, 0.64, white, 14)
				slotButtons[slotName] = btn
			end
			selectSlot("OPTIC")
			label(ctx, content, "DRAG TO ROTATE", 0.61, 0.9, 0.16, 0.07, muted, 12)
			for i, name in { "-", "+" } do
				caption(
					ctx,
					box(content, "Zoom" .. i, 0.77 + (i - 1) * 0.055, 0.9, 0.048, 0.07, function()
						view.setZoom(if i == 1 then 40 else -40)
					end),
					name
				)
			end
			caption(
				ctx,
				box(content, "Close", 0.885, 0.9, 0.085, 0.07, function()
					sheet:Destroy()
					if gui.SelectedObject then
						focus(root, "Customize")
					end
				end, false, true),
				"BACK",
				"131921"
			)
			if gui.SelectedObject then
				focus(sheet, "Close")
			end
		end
		-- Compact LOADOUT keeps the two live kits and drops planned FRAG/SMOKE/PERKS
		-- tiles so the tray is not a dense five-card strip at 873x484.
		local compactTray = small or ctx.layout.height < 540
		local primary = box(tray, "Primary", 0, 0, if compactTray then 0.58 else 0.264, 1, nil, true)
		label(ctx, primary, "PRIMARY  /  " .. primaryInfo.name, 0.06, 0.035, 0.89, 0.2, white, 15)
		local function thumbnail(b: Instance, id: string, height: number)
			local v = weapon.New(b, scale(0.94, height))
			v.frame.Position = scale(0.03, 0.24)
			v.frame.BackgroundTransparency = 1
			v.setWeapon(id, code)
			v.setLow(true)
			v.rotate(28, 12)
			v.setZoom(-165)
		end
		-- Kits with an authored procedural shell can open the 3D inspection;
		-- the rest stay on the picker rather than showing a wrong silhouette.
		local previewable: { [string]: boolean } = {
			ar_01 = true,
			sr_01 = true,
			sr_02 = true,
			side_01 = true,
			side_02 = true,
		}
		if previewable[preset.Gun] then
			thumbnail(primary, preset.Gun, if preset.Gun == "ar_01" then 0.4 else 0.5)
		else
			label(ctx, primary, primaryInfo.kind, 0.06, 0.3, 0.89, 0.23, gold, 14)
		end
		local inspectPrimary = box(primary, "InspectPrimary", 0, 0, 1, 0.63, function()
			if previewable[preset.Gun] then
				inspect(preset.Gun)
			else
				picker()
			end
		end)
		inspectPrimary.BackgroundTransparency = 1
		inspectPrimary:FindFirstChildOfClass("UIStroke").Enabled = false
		caption(
			ctx,
			box(primary, "Customize", 0, 0.65, 1, 0.35, function()
				if preset.Gun ~= "ar_01" then
					picker()
					return
				end
				node = if node == 0 then 1 else 0
				previous = code
				draw()
				if restore or gui.SelectedObject then
					focus(root, if node == 0 then "Customize" else "Node1")
				end
			end, false, true),
			if preset.Gun ~= "ar_01" then "CHANGE" elseif node == 0 then "GUNSMITH" else "DONE",
			"151A21"
		)
		local side = box(
			tray,
			"Secondary",
			if compactTray then 0.60 else 0.275,
			0,
			if compactTray then 0.40 else 0.205,
			1,
			function()
				if trial then
					picker()
				else
					inspect("side_01")
				end
			end
		)
		label(ctx, side, "SECONDARY", 0.06, 0.035, 0.89, 0.2, muted, 14)
		if preset.Secondary == "side_01" then
			thumbnail(side, "side_01", 0.5)
		end
		label(
			ctx,
			side,
			if trial then catalog.get(preset.Secondary).name else "SPARK / PREVIEW",
			0.06,
			0.76,
			0.88,
			0.19,
			white,
			14
		)
		if not compactTray then
			for i, name in { "FRAG", "SMOKE" } do
				local b = box(tray, name, 0.491 + (i - 1) * 0.134, 0, 0.123, 1)
				label(
					ctx,
					b,
					if game:GetService("RunService"):IsStudio() then "EQUIPPED" else "PLANNED",
					0.08,
					0.035,
					0.84,
					0.2,
					muted,
					14,
					true
				)
				local shell = flat(b, "Canister", 0.35, 0.35, 0.3, 0.34, if i == 1 then "8B9067" else "788998")
				ui.Corner(shell, if i == 1 then 18 else 4)
				flat(b, "Cap", 0.41, 0.28, 0.18, 0.07, "BEC7CA")
				flat(shell, "Band", 0, 0.28, 1, 0.13, if i == 1 then gold else "C7DEEA")
				label(ctx, b, name, 0.07, 0.76, 0.86, 0.19, white, 14, true)
			end
			local perks = box(tray, "Perks", 0.76, 0, 0.24, 1)
			label(ctx, perks, "PERKS", 0.06, 0.035, 0.85, 0.2, muted, 14)
			local perkNames = require(game.ReplicatedStorage.shared.FieldKit).perks
			for i, tint in { "B67660", "93AC83", "7DABCA" } do
				local badge = box(perks, "Slot" .. i, 0.065 + 0.3 * (i - 1), 0.29, 0.265, 0.41)
				caption(
					ctx,
					badge,
					if game:GetService("RunService"):IsStudio() then string.sub(perkNames[i], 1, 1) else "-",
					tint
				)
			end
			label(
				ctx,
				perks,
				if game:GetService("RunService"):IsStudio() then table.concat(perkNames, " / ") else "LOCKED",
				0.06,
				0.76,
				0.88,
				0.19,
				muted,
				13
			)
		end
		if restore then
			focus(root, key)
		end
	end
	draw()
end

local function portraitCard(ctx: any, tile: Instance, op: any)
	local view = Instance.new("ViewportFrame")
	view.Size = scale(1, 0.74)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(228, 232, 236)
	view.LightColor = Color3.fromRGB(255, 250, 244)
	view.LightDirection = Vector3.new(-0.45, -0.35, -1)
	local camera = Instance.new("Camera")
	-- Pull back so ZERO reads as a figure, not a cropped helmet, on narrow tiles.
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(Vector3.new(0.28, 4.55, 5.15), Vector3.new(0, 4.35, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	local folder = Instance.new("Folder")
	folder.Parent = view
	local draw = require(script.Parent.ZeroPreview)(folder, CFrame.identity, op.id, true)
		or require(script.Parent.HumanZeroPreview)(folder, CFrame.identity, op.id, true, true)
	if draw then
		draw(true, 0, false)
		view.Parent = tile
	else
		view:Destroy()
		label(ctx, tile, op.collection, 0.04, 0.1, 0.92, 0.5, muted, 14, true)
	end
end
function Armory.operators(ctx: any, parent: Instance)
	local narrow = ctx.layout.width < ctx.layout.height
	local hostH = if parent:IsA("GuiObject") and (parent :: GuiObject).AbsoluteSize.Y > 8
		then (parent :: GuiObject).AbsoluteSize.Y
		else ctx.layout.height
	local short = hostH < 240
	local _, body =
		page(ctx, parent, "OperatorsFrame", "OperatorsBody", "Operators", "Cosmetic roster. No passive bonuses.")
	local compactRoster = short and not narrow
	local panel = flat(
		body,
		"Roster",
		0.018,
		if narrow then 0.48 elseif short then 0.0 elseif ctx.layout.height < 540 then 0.02 else 0.07,
		if narrow then 0.964 else 0.395,
		if narrow then 0.51 elseif short then 1.0 else 0.91
	)
	local chosen = ctx.profile().operator
	local initialOperator = data.Operator(chosen)
	local starterTab = if initialOperator then initialOperator.starter else true
	local scrollY = 0
	local function render()
		local old = gui.SelectedObject
		local key = if old and old:IsDescendantOf(panel) then old.Name else nil
		panel:ClearAllChildren()
		for i, title in { "STARTERS", "EARNED" } do
			local isStarter = i == 1
			local activeTab = starterTab == isStarter
			local tab = box(panel, "Group" .. i, (i - 1) * 0.51, 0, 0.49, if compactRoster then 0.20 else 0.1, function()
				if starterTab == isStarter then
					return
				end
				starterTab = isStarter
				scrollY = 0
				-- Inspect the first contender in the chosen group, without equipping.
				local first = data.OperatorRoster(starterTab)[1]
				if first then
					chosen = first.id
				end
				render()
			end, activeTab)
			tab.BackgroundTransparency = if activeTab then 0.18 else 0.46
			local text = caption(ctx, tab, title, if activeTab then gold else white)
			text.TextSize = math.max(13, text.TextSize)
		end
		local roster = data.OperatorRoster(starterTab)
		local grid = Instance.new("ScrollingFrame")
		grid.Name = "OperatorGrid"
		grid.BackgroundTransparency = 1
		grid.BorderSizePixel = 0
		grid.Position = UDim2.fromScale(0, if compactRoster then 0.24 else 0.13)
		grid.Size = UDim2.fromScale(1, if compactRoster then 0.458 elseif short then 0.50 else 0.56)
		grid.ScrollBarThickness = 3
		grid.ScrollBarImageColor3 = rgb(MenuTheme.Color.Line)
		grid.ScrollingDirection = Enum.ScrollingDirection.Y
		grid.ClipsDescendants = true
		grid.Parent = panel
		local cols = if starterTab or narrow then 2 else 3
		local height = if compactRoster then math.max(44, math.floor(hostH * 0.458) - 2)
			elseif short then math.max(44, math.floor(hostH * 0.23))
			else math.clamp(math.floor(hostH * 0.21), 76, 144)
		local rows = math.ceil(#roster / cols)
		grid.CanvasSize = UDim2.fromOffset(0, math.max(0, rows * (height + 8) - 8))
		local layout = ui.Grid(grid, UDim2.new(1 / cols, -8, 0, height), 8)
		layout.FillDirectionMaxCells = cols
		for i, op in roster do
			local owned = ctx.profile().owned[op.id] == true
			local active = op.id == chosen
			local tile = box(grid, "Op_" .. op.id, 0, 0, 1, 1, function()
				scrollY = grid.CanvasPosition.Y
				chosen = op.id
				render()
			end, active)
			tile.LayoutOrder = i
			portraitCard(ctx, tile, op)
			if not owned then
				local lock = flat(tile, "Lock", 0.79, 0.138, 0.13, 0.12, "B0BCC3")
				ui.Corner(lock, 2)
				local shackle = flat(lock, "Loop", 0.2, -0.5, 0.6, 0.71)
				ui.Corner(shackle, 6)
				ui.Stroke(shackle, "B0BCC3", 0, 1)
			end
			local name = label(
				ctx, tile, op.name, 0.015, 0.744, 0.97, 0.245,
				if active then gold elseif owned then white else muted,
				if compactRoster then 13 else 16, true
			)
			if compactRoster and #op.name > 8 then
				name.Text = string.gsub(op.name, "PROTOCOL%-09", "P-09")
			end
		end
		grid.CanvasPosition = Vector2.new(0, scrollY)
		local op = data.Operator(chosen)
		if op then
			local owned = ctx.profile().owned[chosen] == true
			-- DEV_ONLY. Inspect a locked rig without going through the equip action.
			local inspectEcho = not owned
				and chosen == "op_echo"
				and RunService:IsStudio()
				and workspace:GetAttribute("VFInspectEcho") == true
				and script.Parent:FindFirstChild("EchoLocal") ~= nil
			local stage = if inspectEcho then workspace:FindFirstChild("VF_LobbyStage") else nil
			ctx.actions.preview(chosen)
			local bio = box(
				panel,
				"Bio",
				0,
				if compactRoster then 0.74 elseif short then 0.61 else 0.73,
				1,
				if compactRoster then 0.26 elseif short then 0.39 else 0.27
			)
			if compactRoster then
				label(ctx, bio, if op.id == "op_protocol09" then "P-09" else op.name, 0.02, 0.08, 0.39, 0.84, white, 15, true)
			else
				label(
					ctx,
					bio,
					op.name .. "   //   " .. string.upper(op.collection),
					0.04,
					0.04,
					0.92,
					0.245,
					white,
					18
				)
				label(
					ctx,
					bio,
					if inspectEcho then "STUDIO   /   MATERIALS PENDING" else string.upper(op.availability),
					0.04,
					0.295,
					0.92,
					0.235,
					muted,
					14
				)
			end
			local equipped = chosen == ctx.profile().operator
			local canEquip = owned and not equipped
			local function toggleWalk()
				if stage and stage:GetAttribute("EchoStatus") == "geometry" then
					stage:SetAttribute("EchoWalk", not stage:GetAttribute("EchoWalk"))
				end
			end
			local equip = box(
				bio,
				"Equip",
				0.03,
				0.58,
				0.94,
				0.36,
				if canEquip
					then function()
						ctx.actions.selectOperator(chosen)
					end
					elseif stage then toggleWalk
					else nil,
				false,
				owned
			)
			if compactRoster then
				equip.Size = UDim2.fromScale(0.57, 0.96)
				equip.Position = UDim2.fromScale(0.426, 0.02)
			elseif short then
				equip.Size = UDim2.new(0.94, 0, 0, 28)
				equip.Position = UDim2.new(0.03, 0, 1, -30)
			end
			local actionLabel = caption(
				ctx,
				equip,
				if equipped then "EQUIPPED" elseif owned then (if compactRoster then "EQUIP" else "EQUIP OPERATOR") else "LOCKED",
				if owned then "14181D" elseif stage then gold else muted
			)
			if stage then
				local function refresh()
					local status = stage:GetAttribute("EchoStatus")
					equip.Interactable = status == "geometry"
					actionLabel.Text = if status == "loading"
						then "LOADING"
						elseif status ~= "geometry" then "UNAVAILABLE"
						elseif stage:GetAttribute("EchoWalk") then "VIEW IDLE"
						else "VIEW WALK"
				end
				local statusChanged = stage:GetAttributeChangedSignal("EchoStatus"):Connect(refresh)
				local walkChanged = stage:GetAttributeChangedSignal("EchoWalk"):Connect(refresh)
				equip.Destroying:Once(function()
					statusChanged:Disconnect()
					walkChanged:Disconnect()
				end)
				refresh()
			end
		end
		if key then
			focus(panel, key)
		end
	end
	render()
	local area =
		flat(body, "Turntable", if narrow then 0 else 0.45, 0, if narrow then 1 else 0.55, if narrow then 0.46 else 1)
	if compactRoster then
		caption(ctx, box(area, "Back", 0.64, 0, 0.32, 0.2, ctx.actions.back), "BACK")
	end
	area.Active = true
	local input = game:GetService("UserInputService")
	local pointer: InputObject? = nil
	local last = 0
	area.InputBegan:Connect(function(event)
		if
			event.UserInputType == Enum.UserInputType.MouseButton1
			or event.UserInputType == Enum.UserInputType.Touch
		then
			pointer = event
			last = event.Position.X
		end
	end)
	local move = input.InputChanged:Connect(function(event)
		if
			pointer
			and (
				event == pointer
				or (
					pointer.UserInputType == Enum.UserInputType.MouseButton1
					and event.UserInputType == Enum.UserInputType.MouseMovement
				)
			)
		then
			ctx.actions.turn((event.Position.X - last) * math.pi * 2 / math.max(1, area.AbsoluteSize.X))
			last = event.Position.X
		end
	end)
	local stop = input.InputEnded:Connect(function(event)
		if event == pointer or event.UserInputType == Enum.UserInputType.MouseButton1 then
			pointer = nil
		end
	end)
	area.Destroying:Connect(function()
		move:Disconnect()
		stop:Disconnect()
	end)
	caption(
		ctx,
		box(area, "Rotate", if compactRoster then 0.64 else 0.28, if compactRoster then 0.78 else 0.91, if compactRoster then 0.32 else 0.44, if compactRoster then 0.22 else 0.085, function()
			ctx.actions.turn(math.pi / 4)
		end),
		if compactRoster then "ROTATE" else "DRAG  /  ROTATE",
		muted
	)
end
local maps = require(shared.MapRotationConfig)
local layout = require(shared.ArenaLayout)
local scenery = require(shared.ArenaScenery)
local harbor = require(shared.DeadHarbor)
function Armory.preview(parent: Instance, id: string, banner: boolean)
	local view = Instance.new("ViewportFrame")
	view.Name = "Vista_" .. id
	view.Size = if banner then scale(1, 1) else scale(0.96, 0.62)
	view.Position = if banner then scale(0, 0) else scale(0.02, 0.02)
	view.BackgroundTransparency = if banner then 1 else 0.65
	view.BackgroundColor3 = rgb("4B6173")
	view.BorderSizePixel = 0
	view.Ambient = rgb("B5C9E2")
	view.LightColor = rgb("FFF4D0")
	view.LightDirection = Vector3.new(-0.65, -0.85, -0.24)
	local cam = Instance.new("Camera")
	local wide = id == "DeadHarbor"
	local r = if wide then 1.33 elseif id == "BlackoutPier" then 0.78 else 1
	local y = if id == "TheGrid" then 23 elseif id == "Gridshift" then 0 else 12
	local eye = if banner then Vector3.new(41, 27, 78) else Vector3.new(93, 98, 130)
	cam.CFrame = CFrame.lookAt(eye * r, Vector3.new(0, y, -14) * r)
	cam.FieldOfView = if banner then 31 else 53
	if id == "BlackoutPier" then
		cam.CFrame =
			CFrame.lookAt(if banner then Vector3.new(-24, 25, 48) else Vector3.new(-39, 36, 64), Vector3.new(0, 17, -7))
		cam.FieldOfView = if banner then 29 else 44
	end
	cam.Parent = view
	view.CurrentCamera = cam
	scenery(id, layout, harbor, 0, view, Vector3.zero)
	view.Parent = parent
end
function Armory.mode()
	return if shared.Parent:GetAttribute("VFPvP")
		then shared.Parent:GetAttribute("VFMatchMode") or "TDM"
		else game.Players.LocalPlayer:GetAttribute("VFPlaylist") or "TDM"
end
function Armory.playlists(list: Instance, ctx: any)
	local row =
		ui.Frame(list, { size = UDim2.new(1, -6, 0, if ctx.layout.height < 570 then 126 else 148), transparency = 1 })
	local rotation = shared.Parent:GetAttribute("VFRotationMap") or "DeadHarbor"
	local modeIds = { "TDM", "RELAY", "DOMINATION", "KILL CONFIRMED", "SEARCH & DESTROY", "FREE FOR ALL" }
	for i, id in modeIds do
		-- Six modes must fit one row; 0.2 each was a 1.2-wide overflow.
		local x = (i - 1) / #modeIds + 0.003
		local selected = id == Armory.mode()
		local tile = box(row, id, x, 0, 1 / #modeIds - 0.006, 0.28, function()
			ctx.actions.playlist(id)
		end, selected, selected)
		label(
			ctx,
			tile,
			({ "TDM", "RELAY", "DOM", "KC", "S&D", "FFA" })[i],
			0,
			0,
			1,
			1,
			if selected then "171B21" else white,
			14,
			true
		)
	end
	for i, map in maps.List() do
		local picked = map.id == rotation
		local tile = box(row, map.id, (i - 1) * 0.2 + 0.005, 0.35, 0.184, 0.65, nil, picked)
		Armory.preview(tile, map.id, false)
		label(ctx, tile, string.upper(map.name), 0.03, 0.67, 0.94, 0.27, if picked then gold else white, 13, true)
	end
	return row
end
return Armory
