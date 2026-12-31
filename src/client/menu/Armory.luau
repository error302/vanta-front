--!strict
local shared = game:GetService("ReplicatedStorage").shared
local data = require(shared.MenuData)
local MenuTheme = require(shared.Config.MenuTheme)
local arc = require(shared.ArcBuild)
local ui = require(script.Parent.Components)
local weapon = require(script.Parent.WeaponPreview)
local AudioBus = require(script.Parent.AudioBus)
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local gui = game:GetService("GuiService")
local Art = require(script.Parent.Parent.HudArt)
local FieldKit = require(shared.FieldKit)
local Rewards = require(shared.RewardSelection)
local Utilities = require(shared.UtilityCatalog)
local MeleeProp = require(script.Parent.Parent.MeleeProp)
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
			AudioBus.Cue("confirm", "Interface")
			action()
		end)
	end
	local open = parent.Name == "TrialsContent"
		or (parent.Name == "InspectContent" and not solid)
		or parent.Name == "Roster"
		or name:sub(1, 3) == "Op_"
		or name == "Rotate"
		or name == "Bio"
		or parent.Name == "Equipment"
		or parent.Name == "Classes"
		or name == "Back"
		or (name == "Equip" and not solid)
	if open then
		b.BackgroundTransparency = 1
	end
	local rest = if solid or open then 1 elseif active then 0.75 else 0.92
	local border = ui.Stroke(b, if active or solid then gold else "829AA9", rest, 1)
	if active and not solid and not open then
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
			AudioBus.Cue("hover", "Interface")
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
	t.TextStrokeTransparency = 0.52
	t.TextScaled = false
	t.TextSize = fs(ctx, base or 14)
	t.TextXAlignment = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	t.Size = scale(w, h)
	t.Position = scale(x, y)
	t.Parent = parent
	return t
end
local function backIcon(button: TextButton)
	button.Text = "BACK"
	button.TextColor3 = rgb(white)
	ui.DecorateBack(button)
end
local function caption(ctx: any, b: Instance, text: string, color: string?)
	return label(ctx, b, text, 0.04, 0.1, 0.92, 0.8, color, 16, true)
end
local function focus(root: Instance, name: string)
	local target = root:FindFirstChild(name, true)
	if not target or not target:IsA("TextButton") then
		return
	end
	local screen = target:FindFirstAncestorOfClass("ScreenGui")
	if not screen or not screen.Enabled then
		return
	end
	local uis = game:GetService("UserInputService")
	if uis.PreferredInput ~= Enum.PreferredInput.Gamepad and not screen:GetAttribute("VFFocusRing") then
		return
	end
	task.defer(function()
		if not target:IsDescendantOf(screen) or not target.Selectable or not screen.Enabled then
			return
		end
		local parent: Instance? = target
		while parent and parent ~= screen do
			if parent:IsA("GuiObject") and (not parent.Visible or not parent.Interactable) then
				return
			end
			parent = parent.Parent
		end
		gui.SelectedObject = target
	end)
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
	header.Visible = not railLayout and bodyName ~= "LoadoutBody" and bodyName ~= "OperatorsBody"
	local top = if not header.Visible then 0 else headerHeight + (if compactPage then 8 else 16)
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
	local opener = gui.SelectedObject
	if opener and opener:IsDescendantOf(parent) then
		local previousName = opener.Name
		sheet.Destroying:Once(function()
			task.defer(function()
				if parent.Parent then
					focus(parent, previousName)
				end
			end)
		end)
	end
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
	if name ~= "Inspect" then
		ui.Stroke(sheet, "596974", 0.36, 1)
	end
	local content = flat(sheet, name .. "Content", 0, 0, 1, 1)
	content.Size = UDim2.new(1, 0, 0, canvas)
	return sheet, content
end
local catalog = require(shared.TrialArsenal)
local TrialSelection = require(shared.TrialSelection)
local trial = catalog.available(
	game:GetService("RunService"):IsStudio(),
	game.PlaceId,
	game.GameId,
	workspace:GetAttribute("VFStandardKitOnly") == true
)
local fieldKitAvailable = FieldKit.available(game:GetService("RunService"):IsStudio(), game.PlaceId, game.GameId)
local presets = {}
for i = 1, 5 do
	presets[i] = { Gun = "ar_01", Secondary = "side_01", Melee = "Knife", start = "Gun" }
end
local function selectionPreset(selection: any): any
	return {
		Gun = selection.primary,
		Secondary = selection.secondary,
		Melee = selection.melee,
		start = selection.start,
	}
end
-- Slot 1 is the live, server-persisted build. Starting from the saved code
-- keeps the first draw from overwriting it with the factory build.
local savedBuild = game.Players.LocalPlayer:GetAttribute("VFArcBuild")
local classes = { if arc.valid(savedBuild) then savedBuild else 0, 1, 3, 9, 0 }
local current = 1
local loadoutTab = "Gun"
local loadoutCategory = "AR"
local browserViewed: string? = nil
local loadoutRewards = false
local loadoutReward = 1
local loadoutView: { [string]: string } = {}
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
	-- Slot 1 mirrors the server-confirmed selection. Other slots stay session only.
	presets[1] = selectionPreset(ctx.trialSelection().confirmed)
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
	local defaultBodyHeight = body.Size.Y.Offset
	local bodyScroll = body.Parent :: ScrollingFrame
	local defaultCanvas = bodyScroll.CanvasSize
	local defaultScrolling = bodyScroll.ScrollingEnabled
	-- A server acknowledgment rebuilds this page. Preserve the selected
	-- lane for that refresh only, and reset when leaving the loadout.
	local browsing = parent:GetAttribute("VFLoadoutDetail") == true
	root.Destroying:Once(function()
		if ctx.state.destination ~= "loadout" and parent.Parent then
			parent:SetAttribute("VFLoadoutDetail", nil)
		end
	end)
	local previous = classes[current]
	local function draw()
		local selected = gui.SelectedObject
		local restore = selected and selected:IsDescendantOf(root)
		local key = if selected then selected.Name else ""
		local oldList = body:FindFirstChild("RewardList")
		local lastRewardScroll = if oldList and oldList:IsA("ScrollingFrame") then oldList.CanvasPosition.Y else 0
		local owner = game.Players.LocalPlayer
		local deployed = owner:GetAttribute("VFDeployReady") ~= nil
		local actor = owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
		local order = if deployed and actor
			then actor:GetAttribute("VFRewardSlots")
			else owner:GetAttribute("VFRewardSlots")
		local bySlot = Rewards.Indices(order)
		body:ClearAllChildren()
		local code = classes[current]
		local trialState = ctx.trialSelection()
		local phase = trialState.phase
		local status = TrialSelection.Status(trialState)
		local preset = selectionPreset(trialState.confirmed)
		if phase ~= "pending" then
			presets[current] = preset
		end
		local primaryInfo = catalog.get(preset.Gun)
		ctx.actions.build(code)
		local function picker()
			local sheet, content = modal(ctx, root, "Trials", 0.015, 494)
			body.Visible = false
			sheet.Destroying:Once(function()
				if body.Parent then
					body.Visible = true
				end
			end)
			sheet.SelectionGroup = true
			sheet.Size = scale(if portrait or compact then 0.98 else 0.40, 0.98)
			sheet.BackgroundTransparency = if portrait or compact then 0.12 else 0.48
			local stroke = sheet:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Enabled = false
			end
			label(ctx, content, "SESSION KIT", 0.055, 0.015, 0.61, 0.08, gold, 18)
			for i, id in catalog.order do
				local w = catalog.get(id)
				local b = box(
					content,
					id,
					0.04 + ((i - 1) % 2) * 0.465,
					0.11 + math.floor((i - 1) / 2) * 0.125,
					0.455,
					0.114,
					function()
						local chosen = selectionPreset(ctx.trialSelection().confirmed)
						chosen.Gun, chosen.Secondary, chosen.Melee, chosen.start =
							catalog.select(id, chosen.Gun, chosen.Secondary, chosen.Melee)
						ctx.actions.trial(chosen, catalog.get(id).name)
						sheet:Destroy()
						node = 0
						draw()
						if gui.SelectedObject or restore then
							focus(root, "Choose")
						end
					end,
					preset[preset.start] == id
				)
				local selectedItem = preset[preset.start] == id
				local name = label(
					ctx,
					b,
					w.name,
					0.04,
					0.02,
					0.93,
					0.48,
					if selectedItem then gold else white,
					if small then 16 else 21
				)
				name.TextTruncate = Enum.TextTruncate.AtEnd
				local detail = if w.kind == "MELEE" then "MELEE" else w.kind .. "   /   " .. w.capacity
				local kind = label(
					ctx,
					b,
					if selectedItem then "EQUIPPED" else detail,
					0.04,
					0.50,
					0.93,
					0.39,
					if selectedItem then gold else "BECFDD",
					13
				)
				kind.TextTruncate = Enum.TextTruncate.AtEnd
			end
			caption(
				ctx,
				box(content, "Close", 0.662, 0.016, 0.3, 0.08, function()
					local returnFocus = gui.SelectedObject ~= nil
					sheet:Destroy()
					if returnFocus then
						focus(root, "Choose")
					end
				end, false, true),
				"BACK",
				gold
			)
			if gui.SelectedObject then
				focus(sheet, preset[preset.start])
			end
		end
		local function inspect(id: string)
			if root:FindFirstChild("Inspect") then
				root.Inspect:Destroy()
			end
			ctx.actions.selectWeapon(id)
			local sheet, content =
				modal(ctx, root, "Inspect", 0.08, if portrait then 500 elseif compact then 375 else 435)
			body.Visible = false
			sheet.Destroying:Once(function()
				if body.Parent then
					body.Visible = true
				end
			end)
			local item = data.Weapon(id) or catalog.get(id)
			local view = weapon.New(content, scale(0.68, 0.62))
			view.frame.Position = scale(0.29, 0.11)
			view.setWeapon(id, code)
			view.setLow(ctx.lowGraphics)
			view.frame.BackgroundTransparency = 1
			local tickConn = RunService.RenderStepped:Connect(function(dt: number)
				view.tick(dt)
			end)
			sheet.Destroying:Connect(function()
				tickConn:Disconnect()
			end)
			label(ctx, content, string.upper(item.name), 0.29, 0.02, if portrait then 0.38 else 0.52, 0.075, gold, 18)
			-- Left vertical attachment slot stack, driven by ArcBuild so the
			-- sheet can never disagree with the sockets the build uses.
			local slotNames = if id == "ar_01" then arc.nodes else {}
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
			local function selectSlot(slotName: string, overview: boolean?)
				activeSlot = slotName
				if not overview then
					view.focusSlot(slotName)
				end
				local slotIndex = table.find(arc.nodes, slotName) or 1
				local option = arc.option(slotIndex, arc.choice(code, slotIndex))
				perkTitle.Text = slotName
				perkBody.Text = if option then option.name .. " // " .. option.detail else ""
				for name, btn in slotButtons do
					local chosen = name == slotName
					local stroke = btn:FindFirstChildOfClass("UIStroke")
					if stroke then
						stroke.Color = if chosen then rgb(gold) else rgb("596974")
						stroke.Transparency = if chosen then 0.55 else 1
					end
					btn.BackgroundColor3 = if chosen then Color3.fromRGB(58, 43, 24) else slateGlass
				end
			end
			if id == "ar_01" then
				label(ctx, content, "ATTACHMENTS", 0.025, 0.02, 0.24, 0.075, white, if portrait then 12 else 16)
			else
				perkCard.Visible = false
				view.frame.Position = scale(0.06, 0.10)
				view.frame.Size = scale(0.88, 0.60)
			end
			for i, slotName in slotNames do
				local y0 = 0.11 + (i - 1) * 0.115
				local btn = box(content, "Slot_" .. slotName, 0.025, y0, 0.24, 0.098, function()
					selectSlot(slotName)
				end, slotName == activeSlot)
				label(ctx, btn, slotName, 0.07, 0.18, 0.86, 0.64, white, 14)
				slotButtons[slotName] = btn
			end
			if id == "ar_01" then
				selectSlot("OPTIC", true)
			end
			if not portrait then
				label(ctx, content, "DRAG TO ROTATE", 0.61, 0.9, 0.16, 0.07, muted, 12)
			end
			for i, name in { "-", "+" } do
				caption(
					ctx,
					box(
						content,
						"Zoom" .. i,
						if portrait then 0.04 + (i - 1) * 0.12 else 0.77 + (i - 1) * 0.055,
						0.9,
						if portrait then 0.11 else 0.048,
						0.07,
						function()
							view.setZoom(if i == 1 then 40 else -40)
						end
					),
					name
				)
			end
			caption(
				ctx,
				box(
					content,
					"Close",
					if portrait then 0.69 else 0.86,
					0.014,
					if portrait then 0.28 else 0.11,
					0.086,
					function()
						sheet:Destroy()
						if gui.SelectedObject then
							focus(root, if root:FindFirstChild("Customize", true) then "Customize" else "InspectWeapon")
						end
					end,
					false,
					true
				),
				"BACK",
				"131921"
			)
			if gui.SelectedObject then
				focus(sheet, "Close")
			end
		end
		root:SetAttribute("Gunsmith", node > 0)
		root:SetAttribute("VFBrowsing", browsing)
		root:SetAttribute("VFLoadoutOverview", node == 0 and not browsing and not portrait)
		local rewardView = browsing and loadoutRewards and node == 0
		root:SetAttribute("VFRewardView", rewardView)
		-- Rewards pin the header and preview. Only the tiers may scroll.
		local pageHeight = if rewardView then math.max(96, bodyScroll.AbsoluteSize.Y) else defaultBodyHeight
		body.Size = UDim2.new(1, 0, 0, pageHeight)
		bodyScroll.CanvasSize = if rewardView then UDim2.fromOffset(0, pageHeight) else defaultCanvas
		bodyScroll.ScrollingEnabled = not rewardView and defaultScrolling
		if rewardView then
			bodyScroll.CanvasPosition = Vector2.zero
		end
		-- Keep the confirmed preset visible on entry. Each weapon and the
		-- rewards lane drill into the existing catalog and its state machine.
		local function browse(which: string)
			browsing = true
			parent:SetAttribute("VFLoadoutDetail", true)
			loadoutRewards = which == "Rewards"
			if not loadoutRewards then
				loadoutTab = which
				loadoutView[which] = preset[which]
				loadoutCategory = data.CategoryFor(preset[which])
				browserViewed = preset[which]
			end
			draw()
			focus(root, if loadoutRewards then "Tab_Rewards" else "Category_" .. loadoutCategory)
		end
		-- Transparent targets keep navigation and focus at full size. The
		-- selected operator stays on the deck until a socket is opened.
		local function target(
			parentFrame: Instance,
			name: string,
			x: number,
			y: number,
			w: number,
			h: number,
			action: () -> ()
		)
			local b = box(parentFrame, name, x, y, w, h, action)
			b.BackgroundTransparency = 1
			b:FindFirstChildOfClass("UIStroke").Transparency = 1
			return b
		end
		if node == 0 and not browsing then
			local itemGrid = not portrait and ctx.layout.width >= 800
			local tabWidth =
				math.min(0.135, math.max(46, ctx.layout.width * 0.032) / math.max(1, ctx.layout.width * 0.94))
			local tabs = if itemGrid
				then flat(body, "Classes", 0.025, 0.14, 0.195, 0.65)
				else flat(
					body,
					"Classes",
					0.023,
					0,
					tabWidth * 5,
					if compact then 0.2 elseif portrait then 0.08 else 0.075
				)
			if itemGrid then
				label(ctx, body, "CUSTOM LOADOUTS", 0.025, 0.015, 0.32, 0.10, white, 22)
			else
				ui.Fade(tabs, "0D1927")
			end
			for i = 1, 5 do
				local tab = target(
					tabs,
					"Class" .. i,
					if itemGrid then 0 else (i - 1) * 0.2,
					if itemGrid then (i - 1) * 0.2 else 0,
					if itemGrid then 1 else 0.2,
					if itemGrid then 0.18 else 1,
					function()
						previous = classes[current]
						current = i
						if trial then
							ctx.actions.trial(presets[i], catalog.get(presets[i].Gun).name)
						end
						draw()
						if restore or gui.SelectedObject then
							focus(root, "Class" .. i)
						end
					end
				)
				if itemGrid then
					tab.BackgroundColor3 = rgb(if current == i then "FFBD51" else "132230")
					tab.BackgroundTransparency = if current == i then 0.04 else 0.22
					label(
						ctx,
						tab,
						string.format("CUSTOM %02d", i),
						0.055,
						0,
						0.83,
						0.68,
						if current == i then "101820" else white,
						17
					).TextStrokeTransparency =
						1
					label(
						ctx,
						tab,
						if i == 1 then "SAVED" else "SESSION",
						0.055,
						0.67,
						0.88,
						0.30,
						if current == i then "35404B" else muted,
						10
					).TextStrokeTransparency =
						1
					if current == i then
						label(ctx, tab, ">", 0.86, 0.05, 0.12, 0.90, "101820", 19, true).TextStrokeTransparency = 1
					end
				else
					if current == i then
						tab.BackgroundColor3 = rgb("513B23")
						tab.BackgroundTransparency = 0.16
					end
					label(
						ctx,
						tab,
						string.format("%02d", i),
						0,
						0,
						1,
						1,
						if current == i then gold else white,
						if small then 15 else 19,
						true
					)
					if current == i then
						local mark = flat(tab, "Equipped", 0.24, 0.9, 0.52, 0.03, gold)
						mark.Size = UDim2.new(0.52, 0, 0, 2)
					end
				end
			end
			local back = target(
				body,
				"Back",
				if itemGrid then 0.025 elseif portrait then 0.77 else 0.87,
				if itemGrid then 0.84 else 0,
				if itemGrid then 0.195 elseif portrait then 0.21 else 0.11,
				if itemGrid then math.max(0.105, 44 / pageHeight) else tabs.Size.Y.Scale,
				ctx.actions.back
			)
			ui.Fade(back, "142638", true)
			backIcon(back)
			local wide = if portrait then 0.285 elseif small then 0.245 else 0.22
			local edge = if portrait then 0.016 else 0.036
			local left = if itemGrid
				then flat(body, "Equipment", 0.25, 0.10, 0.34, 0.43)
				else flat(
					body,
					"Equipment",
					edge,
					if compact then 0.23 else 0.14,
					wide,
					if compact then 0.76 else 0.84
				)
			local right = if itemGrid
				then flat(body, "FieldKit", 0.25, 0.55, 0.34, 0.43)
				else flat(
					body,
					"FieldKit",
					1 - edge - wide,
					if compact then 0.23 else 0.14,
					wide,
					if compact then 0.76 else 0.84
				)
			if itemGrid then
				label(ctx, body, string.format("CUSTOM LOADOUT %02d", current), 0.25, 0, 0.34, 0.085, white, 20)
			end
			local function slot(
				keyName: string,
				id: string,
				title: string,
				y: number,
				height: number,
				x: number?,
				width: number?
			)
				local item = catalog.get(id)
				local supported = catalog.valid(id) and item.kind ~= "MELEE"
				local b = target(left, "Tab_" .. keyName, x or 0, y, width or 1, height, function()
					browse(keyName)
				end)
				local chosen = keyName == preset.start
				if itemGrid then
					b.BackgroundColor3 = rgb(if chosen then "33404A" else "18242E")
					b.BackgroundTransparency = 0.02
					local border = b:FindFirstChildOfClass("UIStroke")
					border.Color = rgb(if chosen then gold else "57646D")
					border.Transparency = if chosen then 0 else 0.70
				else
					ui.Fade(b, if chosen then "51371E" else "122131", false, chosen)
				end
				local stripe = flat(b, "Slot", 0, 0.07, 0, 0.86, if chosen then gold else "586D7A")
				stripe.Size = UDim2.new(0, 3, 0.86, 0)
				if not itemGrid and compact and not portrait and wide * ctx.layout.width > 145 then
					local index = if keyName == "Gun" then "01" elseif keyName == "Secondary" then "02" else "03"
					label(ctx, b, index, 0.81, 0, 0.16, 1, if chosen then gold else muted, 14, true)
				end
				local color = if chosen then gold else "C1D1DF"
				if itemGrid or not compact then
					label(
						ctx,
						b,
						if keyName == "Secondary" and not fieldKitAvailable then "PREVIEW" else title,
						0.04,
						0,
						0.94,
						0.2,
						color,
						if itemGrid then 12 elseif small then 13 else 18
					)
					if supported then
						local v = weapon.New(b, scale(0.99, 0.59))
						v.frame.Position = scale(0, 0.195)
						v.frame.BackgroundTransparency = 1
						v.setWeapon(id, code)
						v.setLow(true)
						v.frame.Ambient = rgb("E0E9F1")
						v.frame.LightColor = rgb("FFEECA")
						v.rotate(25, 12)
						if itemGrid and v.frame.CurrentCamera then
							v.frame.CurrentCamera.FieldOfView = 20
						end
						v.setZoom(
							if itemGrid then -170 elseif item.kind == "HANDGUN" then -95 elseif small then -108 else -166
						)
					elseif item.kind == "MELEE" and (id == "Knife" or id == "Baton") then
						local vp = Instance.new("ViewportFrame")
						vp.Size = scale(0.96, 0.56)
						vp.Position = scale(0, 0.21)
						vp.BackgroundTransparency = 1
						vp.Ambient = rgb("B4C9D9")
						local camera = Instance.new("Camera")
						camera.FieldOfView = 30
						camera.CFrame = CFrame.new(0.29, 0, 1.61)
						camera.Parent = vp
						vp.CurrentCamera = camera
						vp.Parent = b
						local prop = MeleeProp.create()
						prop.show(if id == "Baton" then "Baton" else "Knife", CFrame.identity, false, vp)
						prop.model:PivotTo(CFrame.Angles(0, 0, -1.39) * CFrame.Angles(0, 1.16, 0))
					end
				end
				local itemName = label(
					ctx,
					b,
					item.name,
					0.04,
					if itemGrid then 0.73 elseif compact then 0 else 0.77,
					if not itemGrid and compact and not portrait and wide * ctx.layout.width > 145 then 0.76 else 0.95,
					if itemGrid then 0.25 elseif compact then 1 else 0.23,
					if chosen then gold else white,
					if itemGrid then 16 elseif portrait then 16 elseif small then 18 else 28
				)
				itemName.TextTruncate = Enum.TextTruncate.AtEnd
			end
			slot(
				"Gun",
				preset.Gun,
				"PRIMARY",
				0,
				if itemGrid then 0.52 elseif compact then 0.2 else 0.25,
				0,
				if itemGrid and preset.Gun == "ar_01" then 0.76 else 1
			)
			if preset.Gun == "ar_01" then
				local mod = target(
					left,
					"Customize",
					if itemGrid then 0.775 else 0,
					if itemGrid then 0 else (if compact then 0.2 else 0.25),
					if itemGrid then 0.225 else 1,
					if itemGrid then 0.52 else (if compact then 0.2 else 0.09),
					function()
						node = 1
						previous = code
						draw()
						if restore or gui.SelectedObject then
							focus(root, "Node1")
						end
					end
				)
				ui.Fade(mod, "103745")
				label(
					ctx,
					mod,
					"GUNSMITH  >",
					0.04,
					0,
					0.94,
					1,
					"7CE6F3",
					if small or itemGrid then 13 else 16,
					itemGrid
				)
			end
			slot(
				"Secondary",
				preset.Secondary,
				"SECONDARY",
				if itemGrid then 0.55 elseif compact then 0.4 else 0.365,
				if itemGrid then 0.45 elseif compact then 0.2 else 0.22,
				0,
				if itemGrid and fieldKitAvailable then 0.49 else 1
			)
			if fieldKitAvailable then
				slot(
					"Melee",
					preset.Melee,
					"MELEE",
					if itemGrid then 0.55 elseif compact then 0.6 else 0.64,
					if itemGrid then 0.45 else 0.2,
					if itemGrid then 0.51 else 0,
					if itemGrid then 0.49 else 1
				)
			end
			if trial and not itemGrid then
				local choose = target(
					left,
					"Choose",
					0,
					if compact then 0.8 else 0.875,
					1,
					if compact then 0.2 else 0.12,
					function()
						browse("Gun")
					end
				)
				ui.Fade(choose, "48311C")
				label(
					ctx,
					choose,
					if phase == "pending" then "SELECTING..." else "CHANGE KIT",
					0.04,
					0,
					0.96,
					1,
					gold,
					if small then 14 else 18
				)
			end
			if phase == "pending" or phase == "rejected" then
				label(
					ctx,
					body,
					status,
					0.29,
					0.91,
					0.42,
					0.09,
					if phase == "pending" then gold else "FF887F",
					14,
					true
				)
			end
			local utilityId = Utilities.Sanitize(game.Players.LocalPlayer:GetAttribute("VFUtility"))
			local function utilityPicker()
				local sheet, content = modal(ctx, root, "UtilityChoices", 0.035, 340)
				body.Visible = false
				sheet.Destroying:Once(function()
					if body.Parent then
						body.Visible = true
					end
				end)
				sheet.Size = scale(if portrait or compact then 0.98 else 0.54, 0.98)
				sheet.BackgroundTransparency = 0.08
				sheet.SelectionGroup = true
				label(ctx, content, "SELECT UTILITY", 0.045, 0.025, 0.68, 0.10, gold, 21)
				caption(
					ctx,
					box(content, "Close", 0.75, 0.025, 0.21, 0.11, function()
						sheet:Destroy()
					end, false, true),
					"BACK",
					white
				)
				label(ctx, content, "ONE CHOICE  /  SAME FIELD CONTROL", 0.045, 0.135, 0.91, 0.08, muted, 13)
				for i, id in Utilities.order do
					local item = Utilities.Get(id)
					if item then
						local chosen = id == utilityId
						local card = box(content, "Utility_" .. id, 0.04, 0.23 + (i - 1) * 0.35, 0.92, 0.32, function()
							ctx.actions.selectUtility(id)
							sheet:Destroy()
						end, chosen)
						local mark = flat(card, "UtilityArt", 0.12, 0.5, 0, 0)
						Art.icon(mark, item.icon, 0, 0, rgb(white), 1)
						label(
							ctx,
							card,
							string.upper(item.name),
							0.24,
							0.06,
							0.73,
							0.26,
							if chosen then gold else white,
							18
						)
						local desc = label(ctx, card, item.description, 0.24, 0.35, 0.71, 0.38, muted, 14)
						desc.TextWrapped = true
						label(
							ctx,
							card,
							if chosen then "EQUIPPED" else "SELECT",
							0.24,
							0.77,
							0.70,
							0.18,
							if chosen then gold else "9EE0E7",
							12
						)
					end
				end
				if gui.SelectedObject then
					focus(sheet, "Utility_" .. utilityId)
				end
			end
			local function group(title: string, items: { string }, y: number)
				if itemGrid then
					local g = flat(right, title, 0, y, 1, 0.30)
					label(ctx, g, title, 0, 0, 0.145, 1, "9EE0E7", 11)
					local tileWidth = 0.845 / #items
					for i, id in items do
						local utility = title == "EQUIPMENT" and i == 2
						local rowX = 0.155 + tileWidth * (i - 1)
						local row = if utility
							then target(g, "ChangeUtility", rowX, 0, tileWidth - 0.006, 1, utilityPicker)
							else flat(g, id, rowX, 0, tileWidth - 0.006, 1)
						row.BackgroundColor3 = rgb(if utility then "49331E" else "18242E")
						row.BackgroundTransparency = 0.14
						local icon = flat(row, "Mark", 0.14, 0.5, 0, 0)
						Art.icon(icon, id, 0, 0, rgb(white), math.clamp(ctx.layout.height / 1100, 0.35, 0.62))
						local t = label(
							ctx,
							row,
							if utility then (Utilities.Get(id) :: any).short .. "  >" else string.upper(id),
							0.29,
							0,
							0.69,
							1,
							if utility then gold else white,
							12
						)
						t.TextTruncate = Enum.TextTruncate.AtEnd
					end
					return
				end
				local g = flat(right, title, 0, y, 1, if compact then 0.31 else 0.295)
				ui.Fade(g, "0B1826", false, true)
				flat(g, "Rule", 0, 0, 0.74, 0, "6DA2B8").Size = UDim2.new(0.74, 0, 0, 1)
				local size = if compact
					then 0.38
					elseif portrait then 0.47
					else math.clamp(ctx.layout.height / 1280, 0.44, 0.86)
				local rowHeight = if compact then 0.32 else 0.24
				if not compact then
					label(ctx, g, title, 0.01, 0, 0.97, 0.21, "9EE0E7", if small then 13 else 18)
				end
				for i, id in items do
					local rowY = (if compact then 0 else 0.24) + rowHeight * (i - 1)
					local utility = title == "EQUIPMENT" and i == 2
					local row = if utility
						then target(g, "ChangeUtility", 0, rowY, 1, rowHeight, utilityPicker)
						else flat(g, id, 0, rowY, 1, rowHeight)
					if utility then
						ui.Fade(row, "49331E")
					end
					local icon = flat(row, "Mark", 0.10, 0.5, 0, 0)
					-- Keep the rendered objects legible at small sizes while respecting the actual row height.
					local itemSize = if compact and items ~= FieldKit.perks
						then math.min(0.46, math.max(size, row.AbsoluteSize.Y * 0.9 / 42))
						else size
					Art.icon(icon, id, 0, 0, rgb(white), itemSize)
					local t = label(
						ctx,
						row,
						if utility then (Utilities.Get(id) :: any).short .. "  >" else string.upper(id),
						0.24,
						0,
						0.76,
						1,
						if utility then gold else white,
						if portrait then 12 elseif small then 13 else 20
					)
					t.TextWrapped = portrait
				end
			end
			if fieldKitAvailable then
				group("EQUIPMENT", { "Frag", utilityId }, 0)
				group("PERKS", FieldKit.perks, 0.315)
				group(
					"REWARDS",
					{ Rewards.names[bySlot[1]], Rewards.names[bySlot[2]], Rewards.names[bySlot[3]] },
					0.665
				)
				target(right, "Tab_Rewards", 0, 0.665, 1, 0.31, function()
					browse("Rewards")
				end)
			else
				local rewards = target(right, "Tab_Rewards", 0, 0.12, 1, 0.20, function()
					browse("Rewards")
				end)
				label(ctx, rewards, "SCORE REWARDS", 0, 0, 1, 1, muted, 15)
			end
			if not portrait then
				-- The full-screen armory masks the lobby. Draw the confirmed
				-- model in the clear space between the two compact rails.
				local x = if itemGrid then 0.605 else edge + wide + 0.018
				local span = if itemGrid then 0.39 else 1 - 2 * x
				local top = if itemGrid then 0.075 else 0.235
				local hero = weapon.New(body, scale(span, 0.70 - top))
				hero.frame.Position = scale(x, top + 0.135)
				hero.frame.BackgroundTransparency = 1
				hero.setWeapon(preset.Gun, code)
				hero.setLow(true)
				hero.frame.Ambient = rgb("D7E3ED")
				hero.frame.LightColor = rgb("FFE5C5")
				hero.rotate(15, 0)
				hero.setZoom(-70)
				local info = data.Weapon(preset.Gun)
				local inset, width = x + 0.015, span - 0.03
				label(ctx, body, if info then string.upper(info.classId) else "PRIMARY", inset, top, width, 0.06, muted, 13)
				label(ctx, body, string.upper(catalog.get(preset.Gun).name), inset, top + 0.06, width, 0.075, white, 30)
				label(ctx, body, if info then info.role else "", inset, 0.85, width, 0.065, muted, 15)
				label(ctx, body, "SPAWN WITH  /  " .. catalog.get(preset[preset.start]).name, inset, 0.92, width, 0.06, gold, 15)
			end
			if restore then
				focus(root, key)
			end
			return
		end
		if node == 0 and browsing and not loadoutRewards then
			local W = body.AbsoluteSize.X
			local fit = MenuTheme.SelectionLayout(W, pageHeight)
			if fit.canvas > pageHeight then
				body.Size = UDim2.new(1, 0, 0, fit.canvas)
				bodyScroll.CanvasSize = UDim2.fromOffset(0, fit.canvas)
				bodyScroll.ScrollingEnabled = true
			end
			local short = fit.canvas < 365
			local category = data.WeaponCategories[1]
			for _, c in data.WeaponCategories do
				if c.id == loadoutCategory then
					category = c
					break
				end
			end
			loadoutTab = category.slot
			local ids = category.items
			local confirmedId = preset[loadoutTab]
			local viewId = browserViewed
			if not viewId or not table.find(ids, viewId) then
				viewId = if table.find(ids, confirmedId) then confirmedId else ids[1]
				browserViewed = viewId
			end
			local selectedId = viewId :: string
			local item = catalog.get(selectedId)
			local info = data.Weapon(selectedId)
			local function available(id: string): boolean
				return trial or id == "ar_01" or id == "side_01" or id == "Knife"
			end
			local function request(id: string)
				browserViewed = id
				loadoutView[loadoutTab] = id
				if available(id) and (id ~= confirmedId or preset.start ~= loadoutTab) then
					local chosen = selectionPreset(ctx.trialSelection().confirmed)
					chosen.Gun, chosen.Secondary, chosen.Melee, chosen.start =
						catalog.select(id, chosen.Gun, chosen.Secondary, chosen.Melee)
					ctx.actions.trial(chosen, catalog.get(id).name)
				end
				draw()
				if restore or gui.SelectedObject then
					focus(root, "Tile_" .. id)
				end
			end
			label(ctx, body, "WEAPON SELECTION", 0.025, 0, 0.70, fit.target, white, 25).TextStrokeTransparency = 1
			local back = box(body, "Back", 0.81, 0, 0.165, fit.target, function()
				browsing = false
				parent:SetAttribute("VFLoadoutDetail", nil)
				draw()
				focus(root, "Tab_" .. loadoutTab)
			end)
			backIcon(back)
			local cols = fit.columns
			local tabHeight = fit.target
			local cell = 0.95 / cols
			local tabButtons = {}
			for i, c in data.WeaponCategories do
				local x = 0.025 + ((i - 1) % cols) * cell
				local y = (1 + math.floor((i - 1) / cols)) * (tabHeight + fit.gap)
				local active = c.id == loadoutCategory
				local tab = box(body, "Category_" .. c.id, x, y, cell - 0.004, tabHeight, function()
					loadoutCategory = c.id
					loadoutTab = c.slot
					browserViewed = nil
					draw()
					if restore or gui.SelectedObject then
						focus(root, "Category_" .. c.id)
					end
				end, active)
				tab.BackgroundTransparency = 0.05
				tab.BackgroundColor3 = rgb(if active then gold else "17232E")
				local t = caption(
					ctx,
					tab,
					if W < 1000 then c.short else c.label,
					if active then "101820" else white
				)
				t.TextSize = fs(ctx, if W < 700 then 12 else 14)
				t.TextTruncate = Enum.TextTruncate.AtEnd
				t.TextStrokeTransparency = 1
				table.insert(tabButtons, tab)
			end
			local listTop, listW, listHeight = fit.listTop, 0.30, fit.tile
			local listButtons = {}
			for i, id in ids do
				local w = catalog.get(id)
				local equipped = id == confirmedId
				local starting = equipped and preset.start == loadoutTab and phase ~= "pending"
				local tile = box(
					body,
					"Tile_" .. id,
					0.025,
					listTop + (i - 1) * (listHeight + fit.gap),
					listW,
					listHeight,
					function()
						request(id)
					end,
					id == selectedId
				)
				tile.BackgroundColor3 = rgb(if id == selectedId then "34404B" else "18242E")
				tile.BackgroundTransparency = 0.03
				label(ctx, tile, string.upper(w.name), 0.05, 0.05, 0.90, 0.54, white, if short then 16 else 21).TextTruncate =
					Enum.TextTruncate.AtEnd
				local detail = if not available(id)
					then "UNAVAILABLE"
					elseif starting then "EQUIPPED  /  SPAWN"
					elseif equipped then "IN KIT"
					else "SELECT"
				label(ctx, tile, detail, 0.05, 0.58, 0.90, 0.36, if starting then gold else muted, 11).TextTruncate =
					Enum.TextTruncate.AtEnd
				table.insert(listButtons, tile)
			end
			local hx, hw = 0.355, 0.62
			local hy = listTop
			if not short or item.kind == "MELEE" then
				label(ctx, body, category.label, hx, hy, hw, 0.04, gold, 13)
				label(ctx, body, string.upper(item.name), hx, hy + 0.044, hw, 0.08, white, 32)
				label(ctx, body, if info then info.role else "Melee slot", hx, hy + 0.13, hw, 0.05, muted, 14)
				hy += 0.18
			elseif info then
				local below = listTop + #ids * (listHeight + fit.gap)
				label(ctx, body, info.role, 0.025, below, listW, 0.08, muted, 14).TextTruncate = Enum.TextTruncate.AtEnd
			end
			if item.kind ~= "MELEE" then
				local hero = weapon.New(body, scale(hw, fit.status - hy))
				hero.frame.Position = scale(hx, hy)
				hero.frame.BackgroundTransparency = 1
				hero.setWeapon(selectedId, if selectedId == "ar_01" then code else 0)
				hero.setLow(true)
				hero.frame.Ambient = rgb("D7E3ED")
				hero.frame.LightColor = rgb("FFE5C5")
				hero.rotate(20, 0)
				hero.setZoom(-70)
			end
			local stateText = if phase == "pending"
				then "CONFIRMING SELECTION..."
				elseif phase == "rejected" then TrialSelection.ReasonText(trialState.reason)
				elseif selectedId == confirmedId and preset.start == loadoutTab then "EQUIPPED  /  READY TO SPAWN"
				elseif selectedId == confirmedId then "IN KIT  /  SELECT TO START"
				elseif available(selectedId) then "AVAILABLE"
				else "UNAVAILABLE"
			label(ctx, body, stateText, hx, fit.status, hw, fit.footer - fit.status, if phase == "rejected" then "FF887F" else gold, 14)
			local equip = box(
				body,
				"EquipSelected",
				hx,
				fit.footer,
				if selectedId == "ar_01" then hw * 0.58 else hw,
				fit.target,
				function()
					request(selectedId)
				end,
				false,
				true
			)
			caption(
				ctx,
				equip,
				if phase == "pending"
					then "CONFIRMING..."
					elseif selectedId == confirmedId and preset.start == loadoutTab then "EQUIPPED"
					elseif available(selectedId) then "EQUIP & SPAWN"
					else "UNAVAILABLE",
				"101820"
			).TextStrokeTransparency =
				1
			if selectedId == "ar_01" then
				local customize = box(body, "Customize", hx + hw * 0.60, fit.footer, hw * 0.40, fit.target, function()
					node = 1
					previous = code
					draw()
					if restore or gui.SelectedObject then
						focus(root, "Node1")
					end
				end)
				caption(ctx, customize, "GUNSMITH", white)
			end
			for i, button in tabButtons do
				button.NextSelectionLeft = tabButtons[i - 1]
				button.NextSelectionRight = tabButtons[i + 1]
				button.NextSelectionUp = tabButtons[i - cols] or back
				button.NextSelectionDown = tabButtons[i + cols] or listButtons[1]
			end
			for i, button in listButtons do
				button.NextSelectionUp = listButtons[i - 1] or tabButtons[1]
				button.NextSelectionDown = listButtons[i + 1] or equip
				button.NextSelectionRight = equip
			end
			equip.NextSelectionLeft = listButtons[1]
			equip.NextSelectionUp = listButtons[1]
			if restore then
				focus(root, key)
			end
			return
		end
		if node == 0 then
			local W, H = ctx.layout.width, ctx.layout.height
			local slim = W < 900 or ctx.layout.compact
			local tinyH = H < 500
			local marginX = if slim then 0.018 else 0.022
			local bodyPxW = W - 2 * MenuTheme.ChromeLayout(W, H).margin
			local hostH = MenuTheme.ContentHeight(ctx.layout)
			if parent:IsA("GuiObject") and (parent :: GuiObject).AbsoluteSize.Y > 8 then
				hostH = (parent :: GuiObject).AbsoluteSize.Y
			end
			local bodyPxH = math.max(160, hostH)

			-- Compact vector silhouettes. All shapes use the same 132 x 48 grid
			-- as the held-class HUD glyph, so every tile reads as one family.
			local shapes: { [string]: { { number } } } = {
				ASSAULT = {
					{ 4, 18, 27, 18, 4 },
					{ 20, 17, 98, 17, 10 },
					{ 48, 18, 87, 18, 14 },
					{ 64, 8, 77, 8, 5 },
					{ 51, 21, 46, 37, 8 },
					{ 75, 21, 83, 35, 6 },
					{ 92, 16, 121, 21, 7 },
					{ 120, 17, 121, 30, 5 },
				},
				HANDGUN = {
					{ 45, 13, 109, 13, 11 },
					{ 57, 20, 98, 20, 5 },
					{ 91, 20, 99, 40, 12 },
					{ 72, 22, 75, 30, 3 },
					{ 74, 30, 96, 30, 3 },
					{ 102, 7, 108, 7, 3 },
				},
				Knife = {
					{ 7, 20, 81, 20, 6 },
					{ 11, 22, 39, 28, 3 },
					{ 37, 26, 80, 26, 5 },
					{ 80, 13, 80, 33, 4 },
					{ 84, 22, 121, 22, 8 },
				},
				Baton = { { 7, 22, 85, 22, 6 }, { 85, 21, 121, 21, 10 }, { 119, 14, 119, 29, 4 } },
				Fists = {
					{ 26, 22, 104, 22, 12 },
					{ 30, 12, 30, 23, 7 },
					{ 48, 9, 48, 23, 7 },
					{ 67, 9, 67, 23, 7 },
					{ 86, 12, 86, 23, 7 },
					{ 40, 28, 78, 36, 9 },
					{ 20, 25, 36, 30, 5 },
				},
				SNIPER = {
					{ 1, 18, 50, 18, 3 },
					{ 36, 18, 105, 18, 8 },
					{ 57, 7, 83, 7, 5 },
					{ 60, 7, 60, 17, 4 },
					{ 74, 7, 74, 17, 4 },
					{ 80, 20, 84, 35, 6 },
					{ 94, 17, 123, 24, 10 },
				},
				SMG = {
					{ 20, 14, 103, 14, 6 },
					{ 38, 19, 97, 19, 11 },
					{ 49, 22, 46, 39, 6 },
					{ 85, 22, 88, 36, 6 },
					{ 101, 14, 119, 24, 5 },
				},
				SHOTGUN = {
					{ 5, 15, 101, 15, 5 },
					{ 18, 21, 57, 21, 6 },
					{ 63, 18, 94, 18, 9 },
					{ 90, 19, 122, 27, 11 },
				},
				LMG = {
					{ 4, 15, 95, 15, 6 },
					{ 27, 20, 91, 20, 8 },
					{ 54, 28, 73, 28, 17 },
					{ 84, 22, 88, 37, 7 },
					{ 95, 16, 122, 23, 9 },
				},
			}
			local function strokeOn(
				parentFrame: Instance,
				x1: number,
				y1: number,
				x2: number,
				y2: number,
				thick: number,
				color: Color3
			)
				local d = Vector2.new(x2 - x1, y2 - y1)
				local f = Instance.new("Frame")
				f.BorderSizePixel = 0
				f.BackgroundColor3 = color
				f.AnchorPoint = Vector2.new(0.5, 0.5)
				f.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
				f.Size = UDim2.fromOffset(math.max(1, d.Magnitude + thick * 0.35), thick)
				f.Rotation = math.deg(math.atan2(d.Y, d.X))
				f.Parent = parentFrame
			end
			local function classGlyph(
				parentFrame: Instance,
				kind: string,
				color: Color3,
				factor: number,
				cx: number,
				cy: number
			)
				local holder = Instance.new("Frame")
				holder.Name = "Glyph"
				holder.BackgroundTransparency = 1
				holder.AnchorPoint = Vector2.new(0.5, 0.5)
				holder.Position = scale(cx, cy)
				holder.Size = UDim2.fromOffset(132, 48)
				holder.Parent = parentFrame
				local sc = Instance.new("UIScale")
				sc.Scale = factor
				sc.Parent = holder
				for _, path in shapes[kind] or shapes.ASSAULT do
					strokeOn(holder, path[1], path[2], path[3], path[4], path[5], color)
				end
				return holder
			end
			local function lockMark(parentFrame: Instance, xPos: UDim2, yPos: UDim2, color: Color3, alpha: number)
				local lockBody = Instance.new("Frame")
				lockBody.Name = "Lock"
				lockBody.AnchorPoint = Vector2.new(1, 0)
				lockBody.Position = UDim2.fromScale(xPos.X.Scale, yPos.Y.Scale)
					+ UDim2.fromOffset(xPos.X.Offset, yPos.Y.Offset)
				lockBody.Size = UDim2.fromOffset(11, 9)
				lockBody.BackgroundColor3 = color
				lockBody.BackgroundTransparency = alpha
				lockBody.BorderSizePixel = 0
				lockBody.Parent = parentFrame
				local shackle = Instance.new("Frame")
				shackle.AnchorPoint = Vector2.new(0.5, 1)
				shackle.Position = UDim2.new(0.5, 0, 0, 2)
				shackle.Size = UDim2.fromOffset(7, 7)
				shackle.BackgroundTransparency = 1
				shackle.Parent = lockBody
				local s = Instance.new("UIStroke")
				s.Color = color
				s.Transparency = alpha
				s.Thickness = 1.4
				s.Parent = shackle
				ui.Corner(shackle, 3)
			end
			local function checkMark(
				parentFrame: Instance,
				filled: boolean,
				inkColor: Color3,
				size: number,
				alpha: number
			)
				local c = Instance.new("Frame")
				c.Name = "Check"
				c.Position = scale(0.065, 0.075)
				c.Size = UDim2.fromOffset(size, size)
				c.BackgroundColor3 = if filled then inkColor else Color3.new(1, 1, 1)
				c.BackgroundTransparency = if filled then 0 else 1
				c.BorderSizePixel = 0
				c.Parent = parentFrame
				if not filled then
					local s = Instance.new("UIStroke")
					s.Color = Color3.new(1, 1, 1)
					s.Transparency = alpha
					s.Thickness = 1.2
					s.Parent = c
				end
				if filled then
					local tickInk = Color3.fromHex("04141C")
					for _, cfg in { { 0.34, 0.6, 0.34, 0, 45 }, { 0.63, 0.48, 0.62, 0, -45 } } do
						local line = Instance.new("Frame")
						line.AnchorPoint = Vector2.new(0.5, 0.5)
						line.Position = UDim2.fromScale(cfg[1], cfg[2])
						line.AnchorPoint = Vector2.new(0.5, 0.5)
						line.Size = UDim2.new(cfg[3], 0, 0, math.max(1.5, size * 0.14))
						line.Rotation = cfg[5]
						line.BorderSizePixel = 0
						line.BackgroundColor3 = tickInk
						line.Parent = c
					end
				end
			end

			local function hitButton(
				parentFrame: Instance,
				name: string,
				x: number,
				y: number,
				w: number,
				h: number,
				action: () -> (),
				outline: boolean?
			)
				local b = Instance.new("TextButton")
				b.Name = name
				b.Position = scale(x, y)
				b.Size = scale(w, h)
				b.Text = ""
				b.BackgroundTransparency = 1
				b.BorderSizePixel = 0
				b.AutoButtonColor = false
				b.Selectable = true
				b.Parent = parentFrame
				local selection = Instance.new("Frame")
				selection.BackgroundTransparency = 1
				selection.BorderSizePixel = 0
				selection.Size = UDim2.fromScale(1, 1)
				b.SelectionImageObject = selection
				ui.Bind(b, function()
					AudioBus.Cue("confirm", "Interface")
					action()
				end)
				local stroke = ui.Stroke(b, "FFFFFF", 1, 1)
				if outline ~= false then
					b.SelectionGained:Connect(function()
						stroke.Color = rgb(white)
						stroke.Transparency = 0.05
					end)
					b.SelectionLost:Connect(function()
						stroke.Transparency = 1
					end)
					b.MouseEnter:Connect(function()
						if gui.SelectedObject ~= b then
							stroke.Transparency = 0.72
						end
					end)
					b.MouseLeave:Connect(function()
						if gui.SelectedObject ~= b then
							stroke.Transparency = 1
						end
					end)
				end
				return b, stroke
			end
			local function actionButton(
				name: string,
				x: number,
				y: number,
				w: number,
				h: number,
				text: string,
				action: () -> (),
				primary: boolean
			)
				local b = Instance.new("TextButton")
				b.Name = name
				b.Position = scale(x, y)
				b.Size = scale(w, h)
				b.Text = ""
				b.BackgroundColor3 = if primary then rgb(gold) else rgb("15202A")
				b.BackgroundTransparency = if primary then 0.04 else 0.12
				b.BorderSizePixel = 0
				b.AutoButtonColor = false
				b.Selectable = true
				b.Parent = body
				local selection = Instance.new("Frame")
				selection.BackgroundTransparency = 1
				selection.BorderSizePixel = 0
				selection.Size = UDim2.fromScale(1, 1)
				b.SelectionImageObject = selection
				ui.Corner(b, 3)
				local restColor = if primary then gold else "58707F"
				local restTrans = if primary then 0.25 else 0.5
				local stroke = ui.Stroke(b, restColor, restTrans, 1)
				ui.Bind(b, function()
					AudioBus.Cue("confirm", "Interface")
					action()
				end)
				b.SelectionGained:Connect(function()
					stroke.Color = rgb(white)
					stroke.Transparency = 0
				end)
				b.SelectionLost:Connect(function()
					stroke.Color = rgb(restColor)
					stroke.Transparency = restTrans
				end)
				b.MouseEnter:Connect(function()
					if gui.SelectedObject ~= b then
						stroke.Color = rgb(if primary then "FFE1A8" else white)
						stroke.Transparency = 0.15
					end
				end)
				b.MouseLeave:Connect(function()
					if gui.SelectedObject ~= b then
						stroke.Color = rgb(restColor)
						stroke.Transparency = restTrans
					end
				end)
				local t =
					label(ctx, b, text, 0, 0, 1, 1, if primary then "12181D" else white, if tinyH then 11 else 14, true)
				t.TextStrokeTransparency = 1
				t.TextTruncate = Enum.TextTruncate.AtEnd
				return b
			end

			local rowY = 0.018
			local rowH = if tinyH then 0.115 else 0.085
			local tabsY = rowY + rowH + (if tinyH then 0.015 else 0.02)
			local tabsH = if tinyH then 0.125 else 0.085
			local headerH = if portrait then 88 else 46
			local wideRewards = not portrait and bodyPxW >= 1030 and pageHeight >= 455
			if rewardView then
				tabsY = if portrait then 44 / pageHeight else 0
				tabsH = 44 / pageHeight
			end
			local contentTop = tabsY + tabsH + (if tinyH then 0.02 else 0.025)
			local contentH = 1 - contentTop - 0.01

			-- Slot strip: session slots stay visible without becoming a header.
			local slotW = (if portrait then 0.127 elseif tinyH then 0.052 else 0.041) * 5
			local slotY = rowY + rowH * 0.18
			local slotH = if portrait then 0.075 else rowH * 0.8
			if rewardView then
				slotY = 0
				slotW = if portrait then 0.65 else math.min(0.30, 245 / bodyPxW)
				slotH = 44 / pageHeight
			end
			for i = 1, 5 do
				local function chooseSlot()
					previous = classes[current]
					current = i
					if trial then
						ctx.actions.trial(presets[i], catalog.get(presets[i].Gun).name)
					end
					draw()
					if restore or gui.SelectedObject then
						focus(root, "Class" .. i)
					end
				end
				local b = hitButton(
					body,
					"Class" .. i,
					marginX + (i - 1) * (slotW / 5),
					slotY,
					slotW / 5 - 0.004,
					slotH,
					chooseSlot
				)
				local active = current == i
				local t = label(
					ctx,
					b,
					string.format("%02d", i),
					0,
					0,
					1,
					0.86,
					if active then gold else "9BAFBE",
					if tinyH then 12 else 14,
					true
				)
				t.TextStrokeTransparency = 0.8
				if active then
					flat(b, "Active", 0.16, 0.88, 0.68, 0.055, gold)
				end
			end
			local backW = if portrait then 0.19 elseif tinyH then 0.09 else 0.08
			if rewardView then
				backW = if portrait then 0.23 else math.max(0.076, 54 / bodyPxW)
			end
			local back, backStroke = hitButton(body, "Back", 1 - marginX - backW, slotY, backW, slotH, function()
				browsing = false
				parent:SetAttribute("VFLoadoutDetail", nil)
				draw()
				if restore then
					focus(root, "Tab_" .. (if loadoutRewards then "Rewards" else loadoutTab))
				end
			end)
			backIcon(back)
			backStroke.Transparency = 1

			-- Reference tab strip: category label, active underline, no frame.
			local tabDefs = {
				{ key = "Gun", text = if slim then "PRIMARY" else "PRIMARY WEAPON", w = if slim then 0.18 else 0.175 },
				{
					key = "Secondary",
					text = if slim then "SECONDARY" else "SECONDARY WEAPON",
					w = if slim then 0.235 else 0.205,
				},
				{ key = "Melee", text = "MELEE", w = if slim then 0.155 else 0.115 },
				{
					key = "Rewards",
					text = if slim then "REWARDS" else "SCORE REWARDS",
					w = if slim then 0.175 else 0.19,
				},
			}
			if portrait then
				for _, def in tabDefs do
					def.w = if def.key == "Secondary" then 0.288 else 0.213
				end
			end
			local tabGap = 0.008
			local tabX = if rewardView and not portrait then marginX + slotW + 0.012 else marginX
			-- Keep the active underline clear of the helmet on smaller laptops.
			local tabEdge = if wideRewards then 0.64 elseif portrait then 1 - marginX else 1 - marginX - backW - 0.012
			local tabSpace = tabEdge - tabX - tabGap * 3
			for i, def in tabDefs do
				if rewardView then
					def.w = math.min(tabSpace, if portrait then 1 else 710 / bodyPxW) * ({ 0.24, 0.30, 0.18, 0.28 })[i]
					def.text = ({ "PRIMARY", "SECONDARY", "MELEE", "REWARDS" })[i]
				elseif not portrait then
					local span = if tinyH then 0.318 else 0.277
					def.w = (span - tabGap) * 0.5
					if i == 3 then
						tabX = 1 - marginX - span
					end
					if slim then
						def.text = ({ "PRIMARY", "SECONDARY", "MELEE", "REWARDS" })[i]
					end
				end
				local function chooseTab()
					if def.key == "Rewards" then
						loadoutRewards = true
					else
						loadoutRewards = false
						loadoutTab = def.key
					end
					draw()
					if restore or gui.SelectedObject then
						focus(root, "Tab_" .. def.key)
					end
				end
				local b, strokeTab = hitButton(body, "Tab_" .. def.key, tabX, tabsY, def.w, tabsH, chooseTab, false)
				local active = if def.key == "Rewards"
					then loadoutRewards
					else (not loadoutRewards and loadoutTab == def.key)
				local t = label(
					ctx,
					b,
					def.text,
					0,
					0,
					1,
					0.78,
					if active then white else "C1D6E4",
					if tinyH or portrait then 12 else 16
				)
				t.TextTruncate = Enum.TextTruncate.AtEnd
				t.TextStrokeTransparency = 0.18
				if active then
					flat(b, "Underline", 0, 0.86, 1, 0.08, gold)
				end
				b.SelectionGained:Connect(function()
					strokeTab.Transparency = 0.12
				end)
				b.SelectionLost:Connect(function()
					strokeTab.Transparency = 1
				end)
				b.MouseEnter:Connect(function()
					if gui.SelectedObject ~= b then
						t.TextColor3 = rgb(white)
					end
				end)
				b.MouseLeave:Connect(function()
					if gui.SelectedObject ~= b then
						t.TextColor3 = rgb(if active then white else "8FA4B4")
					end
				end)
				tabX += def.w + tabGap
			end

			local function isAvailable(id: string): boolean
				if trial then
					return true
				end
				return id == "ar_01" or id == "side_01" or id == "Knife"
			end

			if loadoutRewards then
				-- Score rewards: real FieldKit slots, real per-life thresholds.
				local chosen = loadoutReward
				local localPlayer = game:GetService("Players").LocalPlayer
				local character = localPlayer.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local rs = game:GetService("ReplicatedStorage")
				local live = humanoid ~= nil
					and humanoid.Health > 0
					and humanoid:GetAttribute("VFMode") ~= nil
					and localPlayer:GetAttribute("VFDeployReady") == "DeadHarbor"
					and rs:GetAttribute("VFMatchPhase") == "Active"
					and (rs:GetAttribute("VFPvP") == true or (rs:GetAttribute("RelayIndex") or 0) > 0)
					and not localPlayer:GetAttribute("VFOut")
				local score = if character then FieldKit.points(character) else 0
				local now = workspace:GetServerTimeNow()
				local canEdit = fieldKitAvailable
					and order ~= nil
					and not deployed
					and owner:GetAttribute("VFQueue") ~= "queued"
				local gallery = require(script.Parent.RewardGallery)
				gallery(
					ctx,
					body,
					bodyPxW,
					pageHeight,
					headerH,
					portrait,
					lastRewardScroll,
					chosen,
					order,
					canEdit,
					if live then humanoid else nil,
					score,
					now,
					flat,
					label,
					hitButton,
					function(i: number)
						loadoutReward = i
					end
				)
				if restore then
					focus(root, key)
				end
				return
			end

			-- Details flank the same operator. Tile clicks request a server selection.
			local equippedId = if loadoutTab == "Gun"
				then preset.Gun
				elseif loadoutTab == "Secondary" then preset.Secondary
				else preset.Melee
			local items: { string } = {}
			local catKicker = if loadoutTab == "Gun"
				then "PRIMARY"
				elseif loadoutTab == "Secondary" then "SECONDARY"
				else "MELEE"
			for _, id in catalog.order do
				if not isAvailable(id) then
					continue
				end
				local kind = catalog.get(id).kind
				if
					(loadoutTab == "Gun" and kind ~= "HANDGUN" and kind ~= "MELEE")
					or (loadoutTab == "Secondary" and kind == "HANDGUN")
					or (loadoutTab == "Melee" and kind == "MELEE")
				then
					table.insert(items, id)
				end
			end
			local viewId = loadoutView[loadoutTab]
			if not viewId or not table.find(items, viewId) then
				viewId = equippedId
				loadoutView[loadoutTab] = viewId
			end
			local item = catalog.get(viewId)
			local info = data.Weapon(viewId)
			local avail = isAvailable(viewId)

			local function shortReason(reason: string?): string
				if reason == "Unavailable" then
					return "TRIAL CLOSED"
				elseif reason == "InMatch" then
					return "CHANGE IN LOBBY"
				elseif reason == "Invalid" then
					return "INVALID PRESET"
				elseif reason == "NotReady" then
					return "PROFILE LOADING"
				elseif reason == "Offline" then
					return "OFFLINE"
				end
				return "REJECTED"
			end

			-- Detail column.
			local detailW = if portrait then 0.365 elseif tinyH then 0.275 else 0.244

			local dX = marginX
			local dY = contentTop
			local dH = contentH
			local className = string.upper(info and info.classId or item.kind)
			local categoryText = if catKicker == className then catKicker else catKicker .. "  /  " .. className
			local kicker =
				label(ctx, body, categoryText, dX, dY, detailW, dH * 0.055, "8FA4B4", if tinyH then 10 else 12)
			kicker.TextTruncate = Enum.TextTruncate.AtEnd
			kicker.TextStrokeTransparency = 0.85
			local displayName = string.upper(item.name)
			local nameSize = if portrait then 20 elseif tinyH then 23 elseif slim then 28 else 38
			local bigName = label(
				ctx,
				body,
				displayName,
				dX,
				dY + dH * 0.06,
				detailW,
				dH * 0.155,
				white,
				if nameSize > 34 then 34 else nameSize
			)
			bigName.TextTruncate = Enum.TextTruncate.AtEnd
			bigName.TextStrokeTransparency = 0.6
			local roleText = if info and info.role
				then string.upper(info.role)
				else if item.kind == "MELEE" then "MELEE PRESET" else ""
			local role =
				label(ctx, body, roleText, dX, dY + dH * 0.215, detailW, dH * 0.05, "B7C9D6", if tinyH then 10 else 12)
			role.TextTruncate = Enum.TextTruncate.AtEnd
			role.TextStrokeTransparency = 0.85
			local stateColor, stateText
			if not avail then
				stateColor = "9AAAB8"
				stateText = "LOCKED  /  TRIAL CLOSED HERE"
			elseif phase == "pending" then
				stateColor = gold
				stateText = "SELECTING  /  " .. string.upper(trialState.requested or item.name) .. "..."
			elseif phase == "rejected" then
				stateColor = "FF887F"
				stateText = "NOT EQUIPPED  /  " .. shortReason(trialState.reason)
			elseif equippedId == viewId then
				stateColor = "7CE6F3"
				stateText = "EQUIPPED"
			else
				stateColor = "AFC3D2"
				stateText = "AVAILABLE"
			end
			local stateDot = flat(body, "StateDot", dX, dY + dH * 0.288, 0.007, 0.01, stateColor)
			stateDot.Size = UDim2.fromOffset(7, 7)
			stateDot.AnchorPoint = Vector2.new(0, 0.5)
			stateDot.Position = scale(dX, dY + dH * 0.295)
			local state = label(
				ctx,
				body,
				stateText,
				dX + (if portrait then 0.034 else 0.016),
				dY + dH * 0.268,
				detailW - 0.016,
				dH * 0.055,
				stateColor,
				if tinyH then 10 else 12
			)
			state.TextTruncate = Enum.TextTruncate.AtEnd
			state.TextStrokeTransparency = 0.85
			flat(body, "DetailRule", dX, dY + dH * 0.332, detailW, 0.003, "33434F")

			-- Real catalog values, normalized only for the bar fill.
			local rate = if item.interval > 0 then 1 / item.interval else 0
			local factory = not trial
				or (not RunService:IsStudio() and not game.Players.LocalPlayer:GetAttribute("VFTrialPrimary"))
			local capacity = if factory and viewId == "ar_01"
				then require(shared.WeaponFeel).Capacity
				else item.capacity
			local statRows = {
				{ "DAMAGE", item.damage, math.clamp(item.damage / 108, 0, 1), tostring(item.damage) },
				{ "RANGE", item.range, math.clamp(item.range / 210, 0, 1), tostring(item.range) },
				{ "FIRE RATE", rate, math.clamp(rate / (1 / 0.072), 0, 1), string.format("%.1f /s", rate) },
				{
					"CAPACITY",
					capacity,
					math.clamp(capacity / 80, 0, 1),
					if capacity > 0 then tostring(capacity) else "--",
				},
				{
					"RELOAD",
					item.reload,
					math.clamp(1 - item.reload / 3, 0, 1),
					if item.reload > 0 then string.format("%.2f s", item.reload) else "--",
				},
			}
			if item.kind == "MELEE" then
				statRows[3][1] = "SPEED"
				statRows[4], statRows[5] = nil, nil
			end
			local statY = dY + dH * 0.362
			local statRowH = dH * (if portrait then 0.08 elseif tinyH then 0.081 else 0.088)
			for i, row in statRows do
				local y = statY + (i - 1) * statRowH
				local lbl =
					label(ctx, body, row[1], dX, y, detailW * 0.62, statRowH * 0.52, "9FB3C2", if tinyH then 9 else 11)
				lbl.TextStrokeTransparency = 0.9
				local val = label(
					ctx,
					body,
					row[4],
					dX + detailW * 0.6,
					y,
					detailW * 0.4,
					statRowH * 0.52,
					white,
					if tinyH then 9 else 11
				)
				val.TextXAlignment = Enum.TextXAlignment.Right
				val.TextStrokeColor3 = rgb("050D17")
				val.TextStrokeTransparency = 0.32
				local bar = flat(
					body,
					"StatBar" .. i,
					dX,
					y + statRowH * 0.58,
					detailW,
					math.max(0.002, 3 / math.max(200, bodyPxH)),
					"2B3A46"
				)
				if row[2] > 0 then
					flat(bar, "Fill", 0, 0, row[3], 1, if equippedId == viewId then "7CE6F3" else "B7C9D6")
				end
			end

			local supported = viewId == "ar_01"
				or viewId == "sr_01"
				or viewId == "sr_02"
				or viewId == "side_02"
				or viewId == "side_01"
			local btnY = dY + dH * (if portrait then 0.804 elseif tinyH then 0.81 else 0.843)
			local btnH = dH * (if tinyH then 0.17 else 0.093)
			if viewId == "ar_01" then
				actionButton(
					"Customize",
					dX,
					btnY,
					if portrait then detailW else detailW * 0.62,
					btnH,
					"GUNSMITH",
					function()
						node = 1
						previous = code
						draw()
						if restore or gui.SelectedObject then
							focus(root, "Node1")
						end
					end,
					true
				)
				actionButton(
					"InspectWeapon",
					if portrait then dX else dX + detailW * 0.64,
					if portrait then btnY + btnH else btnY,
					if portrait then detailW else detailW * 0.36,
					btnH,
					"INSPECT",
					function()
						inspect(viewId)
					end,
					false
				)
			elseif supported then
				actionButton("InspectWeapon", dX, btnY, detailW * 0.52, btnH, "INSPECT", function()
					inspect(viewId)
				end, false)
			end
			-- At normal height the catalog occupies the opposite side of
			-- the actor. Only short screens need a denser four-column list.
			local gW = if portrait
				then (if #items <= 3 then 0.29 else 0.415)
				elseif tinyH then (if #items <= 3 then 0.31 else 0.636)
				else 0.277
			local gX = 1 - marginX - gW
			local cols = if portrait and #items <= 3 then 1 elseif tinyH and #items > 3 then 4 else 2
			local colGap, rowGap = 0.009, 0.012
			local cellW = (gW - colGap * (cols - 1)) / cols
			local cellH = (contentH - rowGap * (if tinyH then 2 else 4)) / (if tinyH then 3 else 5)
			local cellPxW = bodyPxW * cellW
			local glyphFactor = math.min(cellPxW * 0.66 / 132, bodyPxH * cellH * 0.42 / 48)
			local sizeCheck = if tinyH then 11 else 14
			local labelSize = if portrait then 11 elseif tinyH then 12 else 16

			for index, id in items do
				local it = catalog.get(id)
				local col = (index - 1) % cols
				local row = math.floor((index - 1) / cols)
				local tx = gX + col * (cellW + colGap)
				local ty = contentTop + row * (cellH + rowGap)
				local eq = equippedId == id
				local viewing = viewId == id
				local itemAvail = isAvailable(id)
				local pending = phase == "pending" and trialState.requested == it.name
				local b = Instance.new("TextButton")
				b.Name = "Tile_" .. id
				b.Position = scale(tx, ty)
				b.Size = scale(cellW, cellH)
				b.Text = ""
				b.AutoButtonColor = false
				b.BorderSizePixel = 0
				b.Selectable = true
				b.Parent = body
				local selection = Instance.new("Frame")
				selection.BackgroundTransparency = 1
				selection.BorderSizePixel = 0
				selection.Size = UDim2.fromScale(1, 1)
				b.SelectionImageObject = selection
				local fillHex, alpha, tileInk
				if eq then
					fillHex, alpha, tileInk = "163540", 0.48, "82EBF7"
				elseif not itemAvail then
					fillHex, alpha, tileInk = "0C1116", 0.24, "6F8496"
				elseif pending then
					fillHex, alpha, tileInk = "282315", 0.08, "F3E6CC"
				else
					fillHex, alpha, tileInk = "07131E", 0.87, "EAF2F8"
				end
				b.BackgroundColor3 = rgb(fillHex)
				b.BackgroundTransparency = alpha
				ui.Corner(b, 3)
				local kindKey = if id == "Knife" or id == "Baton" or id == "Fists" then id else it.kind
				classGlyph(b, kindKey, rgb(tileInk), glyphFactor, 0.5, 0.37)
				local nm = label(ctx, b, string.upper(it.name), 0.025, 0.62, 0.95, 0.34, tileInk, labelSize, true)
				nm.TextTruncate = Enum.TextTruncate.AtEnd
				nm.TextStrokeTransparency = 0.43
				if eq then
					checkMark(b, true, rgb("82EBF7"), sizeCheck, 0.15)
				end
				if not itemAvail then
					lockMark(b, UDim2.fromScale(0.935, 0.08), rgb(tileInk), 0.15)
				elseif pending and not eq then
					flat(b, "PendingMark", 0, 0.955, 1, 0.045, gold)
				elseif viewing and not eq then
					flat(b, "ViewMark", 0, 0.955, 1, 0.045, if itemAvail then "7CE6F3" else "5E7383")
				end
				local restColor = if eq then gold elseif pending then gold elseif viewing then white else "FFFFFF"
				local restTrans = 1
				local stroke = ui.Stroke(b, restColor, restTrans, if viewing then 1.5 else 1)
				ui.Bind(b, function()
					AudioBus.Cue("confirm", "Interface")
					loadoutView[loadoutTab] = id
					if itemAvail and not eq then
						local chosen = selectionPreset(ctx.trialSelection().confirmed)
						chosen.Gun, chosen.Secondary, chosen.Melee, chosen.start =
							catalog.select(id, chosen.Gun, chosen.Secondary, chosen.Melee)
						ctx.actions.trial(chosen, it.name)
					end
					node = 0
					draw()
					if restore or gui.SelectedObject then
						focus(root, "Tile_" .. id)
					end
				end)
				b.SelectionGained:Connect(function()
					stroke.Color = rgb(white)
					stroke.Transparency = 0.05
				end)
				b.SelectionLost:Connect(function()
					stroke.Color = rgb(restColor)
					stroke.Transparency = restTrans
				end)
				b.MouseEnter:Connect(function()
					if gui.SelectedObject ~= b then
						stroke.Color = rgb(white)
						stroke.Transparency = 0.25
					end
				end)
				b.MouseLeave:Connect(function()
					if gui.SelectedObject ~= b then
						stroke.Color = rgb(restColor)
						stroke.Transparency = restTrans
					end
				end)
			end
			if restore then
				focus(root, key)
			end
			return
		end
		-- Independent visual on the opaque armory page, including the licensed
		-- optic artwork where the confirmed build selects it.
		local gunsmithView = weapon.New(body, scale(if portrait then 0.92 else 0.40, if portrait then 0.40 else 0.63))
		gunsmithView.frame.Position = scale(if portrait then 0.04 else 0.285, if portrait then 0.015 else 0.13)
		gunsmithView.frame.BackgroundTransparency = 1
		gunsmithView.setWeapon("ar_01", code)
		gunsmithView.setLow(true)
		gunsmithView.frame.Ambient = rgb("D7E3ED")
		gunsmithView.frame.LightColor = rgb("FFE5C5")
		gunsmithView.rotate(20, 0)
		gunsmithView.setZoom(-80)
		local y = if portrait then 0.45 elseif ctx.layout.height < 540 then 0.025 else 0.075
		local h = if compact then 0.95 elseif portrait then 0.315 else 0.68 - y
		local left = box(body, "Classes", 0.016, y, if compact then 0.257 elseif portrait then 0.465 else 0.19, h)
		local toolsHeight = if node == 1 then math.max(0.13, 44 / math.max(1, pageHeight * h)) else 0.13
		label(ctx, left, arc.nodes[node], 0.06, 0, if node == 1 then 0.35 else 0.88, toolsHeight, muted, 13)
		if node == 1 then
			local function gallery()
				local sheet, pane = modal(ctx, root, "OpticVisuals", 0, if portrait then 660 else 460)
				if not portrait and ctx.textScale() <= 100 then
					local height = math.max(140, root.AbsoluteSize.Y * 0.98)
					pane.Size = UDim2.new(1, 0, 0, height)
					sheet.CanvasSize = UDim2.fromOffset(0, height)
					sheet.ScrollingEnabled = false
				end
				sheet.BackgroundTransparency = 0
				sheet.BackgroundColor3 = rgb("101820")
				sheet.SelectionGroup = true
				body.Visible = false
				sheet.Destroying:Once(function()
					if body.Parent then
						body.Visible = true
					end
				end)
				label(ctx, pane, "OPTIC APPEARANCES", 0.025, 0.012, 0.74, 0.07, white, 26).TextStrokeTransparency = 1
				local banner = label(ctx, pane, "SESSION COSMETICS", 0.025, 0.083, 0.77, 0.06, muted, 13)
				local closeHeight = math.max(0.08, 44 / pane.Size.Y.Offset)
				local close = box(pane, "CloseOpticGallery", 0.81, 0, 0.16, closeHeight, function()
					sheet:Destroy()
					draw()
					focus(root, "OpenOpticGallery")
				end)
				caption(ctx, close, "DONE", white)
				local cards: { [number]: TextButton } = {}
				local captions: { [number]: TextLabel } = {}
				local ready: { [number]: boolean } = {}
				local appearanceOwner = game.Players.LocalPlayer
				local function selectedAppearance(): number
					local v = appearanceOwner:GetAttribute("VFOpticArtVariant")
					return if type(v) == "number"
							and v >= 1
							and v <= 6
						then v
						else (if arc.choice(code, 1) == 1 then 1 else 0)
				end
				local function repaint()
					local choice = selectedAppearance()
					banner.Text = if arc.choice(code, 1) == 0
						then "Choose an appearance; select PRISM REFLEX or WIDE FRAME to display it."
						elseif choice == 0 then "SELECT AN APPEARANCE  /  SESSION ONLY"
						else string.format("SELECTED APPEARANCE %02d  /  SESSION ONLY", choice)
					for i, card in cards do
						local active = i == choice
						card.BackgroundColor3 = rgb(if active then "30404A" else "1B2832")
						local mark = card:FindFirstChild("Selected")
						if mark and mark:IsA("GuiObject") then
							mark.Visible = active
						end
						local outline = card:FindFirstChildOfClass("UIStroke")
						if outline then
							outline.Color = rgb(if active then gold else "435665")
							outline.Transparency = if active then 0 else 0.6
						end
						captions[i].Text = if not ready[i]
							then "NOT AVAILABLE"
							elseif active then "SELECTED"
							else "SELECT"
						captions[i].TextColor3 = rgb(if active then gold else muted)
					end
				end
				local changed = appearanceOwner:GetAttributeChangedSignal("VFOpticArtVariant"):Connect(repaint)
				sheet.Destroying:Once(function()
					changed:Disconnect()
				end)
				local cols = if portrait then 2 else 3
				local rows = math.ceil(6 / cols)
				local cw = 0.95 / cols
				local gridTop = math.max(0.15, closeHeight + 0.012)
				local ch = (0.97 - gridTop) / rows
				for i = 1, 6 do
					local template = game.ReplicatedStorage:FindFirstChild(string.format("VF_Optic_Art_%02d", i))
					local valid = template ~= nil and template:IsA("Model") and template:GetAttribute("ArtOnly") == true
					ready[i] = valid
					local card = box(
						pane,
						"OpticArt_" .. i,
						0.025 + ((i - 1) % cols) * cw,
						gridTop + math.floor((i - 1) / cols) * ch,
						cw - 0.012,
						ch - 0.012,
						function()
							if valid then
								ctx.actions.opticArt(i)
							end
						end,
						i == selectedAppearance()
					)
					card.BackgroundTransparency = 0
					cards[i] = card
					label(ctx, card, string.format("OPTIC %02d", i), 0.045, 0.015, 0.91, 0.14, white, 16).TextStrokeTransparency =
						1
					captions[i] = label(ctx, card, "", 0.045, 0.84, 0.91, 0.15, muted, 13)
					if valid and template and template:IsA("Model") then
						local viewport = Instance.new("ViewportFrame")
						viewport.Name = "LicensedPreview"
						viewport.Position = scale(0.045, 0.15)
						viewport.Size = scale(0.91, 0.68)
						viewport.BackgroundTransparency = 1
						viewport.Ambient = rgb("D7E3ED")
						viewport.LightColor = rgb("FFE5C5")
						viewport.LightDirection = Vector3.new(-1, -1, -1)
						viewport.Parent = card
						local world = Instance.new("WorldModel")
						world.Parent = viewport
						local art = template:Clone()
						art.Parent = world
						for _, visual in art:GetDescendants() do
							if visual:IsA("MeshPart") and string.find(visual.Name, "Lens", 1, true) then
								visual.Color = rgb("B7D7D5")
								visual.Material = Enum.Material.Glass
								visual.Transparency = 0.85
							end
						end
						local center, extent = art:GetBoundingBox()
						art:PivotTo(art:GetPivot() - center.Position)
						local camera = Instance.new("Camera")
						camera.FieldOfView = 34
						local d = math.max(extent.X, extent.Y, extent.Z) * 1.60
						camera.CFrame = CFrame.lookAt(Vector3.new(d * 0.80, d * 0.42, d), Vector3.zero)
						camera.Parent = viewport
						viewport.CurrentCamera = camera
					end
				end
				for i, card in cards do
					card.NextSelectionLeft = cards[i - 1]
					card.NextSelectionRight = cards[i + 1]
					card.NextSelectionUp = cards[i - cols] or close
					card.NextSelectionDown = cards[i + cols]
				end
				repaint()
				focus(sheet, "OpticArt_" .. math.max(1, selectedAppearance()))
			end
			local open = box(left, "OpenOpticGallery", 0.42, 0, 0.55, toolsHeight, gallery)
			caption(ctx, open, "VISUALS  >", gold).TextStrokeTransparency = 1
		end
		local list = Instance.new("ScrollingFrame")
		list.ClipsDescendants = true
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.Position = scale(0.055, toolsHeight)
		list.Size = scale(0.89, 0.97 - toolsHeight)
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
		if compact then
			-- A short landscape screen has room for two rails and the bench.
			-- Keep the socket choices and actions on screen together.
			local actions = flat(body, "Actions", 0.711, y, 0.28, h)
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
					focus(root, "Customize")
				end, false, true),
				"DONE",
				"151A21"
			)
			if restore then
				focus(root, key)
			end
			return
		end
		local x, width = if portrait then 0.51 else 0.792, if portrait then 0.47 else 0.192
		local panel = box(body, "Stats", x, y, width, h * 0.92)
		meters(ctx, panel, code, previous)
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
		local tray = flat(
			body,
			"Equipment",
			if small then 0.017 else 0.153,
			if portrait then 0.79 else 0.70,
			if small then 0.966 else 0.694,
			if portrait then 0.2 else 0.27
		)
		-- tiles so the tray is not a dense five-card strip at 873x484.
		local compactTray = small or ctx.layout.height < 540
		local primary = box(tray, "Primary", 0, 0, if compactTray then 0.58 else 0.264, 1, nil, true)
		local primaryLabel = label(
			ctx,
			primary,
			"PRIMARY  /  " .. primaryInfo.name .. "  /  " .. status,
			0.06,
			0.035,
			0.89,
			0.2,
			if phase == "rejected" then "EB4B4B" elseif phase == "pending" then gold else white,
			15
		)
		primaryLabel.TextTruncate = Enum.TextTruncate.AtEnd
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
			if fieldKitAvailable then catalog.get(preset.Secondary).name else "SPARK / PREVIEW",
			0.06,
			0.76,
			0.88,
			0.19,
			white,
			14
		)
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
		if narrow then 0.574 elseif short then 0.0 else 0.055,
		if narrow then 0.964 elseif short then 0.42 else 0.335,
		if narrow then 0.424 elseif short then 1.0 else 0.91
	)
	local chosen = ctx.profile().operator
	local initialOperator = data.Operator(chosen)
	local starterTab = if initialOperator then initialOperator.starter else true
	local scrollY = 0
	local function render()
		local old = gui.SelectedObject
		local key = if old and old:IsDescendantOf(panel) then old.Name else nil
		panel:ClearAllChildren()
		for i, title in { "STARTERS", "UNLOCKS" } do
			local isStarter = i == 1
			local activeTab = starterTab == isStarter
			local tab = box(
				panel,
				"Group" .. i,
				(i - 1) * 0.51,
				0,
				0.49,
				if compactRoster then 0.20 else 0.1,
				function()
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
				end,
				activeTab
			)
			tab.BackgroundTransparency = 1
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
		local cols = if narrow and not starterTab then 3 elseif starterTab then 2 else 3
		local height = if compactRoster
			then math.max(44, math.floor(hostH * 0.458) - 2)
			elseif narrow then math.clamp(math.floor(hostH * 0.205), 68, 120)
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
			tile.BackgroundTransparency = if active then 0.08 else 0.28
			tile.BackgroundColor3 = rgb(if active then "463522" else "122232")
			flat(tile, "NameBand", 0, 0.735, 1, 0.265, "09121C").BackgroundTransparency = 0.08
			if active then
				local selected = flat(tile, "Active", 0.28, 0.98, 0.44, 0.02, gold)
				selected.Size = UDim2.new(0.44, 0, 0, 2)
			end
			portraitCard(ctx, tile, op)
			if not owned then
				local lock = flat(tile, "Lock", 0.79, 0.138, 0.13, 0.12, "B0BCC3")
				ui.Corner(lock, 2)
				local shackle = flat(lock, "Loop", 0.2, -0.5, 0.6, 0.71)
				ui.Corner(shackle, 6)
				ui.Stroke(shackle, "B0BCC3", 0, 1)
			end
			local name = label(
				ctx,
				tile,
				op.name,
				0.015,
				0.744,
				0.97,
				0.245,
				if active then gold elseif owned then white else muted,
				if compactRoster then 13 else 16,
				true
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
				label(
					ctx,
					bio,
					if op.id == "op_protocol09" then "P-09" else op.name,
					0.02,
					0.08,
					0.39,
					0.84,
					white,
					15,
					true
				)
			else
				label(ctx, bio, string.upper(op.name), 0.04, 0, 0.92, 0.32, white, if short then 21 else 32)
				label(
					ctx,
					bio,
					string.upper(op.collection)
						.. (
							if inspectEcho
								then "  /  PREVIEW"
								elseif owned and chosen ~= ctx.profile().operator then "  /  OWNED"
								else ""
						),
					0.04,
					0.32,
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
				canEquip
			)
			if not canEquip then
				equip.BackgroundTransparency = 1
			end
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
				if equipped
					then "EQUIPPED"
					elseif owned then (if compactRoster then "EQUIP" else "EQUIP OPERATOR")
					else "LOCKED",
				if canEquip then "14181D" elseif equipped then "7CE6F3" elseif stage then gold else muted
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
		flat(body, "Turntable", if narrow then 0 else 0.45, 0, if narrow then 1 else 0.55, if narrow then 0.558 else 1)
	local back =
		box(area, "Back", 0.70, 0, 0.28, if compactRoster then 0.2 elseif narrow then 0.16 else 0.09, ctx.actions.back)
	back.BackgroundTransparency = 1
	backIcon(back)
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
		box(
			area,
			"Rotate",
			if compactRoster then 0.64 elseif narrow then 0.70 else 0.62,
			if compactRoster then 0.78 elseif narrow then 0.80 else 0.88,
			if compactRoster then 0.32 elseif narrow then 0.28 else 0.31,
			if compactRoster then 0.22 elseif narrow then 0.19 else 0.09,
			function()
				ctx.actions.turn(math.pi / 4)
			end
		),
		"ROTATE",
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
