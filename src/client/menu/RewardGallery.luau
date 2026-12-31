--!strict
-- A compact pinned preview dock and three activation bindings leave the
-- operator opening clear while the reward grid scrolls.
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
	local splitGap = if portrait then 6 else 0

	-- The left grid stops before the horizontal backdrop break. On landscape
	-- screens the right pane stays transparent above the dock so the live
	-- operator remains visible; RewardStage names that clear opening.
	local leftX = 0.008
	local leftW: number
	local right: number
	local rightW: number
	if portrait then
		leftW = 0.984
		right = 0.008
		rightW = 0.984
	else
		if width >= 1500 then
			rightW = 0.405
		elseif width >= 900 then
			rightW = 0.42
		else
			rightW = 0.415
		end
		right = 1 - leftX - rightW
		leftW = right - leftX - 0.012
	end
	local previewW = width * rightW
	local textLevel = math.max(1, ctx.textScale() / 100)
	local compactDock = previewW < 460
	-- On very short landscape windows or tiny portrait phones the normal dock
	-- would leave almost no live operator opening. Collapse it to name, cost
	-- and slots, keeping the 44 px targets and the description present on
	-- regular phone landscape.
	local denseDock = (not portrait and available < 220) or (portrait and available < 300)
	local showDescription = not denseDock
	local dockPad = math.clamp(math.floor(previewW * 0.022), 8, 16)
	local dockPadY = if denseDock then 4 elseif compactDock then 6 else 8
	local slotGap = if previewW < 420 then 5 else 8
	local slotH = math.clamp(math.floor((if compactDock then 46 else 50) * (1 + (textLevel - 1) * 0.2)), 44, 56)
	local dockGrow = if denseDock then 1 + (textLevel - 1) * 0.2 else 1 + (textLevel - 1) * 0.35
	local titleH = math.ceil((if compactDock then 20 else 26) * dockGrow)
	local metaH = math.ceil((if compactDock then 15 else 17) * dockGrow)
	local lineGap = if denseDock then 0 elseif compactDock then 1 else 2
	local slotGapY = if denseDock then 4 elseif compactDock then 5 else 6
	-- Use the summary band for a larger cutout. Keep the operator opening clear.
	local feature = if previewW >= 430 and not denseDock then math.min(106, math.floor(previewW * 0.19)) else 0
	local textW = previewW - dockPad * 2 - feature
	-- Descriptions can wrap to two lines. Reserve that space at 100% and grow
	-- it with accessibility text instead of shrinking the words to fit.
	local descIdealH = if not showDescription
		then 0
		else math.ceil(
			(if compactDock then 30 else 38) * (if compactDock then 1 + (textLevel - 1) * 0.5 else textLevel)
		)
	if showDescription and compactDock and textW < 300 then
		-- The narrowest phones can need three wrapped lines even at 100% text.
		descIdealH = math.max(descIdealH, 40)
	end
	local descMinH = if not showDescription
		then 0
		else math.ceil((if compactDock then 26 else 30) * (1 + (textLevel - 1) * 0.5))
	local summaryBaseH = titleH + metaH + lineGap
	local minDockH = dockPadY * 2 + summaryBaseH + descMinH + slotGapY + slotH
	local desiredDockH = dockPadY * 2 + summaryBaseH + descIdealH + slotGapY + slotH

	local gridPad = if width >= 900 then 7 else 4
	local gap = if width >= 900 then 6 else 4
	local maxColumns = if portrait then (if width >= 700 then 6 else 5) elseif width < 1300 then 5 else 6
	local target = if portrait
		then 110
		elseif width >= 1500 then 150
		elseif width >= 1300 then 135
		elseif width >= 900 then 96
		else 104
	local columns = math.clamp(math.floor((width * leftW + gap) / (target + gap)), 2, maxColumns)
	local cellW = math.max(56, math.floor((width * leftW - gridPad) / columns) - gap)
	local rows = math.ceil(#Rewards.DisplayOrder / columns)
	local rowMin = math.round((if width < 900 then 86 else 96) * math.min(1.3, textLevel))
	if portrait then
		-- Tiny portrait screens must still leave a readable operator strip; cap
		-- the preferred row height instead of letting the dock consume it.
		rowMin = math.min(rowMin, math.max(44, available - splitGap - desiredDockH - 36))
	end

	local previewH = available
	local listH = available
	if portrait then
		-- Keep the dock intact and a clear strip for the operator while leaving
		-- at least one complete, comfortable grid row visible.
		local stageWanted = math.min(140, math.max(72, math.floor(available * 0.26)))
		local gridMin = rowMin
		if available >= splitGap + desiredDockH + 72 + rowMin * 2 + gap then
			gridMin = rowMin * 2 + gap
		end
		local maxPreview = math.max(1, available - splitGap - gridMin)
		local targetPreview = math.min(300, math.max(math.floor(available * 0.44), desiredDockH + stageWanted))
		previewH = math.clamp(targetPreview, math.min(minDockH, maxPreview), maxPreview)
		listH = math.max(0, available - previewH - splitGap)
	end
	local previewTop = if portrait then top + listH + splitGap else top
	local rowH = math.clamp(math.floor((listH + gap) / rows) - gap, rowMin, 174)
	local canvas = rows * (rowH + gap) - gap

	local list = Instance.new("ScrollingFrame")
	list.Name = "RewardList"
	list.Size = UDim2.new(leftW, 0, 0, listH)
	list.Position = UDim2.new(leftX, 0, 0, top)
	list.BorderSizePixel = 0
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = Color3.fromHex(gold)
	list.CanvasSize = UDim2.fromOffset(0, canvas)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = body

	local preview = flat(body, "RewardPreview", right, previewTop / height, rightW, previewH / height)
	local dockH = math.min(desiredDockH, previewH)
	local summaryH = math.max(0, dockH - dockPadY * 2 - slotGapY - slotH)
	local descH = if showDescription then math.max(12, math.min(descIdealH, summaryH - summaryBaseH)) else 0
	local stageH = math.max(0, previewH - dockH)
	local stage = flat(preview, "RewardStage", 0, 0, 1, stageH / previewH)
	stage.BackgroundTransparency = 1
	local dock = flat(preview, "RewardDock", 0, stageH / previewH, 1, dockH / previewH, "FFFFFF")
	dock.BackgroundTransparency = 0.12
	gradient(dock, "172630", "080F17")
	local edge = flat(dock, "Edge", 0, 0, 1, 0, "FFAD3C")
	edge.Size = UDim2.new(1, 0, 0, 2)

	local slotW = math.floor((previewW - dockPad * 2 - slotGap * 2) / 3)
	local slotY = stageH + dockH - dockPadY - slotH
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
	local function fit(t: TextLabel, capWidth: number, capHeight: number, minimum: number)
		t.TextSize = math.max(minimum, math.min(t.TextSize, math.floor(capHeight * 0.85), math.floor(capWidth)))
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
	local function wrappedLines(value: string, widthPx: number, size: number): number
		local capacity = math.max(1, widthPx / math.max(1, size * 0.60))
		local lines, used = 1, 0
		for word in string.gmatch(value, "%S+") do
			local length = #word
			if used > 0 and used + 1 + length > capacity then
				lines += 1
				used = length
			else
				used += (if used > 0 then 1 else 0) + length
			end
		end
		return lines
	end

	for slot, index in bySlot do
		local b, cursor = button(
			preview,
			"EquippedRewardSlot_" .. slot,
			(dockPad + (slot - 1) * (slotW + slotGap)) / previewW,
			slotY / previewH,
			slotW / previewW,
			slotH / previewH,
			function()
				if editable and chosen ~= index and order == player:GetAttribute("VFRewardSlots") then
					ctx.actions.selectRewards(Rewards.Move(order, chosen, slot))
				end
			end
		)
		slots[slot] = b
		cursor.Thickness = 2
		cursor.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		b.BackgroundTransparency = 0.06
		b.BackgroundColor3 = Color3.fromHex("263746")
		b.Selectable = editable
		b.Active = editable
		art(b, index, 0.64, 0.5, math.min(slotH * 0.86, slotW * 0.44, 44))
		local number = label(ctx, b, tostring(slot), 0.02, 0, 0.30, 0.9, ice, if compactDock then 18 else 24, true)
		number.TextSize = math.max(12, math.min(number.TextSize, math.floor(slotH * 0.62)))
		indicators[slot] = flat(b, "Equipped", 0, 0.94, 1, 0.06, gold)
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
		for _, child in dock:GetChildren() do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local previous = dock:FindFirstChild("Model")
		if previous then
			previous:Destroy()
		end
		if feature > 0 then
			art(
				dock,
				chosen,
				(dockPad + feature * 0.46) / previewW,
				(dockPadY + summaryH * 0.5) / dockH,
				math.min(summaryH, feature - 5)
			)
		end
		local textX = (dockPad + feature) / previewW
		local promptReserve = if compactDock
			then math.max(38, math.floor(textW * 0.22))
			else math.max(92, math.floor(textW * 0.32))
		local titleWpx = textW - promptReserve - 8
		local promptWpx = promptReserve
		local title = label(
			ctx,
			dock,
			Rewards.names[chosen],
			textX,
			dockPadY / dockH,
			titleWpx / previewW,
			titleH / dockH,
			white,
			if compactDock then 17 else 22,
			false
		)
		title.Name = "PreviewTitle"
		fit(title, titleWpx / math.max(1, #title.Text * 0.58), titleH, 12)
		local prompt = if compactDock
			then (if not editable then "SLOTS" elseif byReward[chosen] then "SWAP" else "EQUIP")
			else (if not editable
				then "EQUIPPED SLOTS"
				elseif byReward[chosen] then "SWAP WITH SLOT"
				else "EQUIP TO SLOT")
		local promptLabel = label(
			ctx,
			dock,
			prompt,
			(dockPad + feature + titleWpx + 8) / previewW,
			dockPadY / dockH,
			promptWpx / previewW,
			titleH / dockH,
			ice,
			if compactDock then 12 else 14,
			false
		)
		promptLabel.Name = "PreviewPrompt"
		promptLabel.TextXAlignment = Enum.TextXAlignment.Right
		fit(promptLabel, promptWpx / math.max(1, #prompt * 0.58), titleH, 12)
		local info = (if h then tostring(score) .. " / " else "")
			.. tostring(Rewards.cost[chosen])
			.. (if compactDock then " PTS / " else " PTS  /  ")
			.. tostring(
				Rewards.duration[chosen]
					+ (if chosen == 2 and (not h or h:GetAttribute("VFPerk2") == "RELAY") then 2 else 0)
			)
			.. " SEC"
		local meta = label(
			ctx,
			dock,
			info,
			textX,
			(dockPadY + titleH) / dockH,
			textW / previewW,
			metaH / dockH,
			gold,
			if compactDock then 14 else 16,
			false
		)
		meta.Name = "PreviewMeta"
		fit(meta, textW / math.max(1, #info * 0.58), metaH, 12)
		if showDescription then
			local hint = label(
				ctx,
				dock,
				Rewards.description[chosen],
				textX,
				(dockPadY + titleH + metaH + lineGap) / dockH,
				textW / previewW,
				descH / dockH,
				"D3E3ED",
				if compactDock then 15 else 19,
				false
			)
			hint.Name = "PreviewDescription"
			hint.TextWrapped = true
			hint.TextXAlignment = Enum.TextXAlignment.Left
			hint.TextYAlignment = Enum.TextYAlignment.Top
			local descriptionSize = 11
			for candidate = hint.TextSize, 11, -1 do
				if wrappedLines(hint.Text, textW, candidate) * candidate * 1.17 <= descH then
					descriptionSize = candidate
					break
				end
			end
			hint.TextSize = descriptionSize
		end
	end

	for n, index in Rewards.DisplayOrder do
		local row = math.floor((n - 1) / columns)
		local col = (n - 1) % columns
		local b, focusStroke = button(list, "RewardTile_" .. index, 0, 0, 1, 1, function()
			if chosen ~= index then
				choose(index)
				previewSelection(n)
			end
		end)
		tiles[n] = b
		-- The white gamepad cursor must stay visible outside the amber selection border.
		focusStroke.Thickness = 2
		focusStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		b.SelectionGained:Connect(function()
			local y = row * (rowH + gap)
			local topVisible = list.CanvasPosition.Y
			if y < topVisible or y + rowH > topVisible + listH then
				list.CanvasPosition = Vector2.new(
					0,
					math.clamp(if y < topVisible then y else y + rowH - listH, 0, math.max(0, canvas - listH))
				)
			end
		end)
		b.Size = UDim2.fromOffset(cellW, rowH)
		b.Position = UDim2.fromOffset(col * (cellW + gap), row * (rowH + gap))
		local back = flat(b, "Surface", 0, 0, 1, 1, "FFFFFF")
		back.Position = UDim2.fromOffset(2, 2)
		back.Size = UDim2.new(1, -4, 1, -4)
		local shade = gradient(back, "24313D", "080E16")
		local border = Instance.new("UIStroke")
		border.Color = Color3.fromHex(gold)
		border.Thickness = 2
		border.Enabled = false
		border.Parent = back
		local long = #Rewards.names[index] * 11 * 0.58 > cellW * 0.94
		local metaY = 0.018
		local nameY = if long then 1 - 29 / rowH else 0.78
		local metaPx = math.clamp(
			math.ceil((if width < 900 then 17 else 22) * textLevel),
			16,
			math.min(32, math.floor(rowH * 0.22))
		)
		local metaFrac = metaPx / rowH
		local metaBottom = metaY * rowH + metaPx
		local nameTop = nameY * rowH
		local artZoneH = math.max(20, nameTop - metaBottom - 1)
		-- Wide silhouettes can use the shoulders below the two corner labels.
		local wide = index == 5 or index == 7 or index == 8 or index == 9 or index == 11 or index == 12 or index == 16
		local artSize = math.min(artZoneH * (if wide then 1.45 else 1.04), cellW * 0.92)
		local artY = (metaBottom + nameTop) / (2 * rowH)
		local points = label(
			ctx,
			b,
			tostring(Rewards.cost[index]),
			0.055,
			metaY,
			0.42,
			metaFrac,
			gold,
			if width < 900 then 13 else 16,
			false
		)
		points.Name = "Cost"
		fit(points, cellW * 0.42 / math.max(1, #points.Text * 0.58), metaPx, 11)
		if byReward[index] then
			local badge = label(ctx, b, state(index), 0.48, metaY, 0.475, metaFrac, ice, if h then 12 else 15, false)
			badge.Name = "State"
			badge.TextXAlignment = Enum.TextXAlignment.Right
			fit(badge, cellW * 0.475 / math.max(1, #badge.Text * 0.58), metaPx, 11)
		end
		art(b, index, 0.5, artY, artSize)
		local name = label(
			ctx,
			b,
			Rewards.names[index],
			0.03,
			nameY,
			0.94,
			if long then 28 / rowH else 0.20,
			white,
			if width < 900 then 14 else 17,
			true
		)
		name.Name = "Name"
		fit(name, cellW * 0.94 / math.max(1, #name.Text * 0.58), rowH * 0.20, 11)
		name.TextWrapped = long
		name.TextTruncate = Enum.TextTruncate.AtEnd
		highlights[n] = function(selected: boolean)
			if selected == border.Enabled then
				return
			end
			border.Enabled = selected
			name.TextColor3 = Color3.fromHex(if selected then gold else white)
			shade.Color = ColorSequence.new(
				Color3.fromHex(if selected then "825327" else "24313D"),
				Color3.fromHex(if selected then "291F18" else "080E16")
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
