--!strict
-- A pinned inspector and three activation bindings stay accessible while the grid scrolls.
local Rewards = require(game.ReplicatedStorage.shared.RewardSelection)
local Art = require(script.Parent.Parent.HudArt)
local player = game.Players.LocalPlayer
local ice, white, gold = "79E3ED", "F3F7F8", "FFB34A"
local function gradient(node: GuiObject, from: string, to: string)
	local shade = Instance.new("UIGradient")
	shade.Rotation = 76
	shade.Color = ColorSequence.new(Color3.fromHex(from), Color3.fromHex(to))
	shade.Parent = node
	return shade
end
return function(
	ctx: any,
	body: Frame,
	width: number,
	height: number,
	top: number,
	portrait: boolean,
	scroll: number,
	chosen: number,
	order: string?,
	editable: boolean,
	h: Humanoid?,
	score: number,
	stamp: number,
	flat: any,
	label: any,
	button: any,
	choose: (number) -> ()
)
	local bySlot, byReward = Rewards.Indices(order)
	local available = math.max(100, height - top - 6)
	local inspectorH = if portrait then math.floor(available * 0.45) else available
	local listH = if portrait then available - inspectorH - 6 else available
	local right = if portrait then 0.01 else 0.655
	local leftW = if portrait then 0.98 else 0.63
	local rightW = 0.99 - right
	local paneW = width * rightW
	local narrow = inspectorH < 330
	local gap = if width > 950 then 6 else 4
	local columns = math.clamp(math.floor((width * leftW) / (104 * math.max(1, ctx.textScale() / 100))), 2, 6)
	local cellW = math.floor((width * leftW - 7) / columns) - gap
	local rows = math.ceil(#Rewards.DisplayOrder / columns)
	local rowH = math.clamp(math.floor((listH + gap) / rows) - gap, if width < 900 then 80 else 92, 174)
	local canvas = rows * (rowH + gap) - gap
	local list = Instance.new("ScrollingFrame")
	list.Name = "RewardList"
	list.Size = UDim2.new(leftW, 0, 0, listH)
	list.Position = UDim2.new(0.01, 0, 0, top)
	list.BorderSizePixel = 0
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = Color3.fromHex(gold)
	list.CanvasSize = UDim2.fromOffset(0, canvas)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = body
	local preview = flat(
		body,
		"RewardPreview",
		right,
		(if portrait then top + listH + 6 else top) / height,
		rightW,
		inspectorH / height,
		"FFFFFF"
	)
	-- The lobby camera needs a nonzero target on the reward page.
	flat(preview, "RewardStage", 0, 0, 1, 1)
	gradient(preview, "293B47", "09101B")
	flat(preview, "Edge", 0, 0, 1, 0, "FFAD3C").Size = UDim2.new(1, 0, 0, 2)
	local slotH = math.clamp(math.floor(inspectorH * 0.21), 44, 96)
	local slotY = inspectorH - slotH - 5
	local slots = {}
	local indicators = {}
	local highlights = {}
	local tab = body:FindFirstChild("Tab_Rewards") :: GuiObject
	local tiles = {}
	local pick = table.find(Rewards.DisplayOrder, chosen) or 1
	local function art(parent: Instance, index: number, x: number, y: number, size: number)
		local pos = flat(parent, "Model", x, y, 0, 0)
		Art.icon(pos, Rewards.names[index], 0, 0, Art.white, size / 42)
		-- Render viewports at the actual tile resolution instead of enlarging a HUD-sized texture.
		local frame = pos:FindFirstChild(Rewards.names[index]) :: Frame
		frame.UIScale.Scale = 1
		frame.Size = UDim2.fromOffset(size, size)
	end
	local function text(
		parent: Instance,
		value: string,
		x: number,
		y: number,
		w: number,
		hh: number,
		color: string,
		size: number,
		center: boolean?
	)
		local t = label(ctx, parent, value, x, y, w, hh, color, size, center)
		t.TextSize = math.min(t.TextSize, math.floor(hh * (if parent == preview then inspectorH else rowH) * 0.85))
		return t
	end
	local function state(index: number)
		local binding = byReward[index]
		if not binding then
			return ""
		end
		if h then
			return Rewards.State(score, index, h:GetAttribute("VFTier" .. binding), stamp)
		end
		return "S" .. binding
	end
	for slot, index in bySlot do
		local b = button(
			preview,
			"EquippedRewardSlot_" .. slot,
			0.025 + (slot - 1) * 0.32,
			slotY / inspectorH,
			0.31,
			slotH / inspectorH,
			function()
				if editable and chosen ~= index and order == player:GetAttribute("VFRewardSlots") then
					ctx.actions.selectRewards(Rewards.Move(order, chosen, slot))
				end
			end
		)
		slots[slot] = b
		b.BackgroundTransparency = 0.04
		b.BackgroundColor3 = Color3.fromHex("263746")
		b.Selectable = editable
		b.Active = editable
		art(b, index, 0.61, 0.5, math.min(slotH * 0.94, paneW * 0.22))
		label(ctx, b, tostring(slot), 0, 0, 0.29, 1, ice, if narrow then 16 else 23, true)
		indicators[slot] = flat(b, "Equipped", 0, 0.95, 1, 0.05, gold)
	end
	local function previewSelection(n: number)
		chosen = Rewards.DisplayOrder[n]
		for i, update in highlights do
			update(i == n)
		end
		tab.NextSelectionDown = tiles[n]
		for slot, b in slots do
			local active = bySlot[slot] == chosen
			b.BackgroundColor3 = Color3.fromHex(if active then "644021" else "263746")
			indicators[slot].Visible = active
			b.NextSelectionUp = tiles[n]
			b.NextSelectionLeft = slots[slot - 1] or tiles[n]
			b.NextSelectionRight = slots[slot + 1]
		end
		for _, child in preview:GetChildren() do
			if child.Name == "Model" or child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local heroH = math.max(28, slotY - (if narrow then 104 else 151))
		local mid = heroH / inspectorH
		art(preview, chosen, 0.5, mid / 2, math.min(heroH, paneW * 0.94))
		local titleH = (if narrow then 23 else 36) / inspectorH
		local title =
			text(preview, Rewards.names[chosen], 0.04, mid, 0.92, titleH, white, if narrow then 21 else 30, true)
		title.TextSize = math.min(title.TextSize, math.floor(paneW * 1.49 / #title.Text))
		local info = (if h then score .. " / " else "")
			.. Rewards.cost[chosen]
			.. " PTS    /    "
			.. (Rewards.duration[chosen] + (if chosen == 2 then 2 else 0))
			.. " SEC"
		local smallH = (if narrow then 18 else 26) / inspectorH
		text(preview, info, 0.01, mid + titleH, 0.98, smallH, gold, if narrow then 14 else 18, true)
		local hint = label(
			ctx,
			preview,
			Rewards.description[chosen],
			0.05,
			mid + titleH + smallH,
			0.90,
			slotY / inspectorH - mid - titleH - smallH * 2,
			"D3E3ED",
			if narrow then 15 else 19,
			true
		)
		hint.TextWrapped = true
		hint.TextSize = math.min(hint.TextSize, if narrow then 15 else 20)
		local prompt = if not editable then "EQUIPPED" elseif byReward[chosen] then "SWAP WITH SLOT" else "EQUIP TO SLOT"
		text(preview, prompt, 0, slotY / inspectorH - smallH, 1, smallH, ice, if narrow then 13 else 16, true)
	end
	for n, index in Rewards.DisplayOrder do
		local row = math.floor((n - 1) / columns)
		local col = (n - 1) % columns
		local b = button(list, "RewardTile_" .. index, 0, 0, 1, 1, function()
			if chosen ~= index then
				choose(index)
				previewSelection(n)
			end
		end)
		tiles[n] = b
		b.Size = UDim2.fromOffset(cellW, rowH)
		b.Position = UDim2.fromOffset(col * (cellW + gap), row * (rowH + gap))
		local back = flat(b, "Surface", 0, 0, 1, 1, "FFFFFF")
		local shade = gradient(back, "2B3C49", "0A121C")
		local border = Instance.new("UIStroke")
		border.Color = Color3.fromHex(gold)
		border.Thickness = 2
		border.Enabled = false
		border.Parent = back
		local points = text(b, tostring(Rewards.cost[index]), 0.055, 0.01, 0.51, 0.21, gold, if narrow then 13 else 16)
		if byReward[index] then
			local badge = text(b, state(index), 0.39, 0.01, 0.55, 0.21, ice, if h then 12 else 15)
			badge.TextXAlignment = Enum.TextXAlignment.Right
			badge.TextSize = math.min(badge.TextSize, math.floor(cellW * 0.155))
		end
		points.TextSize = math.min(points.TextSize, math.floor(cellW * 0.17))
		art(b, index, 0.5, 0.47, math.min(rowH * 0.8, cellW * 0.95))
		local name = text(b, Rewards.names[index], 0.02, 0.77, 0.96, 0.22, white, if narrow then 14 else 17, true)
		name.TextSize = math.min(name.TextSize, math.floor(cellW * 1.45 / #name.Text))
		highlights[n] = function(selected: boolean)
			if selected == border.Enabled then
				return
			end
			border.Enabled = selected
			name.TextColor3 = Color3.fromHex(if selected then gold else white)
			shade.Color = ColorSequence.new(
				Color3.fromHex(if selected then "925929" else "2B3C49"),
				Color3.fromHex(if selected then "382517" else "0A121C")
			)
		end
	end
	previewSelection(pick)
	for n, tile in tiles do
		tile.NextSelectionUp = tiles[n - columns] or tab
		tile.NextSelectionDown = tiles[n + columns] or (if editable then slots[1] else nil)
		tile.NextSelectionLeft = if n % columns == 1 then nil else tiles[n - 1]
		tile.NextSelectionRight = if n % columns == 0 or not tiles[n + 1]
			then (if editable then slots[1] else nil)
			else tiles[n + 1]
	end
	local y = math.floor((pick - 1) / columns) * (rowH + gap)
	list.CanvasPosition = Vector2.new(
		0,
		math.clamp(
			math.clamp(scroll, math.max(0, y + rowH - listH), math.max(y, y + rowH - listH)),
			0,
			math.max(0, canvas - listH)
		)
	)
end
