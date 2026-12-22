--!strict
local shared = game:GetService("ReplicatedStorage").shared
local data = require(shared.MenuData)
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
local gold, white, muted = "FFA52D", "F1F5F7", "AEC0CA"
local slateGlass = Color3.fromRGB(16, 19, 24)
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
	b.BackgroundTransparency = if solid then 0 else 0.32
	b.BorderSizePixel = 0
	b.Parent = parent
	if action then
		b.Text = ""
		ui.Bind(b, function()
			GameAudio.Play("RelayLink", { speed = 1.65, volume = 0.28 })
			action()
		end)
	end
	ui.Corner(b, 4)
	local border = ui.Stroke(b, if active or solid then gold else "596974", if active or solid then 0 else 0.36, 1)
	if action then
		local hoverInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		b.MouseEnter:Connect(function()
			GameAudio.Play("RelayLink", { speed = 2.0, volume = 0.14 })
			TweenService:Create(border, hoverInfo, { Color = rgb(gold), Transparency = 0 }):Play()
		end)
		b.MouseLeave:Connect(function()
			local restColor = if active or solid then rgb(gold) else rgb("596974")
			local restTrans = if active or solid then 0 else 0.36
			TweenService:Create(border, hoverInfo, { Color = restColor, Transparency = restTrans }):Play()
		end)
		b.SelectionGained:Connect(function()
			border.Color = rgb(white)
		end)
		b.SelectionLost:Connect(function()
			border.Color = rgb(if active or solid then gold else "596974")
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
local function label(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: string?,
	max: number?,
	center: boolean?
)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = rgb(color or white)
	t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	t.TextScaled = true
	t.TextXAlignment = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	t.Size = scale(w, h)
	t.Position = scale(x, y)
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = max or 16
	cap.Parent = t
	t.Parent = parent
	return t
end
local function caption(b: Instance, text: string, color: string?)
	label(b, text, 0.04, 0.1, 0.92, 0.8, color, 16, true)
end
local function focus(root: Instance, name: string)
	local target = root:FindFirstChild(name, true)
	if target and target:IsA("TextButton") then
		gui.SelectedObject = target
	end
end
local catalog = require(shared.TrialArsenal)
local trial = game:GetService("RunService"):IsStudio() and game.PlaceId == 0
local presets = {}
for i = 1, 5 do
	presets[i] = { Gun = "ar_01", Secondary = "side_01", Melee = "Knife", start = "Gun" }
end
local classes = { 0, 1, 3, 9, 0 }
local current = 1
local function meters(parent: Instance, code: number, previous: number, ctx: any)
	local stats = arc.stats(code).meters
	local old = arc.stats(previous).meters
	label(parent, "ARC-7   //   ASSAULT", 0.07, 0.035, 0.86, 0.12, white, 20)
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
		label(parent, title, 0.07, y, 0.62, 0.093, muted, 14)
		local num = label(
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
	local small = ctx.layout.width < 900
	local root = flat(parent, "LoadoutFrame", 0, 0, 1, 1)
	local node = 0
	local previous = classes[current]
	local function draw()
		local selected = gui.SelectedObject
		local restore = selected and selected:IsDescendantOf(root)
		local key = if selected then selected.Name else ""
		root:ClearAllChildren()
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
		local h = if portrait then 0.315 else 0.68 - y
		local left = box(root, "Classes", 0.016, y, if portrait then 0.465 else 0.19, h)
		label(
			left,
			if node == 0 then "LOADOUTS   //   SESSION" else "MODS   //   " .. arc.nodes[node],
			0.06,
			0.025,
			0.88,
			0.085,
			muted,
			14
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
				local b = box(list, "Class" .. i, 0, 0, 0.97, 0.17, function()
					previous = classes[current]
					current = i
					if trial then
						preset = presets[i]
						sync()
					end
					draw()
				end, i == current)
				b.LayoutOrder = i
				if i == current then
					flat(b, "Accent", 0, 0.1, 0.016, 0.8, gold)
				end
				label(
					b,
					string.format("LOADOUT  %02d", i),
					0.07,
					0.08,
					0.88,
					if small then 0.84 else 0.49,
					if i == current then gold else white,
					17
				)
				if not small then
					label(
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
			for i, name in { "STANDARD", arc.names[node] .. "  /  I", arc.names[node] .. "  /  II" } do
				local b = box(list, "Option" .. i, 0, 0, 0.97, 0.25, function()
					previous = code
					classes[current] = arc.swap(code, node, i - 1)
					draw()
				end, arc.choice(code, node) == i - 1)
				b.LayoutOrder = i
				label(b, name, 0.07, 0.07, 0.86, 0.45, white, 16)
				local diff = arc.stats(arc.swap(code, node, i - 1)).meters
				local now = arc.stats(code).meters
				label(
					b,
					if arc.choice(code, node) == i - 1
						then "EQUIPPED"
						else string.format(
							"RATE %+d   ACC %+d   CTRL %+d",
							diff[2] - now[2],
							diff[3] - now[3],
							diff[4] - now[4]
						),
					0.07,
					0.55,
					0.87,
					0.33,
					gold,
					12
				)
			end
		end
		local function picker()
			local sheet = box(root, "Trials", 0.01, 0.01, 0.98, 0.98)
			sheet.Active = true
			sheet.BackgroundTransparency = 0.015
			sheet.ZIndex = 5
			sheet.SelectionGroup = true
			label(sheet, "LOCAL TRIALS    /    SELECT STARTING WEAPON", 0.035, 0.015, 0.91, 0.085, gold, 18)
			for i, id in catalog.order do
				local w = catalog.get(id)
				local b = box(
					sheet,
					id,
					0.03 + ((i - 1) % 3) * 0.316,
					0.12 + math.floor((i - 1) / 3) * 0.173,
					0.30,
					0.153,
					function()
						preset.Gun, preset.Secondary, preset.Melee, preset.start =
							catalog.select(id, preset.Gun, preset.Secondary, preset.Melee)
						sync()
						node = 0
						draw()
						if gui.SelectedObject or restore then
							focus(root, "Choose")
						end
					end,
					preset[preset.start] == id
				)
				label(b, w.kind .. "   /   " .. w.name, 0.05, 0.1, 0.9, 0.41, white, 17)
				label(
					b,
					("%d DMG    %d MAG    %.2fs"):format(w.damage, w.capacity, w.interval)
						.. (if w.quiet then "   QUIET" else ""),
					0.05,
					0.55,
					0.9,
					0.29,
					muted,
					13
				)
			end
			caption(
				box(sheet, "Close", 0.662, 0.812, 0.3, 0.153, function()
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
		local x, width = if portrait then 0.51 else 0.774, if portrait then 0.47 else 0.21
		local panel = box(root, "Stats", x, y, width, h * (if trial and node == 0 then 0.81 else 0.92))
		if node > 0 or preset[preset.start] == "ar_01" then
			meters(panel, code, previous, ctx)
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
				label(panel, line, 0.07, 0.035 + (i - 1) * 0.16, 0.86, 0.12, if i == 1 then gold else white, 17)
			end
		end
		if trial and node == 0 then
			caption(
				box(root, "Choose", x, y + 0.84 * h, width, 0.16 * h, picker, true),
				"TRIALS   /   " .. catalog.get(preset[preset.start]).name,
				gold
			)
		end
		if node > 0 then
			local nodes = flat(
				root,
				"AttachmentNodes",
				if portrait then 0.02 else 0.222,
				if portrait then 0.035 else y,
				if portrait then 0.96 else 0.535,
				if portrait then 0.075 else 0.14
			)
			for i, name in arc.nodes do
				local b = box(nodes, "Node" .. i, (i - 1) * 0.201, 0, 0.19, 1, function()
					node = i
					previous = code
					draw()
				end, node == i)
				label(b, name, 0.04, 0.09, 0.92, 0.42, white, 14, true)
				local choice = arc.choice(code, i)
				label(
					b,
					if choice == 0 then "STOCK" else arc.names[i] .. (if choice == 1 then " I" else " II"),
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
			root,
			"Equipment",
			if small then 0.017 else 0.153,
			if portrait then 0.79 else 0.728,
			if small then 0.966 else 0.694,
			if portrait then 0.2 else 0.25
		)
		local function inspect(id: string)
			if root:FindFirstChild("Inspect") then
				root.Inspect:Destroy()
			end
			ctx.actions.selectWeapon(id)
			local sheet = box(root, "Inspect", 0.01, 0.01, 0.98, 0.98)
			sheet.Active = true
			sheet.BackgroundTransparency = 0.08
			local item = data.Weapon(id)
			local view = weapon.New(sheet, scale(0.68, 0.62))
			view.frame.Position = scale(0.29, 0.11)
			view.setWeapon(id)
			view.setLow(ctx.lowGraphics)
			local tickConn = RunService.RenderStepped:Connect(function(dt: number)
				view.tick(dt)
			end)
			sheet.Destroying:Connect(function()
				tickConn:Disconnect()
			end)
			label(sheet, string.upper(item.name) .. "   //   3D GUNSMITH INSPECTION", 0.29, 0.02, 0.68, 0.075, gold, 18)
			-- Left vertical attachment slot stack.
			local slotNames = { "OPTIC", "MUZZLE", "BARREL", "UNDERBARREL", "MAGAZINE", "STOCK" }
			local slotPerks: { [string]: string } = {
				OPTIC = "REFLEX SIGHT // Clean 1.25x picture, faster target acquisition",
				MUZZLE = "COMPENSATOR // Reduced vertical climb, tighter follow-up shots",
				BARREL = "TAC BARREL // Extended effective range and bullet velocity",
				UNDERBARREL = "ANGLED GRIP // Improved recoil control and ADS stability",
				MAGAZINE = "EXTENDED MAG // +6 rounds capacity, balanced reload speed",
				STOCK = "SKELETON STOCK // Faster ADS strafe and sprint-to-fire mobility",
			}
			local activeSlot: string? = "OPTIC"
			local perkCard = box(sheet, "PerkSummary", 0.61, 0.75, 0.36, 0.13)
			local perkTitle = label(perkCard, "OPTIC", 0.05, 0.1, 0.9, 0.32, gold, 14)
			local perkBody = label(perkCard, slotPerks.OPTIC, 0.05, 0.44, 0.9, 0.46, muted, 12)
			perkBody.TextWrapped = true
			local statBox = box(sheet, "InspectStats", 0.29, 0.75, 0.3, 0.21)
			meters(statBox, code, previous, ctx)
			local slotButtons: { [string]: TextButton } = {}
			local function selectSlot(slotName: string)
				activeSlot = slotName
				view.focusSlot(slotName)
				perkTitle.Text = slotName
				perkBody.Text = slotPerks[slotName] or ""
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
			label(sheet, "ATTACHMENTS", 0.025, 0.02, 0.24, 0.075, white, 16)
			for i, slotName in slotNames do
				local y0 = 0.11 + (i - 1) * 0.115
				local btn = box(sheet, "Slot_" .. slotName, 0.025, y0, 0.24, 0.098, function()
					selectSlot(slotName)
				end, slotName == activeSlot)
				label(btn, slotName, 0.07, 0.18, 0.86, 0.64, white, 14)
				slotButtons[slotName] = btn
			end
			selectSlot("OPTIC")
			label(sheet, "DRAG TO ROTATE", 0.61, 0.9, 0.16, 0.07, muted, 12)
			for i, name in { "-", "+" } do
				caption(
					box(sheet, "Zoom" .. i, 0.77 + (i - 1) * 0.055, 0.9, 0.048, 0.07, function()
						view.setZoom(if i == 1 then 40 else -40)
					end),
					name
				)
			end
			caption(
				box(sheet, "Close", 0.885, 0.9, 0.085, 0.07, function()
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
		local primary = box(tray, "Primary", 0, 0, 0.264, 1, nil, true)
		label(primary, "PRIMARY  /  " .. primaryInfo.name, 0.06, 0.035, 0.89, 0.2, white, 15)
		local function thumbnail(b: Instance, id: string, height: number)
			local v = weapon.New(b, scale(0.94, height))
			v.frame.Position = scale(0.03, 0.24)
			v.frame.BackgroundTransparency = 1
			v.setWeapon(id)
			v.setLow(true)
			v.rotate(28, 12)
			v.setZoom(-165)
		end
		if preset.Gun == "ar_01" then
			thumbnail(primary, "ar_01", 0.4)
		else
			label(primary, primaryInfo.kind, 0.06, 0.3, 0.89, 0.23, gold, 14)
		end
		local inspectPrimary = box(primary, "InspectPrimary", 0, 0, 1, 0.63, function()
			if preset.Gun == "ar_01" then
				inspect("ar_01")
			else
				picker()
			end
		end)
		inspectPrimary.BackgroundTransparency = 1
		inspectPrimary:FindFirstChildOfClass("UIStroke").Enabled = false
		caption(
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
			if preset.Gun ~= "ar_01" then "CHANGE" elseif node == 0 then "CUSTOMIZE" else "DONE",
			"151A21"
		)
		local side = box(tray, "Secondary", 0.275, 0, 0.205, 1, function()
			if trial then
				picker()
			else
				inspect("side_01")
			end
		end)
		label(side, "SECONDARY", 0.06, 0.035, 0.89, 0.2, muted, 14)
		if preset.Secondary == "side_01" then
			thumbnail(side, "side_01", 0.5)
		end
		label(
			side,
			if trial then catalog.get(preset.Secondary).name else "SPARK / PREVIEW",
			0.06,
			0.76,
			0.88,
			0.19,
			white,
			14
		)
		for i, name in { "FRAG", "SMOKE" } do
			local b = box(tray, name, 0.491 + (i - 1) * 0.134, 0, 0.123, 1)
			label(b, if i == 1 then "LETHAL" else "TACTICAL", 0.08, 0.035, 0.84, 0.2, muted, 14, true)
			local shell = flat(b, "Canister", 0.35, 0.35, 0.3, 0.34, if i == 1 then "8B9067" else "788998")
			ui.Corner(shell, if i == 1 then 18 else 4)
			flat(b, "Cap", 0.41, 0.28, 0.18, 0.07, "BEC7CA")
			flat(shell, "Band", 0, 0.28, 1, 0.13, if i == 1 then gold else "C7DEEA")
			label(b, name, 0.07, 0.76, 0.86, 0.19, white, 14, true)
		end
		local perks = box(tray, "Perks", 0.76, 0, 0.24, 1)
		label(perks, "PERKS", 0.06, 0.035, 0.85, 0.2, muted, 14)
		for i, tint in { "B67660", "93AC83", "7DABCA" } do
			local badge = box(perks, "Slot" .. i, 0.065 + 0.3 * (i - 1), 0.29, 0.265, 0.41)
			caption(badge, "◇", tint)
		end
		label(perks, "LOCKED", 0.06, 0.76, 0.88, 0.19, muted, 13)
		if restore then
			focus(root, key)
		end
	end
	draw()
end

local function portraitCard(tile: Instance, op: any)
	local view = Instance.new("ViewportFrame")
	view.Size = scale(1, 0.72)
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
	local draw = require(script.Parent.ZeroPreview)(folder, CFrame.identity, op.id, true)
	if draw then
		draw(true, 0, false)
		view.Parent = tile
	else
		view:Destroy()
		label(tile, op.collection, 0.04, 0.1, 0.92, 0.5, muted, 14, true)
	end
end
local roles = { "ASSAULT", "RUNNER", "SCOUT", "SUPPORT", "DUELIST", "GUARD", "TECH", "RECON" }
function Armory.operators(ctx: any, parent: Instance)
	local narrow = ctx.layout.width < ctx.layout.height
	local root = flat(parent, "OperatorsFrame", 0, 0, 1, 1)
	local panel = flat(
		root,
		"Roster",
		0.018,
		if narrow then 0.48 elseif ctx.layout.height < 540 then 0.02 else 0.07,
		if narrow then 0.964 else 0.395,
		if narrow then 0.51 else 0.91
	)
	local chosen = ctx.profile().operator
	local faction = if chosen == "op_nova" then 2 else 1
	local function render()
		local old = gui.SelectedObject
		local key = if old and old:IsDescendantOf(panel) then old.Name else nil
		panel:ClearAllChildren()
		for i, title in { "ARC-7", "PHANTOM" } do
			caption(
				box(panel, "Faction" .. i, (i - 1) * 0.51, 0, 0.49, 0.09, function()
					faction = i
					chosen = if i == 1 then "op_zero" else "op_nova"
					render()
				end, faction == i),
				"FACTION  //  " .. title,
				if faction == i then gold else white
			)
		end
		local grid = flat(panel, "OperatorGrid", 0, 0.12, 1, 0.58)
		local layout = ui.Grid(grid, UDim2.new(1 / 3, -5, 0.5, -4), 6)
		layout.FillDirectionMaxCells = 3
		for i, op in data.Operators do
			if (i - 1) % 2 + 1 ~= faction then
				continue
			end
			local owned = ctx.profile().owned[op.id] == true
			local active = op.id == chosen
			local tile = box(grid, "Op_" .. op.id, 0, 0, 1, 1, function()
				chosen = op.id
				render()
			end, active)
			tile.LayoutOrder = i
			if owned then
				portraitCard(tile, op)
			else
				local lock = flat(tile, "Lock", 0.79, 0.155, 0.13, 0.175, "94A1A9")
				ui.Corner(lock, 2)
				local shackle = flat(lock, "Loop", 0.21, -0.44, 0.58, 0.68)
				ui.Corner(shackle, 6)
				ui.Stroke(shackle, "94A1A9", 0, 2)
				label(tile, string.upper(op.collection), 0.06, 0.45, 0.88, 0.18, muted, 12, true)
			end
			label(tile, op.name, 0.06, 0.705, 0.88, 0.265, if active then gold elseif owned then white else muted, 16)
			local role = flat(tile, "Role", 0.03, 0.035, 0.34, 0.16, "1D262E")
			label(role, roles[i], 0.04, 0.03, 0.92, 0.94, if owned then gold else muted, 11, true)
		end
		local op = data.Operator(chosen)
		if op then
			local owned = ctx.profile().owned[chosen] == true
			ctx.actions.preview(if owned then chosen else ctx.profile().operator)
			local bio = box(panel, "Bio", 0, 0.73, 1, 0.27)
			label(bio, op.name .. "   //   " .. string.upper(op.collection), 0.04, 0.04, 0.92, 0.245, white, 18)
			label(
				bio,
				if owned
					then "DEFAULT SKIN    /    COSMETIC ONLY    /    NO PASSIVE"
					else "LOCKED   /   " .. string.upper(op.availability) .. "   /   PREVIEW UNAVAILABLE",
				0.04,
				0.295,
				0.92,
				0.235,
				muted,
				14
			)
			local equipped = chosen == ctx.profile().operator
			local canEquip = owned and not equipped
			caption(
				box(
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
						else nil,
					false,
					owned
				),
				if equipped then "EQUIPPED" elseif owned then "EQUIP OPERATOR" else "LOCKED",
				if owned then "14181D" else muted
			)
		end
		if key then
			focus(panel, key)
		end
	end
	render()
	local area =
		flat(root, "Turntable", if narrow then 0 else 0.45, 0, if narrow then 1 else 0.55, if narrow then 0.46 else 1)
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
		box(area, "Rotate", 0.28, 0.92, 0.44, 0.075, function()
			ctx.actions.turn(math.pi / 4)
		end),
		"DRAG  /  ROTATE",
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
	for i, id in { "TDM", "RELAY", "DOMINATION", "KILL CONFIRMED", "SEARCH & DESTROY" } do
		local x = (i - 1) * 0.2 + 0.005
		local selected = id == Armory.mode()
		local tile = box(row, id, x, 0, 0.184, 0.28, function()
			ctx.actions.playlist(id)
		end, selected, selected)
		label(
			tile,
			({ "TDM", "RELAY", "DOM", "KC", "S&D" })[i],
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
		label(tile, string.upper(map.name), 0.03, 0.67, 0.94, 0.27, if picked then gold else white, 13, true)
	end
end
return Armory
