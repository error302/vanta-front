--!strict
-- One scene for browsing and voting. The gallery never predicts a match result.
local rs = game:GetService("ReplicatedStorage")
local player = game.Players.LocalPlayer
local C = require(script.Parent.Components)
local Q = require(script.Parent.QuickPlay)
local theme = require(rs.shared.Config.MenuTheme)
local art = require(rs.shared.Config.BrandAssets).MapImages
local maps = require(rs.shared.MapRotationConfig)

local colors = theme.Color
local amber = "FFBB52"
local hex = Color3.fromHex
local offset = UDim2.fromOffset

local function shade(host: Instance, angle: number, points: { number })
	local wash = C.Frame(host, { size = UDim2.fromScale(1, 1), color = "040A12" })
	local grad = Instance.new("UIGradient")
	local keys = {}
	for i, v in points do
		table.insert(keys, NumberSequenceKeypoint.new((i - 1) / (#points - 1), v))
	end
	grad.Rotation = angle
	grad.Transparency = NumberSequence.new(keys)
	grad.Parent = wash
end

local function photo(host: Instance): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Arena"
	image.Size = UDim2.fromScale(1, 1)
	image.ScaleType = Enum.ScaleType.Crop
	image.BackgroundTransparency = 1
	image.Parent = host
	return image
end

local function imageFor(id: string): string
	local asset = art[id]
	return if asset and asset > 0 then "rbxassetid://" .. tostring(asset) else ""
end

local function subtle(b: TextButton)
	b.BackgroundTransparency = 1
	local border = b:FindFirstChildOfClass("UIStroke")
	if border then
		border.Transparency = 1
	end
end

local function spotlight(b: TextButton, change: () -> ())
	b.MouseEnter:Connect(change)
	b.SelectionGained:Connect(change)
end

return function(parent: Instance, ctx: any, rebuild: () -> (), options: any)
	local w, h = options.width, options.height
	local queued = options.queued
	local token = player:GetAttribute("VFVoteId")
	local compact = h < 390 or w < 790
	local tiny = w < 605
	local pad = math.clamp(math.floor(math.min(w * 0.036, h * 0.067)), 10, 72)
	local gap = if compact then 5 else 10
	local rail = math.clamp(math.floor(w * 0.375), if tiny then 186 else 245, 480)
	local right = math.min(w - rail - 3 * pad, math.floor(math.min(960, w * 0.53)))
	local mapX = w - pad - right
	local header = if compact then 44 else 54

	local bottom = h - (if h <= 300 then 8 else pad)
	local small = if compact then 12 else math.clamp(math.round(h * 0.021), 14, 18)
	local view = C.Frame(parent, { name = "PlaylistOverlay", size = UDim2.fromScale(1, 1), transparency = 1 })
	view.Active = true
	local bleed = C.Frame(
		view,
		{ name = "Scene", position = offset(-110, -114), size = UDim2.new(1, 220, 1, 188), color = "091624" }
	)
	local image = photo(bleed)
	image.ImageColor3 = hex("E2EBF5")
	shade(bleed, 0, { 0, 0.02, 0.13, 0.62, 0.99, 1, 0.83 })
	shade(bleed, 90, { 0.02, 0.48, 0.96, 0.91, 0.47, 0.06, 0 })
	local reduced = game:GetService("GuiService").ReducedMotionEnabled
		or player:GetAttribute("VFReducedMotion") == true
		or ctx.lowGraphics
	local function typeLine(
		name: string,
		txt: string,
		x: number,
		y: number,
		width: number,
		height: number,
		size: number,
		ink: string
	)
		return C.Label(view, {
			name = name,
			text = txt,
			position = offset(x, y),
			size = offset(width, height),
			textSize = size,
			font = theme.Font.Display,
			color = ink,
			truncate = Enum.TextTruncate.AtEnd,
		})
	end
	local function link(
		name: string,
		txt: string,
		x: number,
		y: number,
		width: number,
		disabled: boolean,
		action: () -> ()
	)
		local button = C.Button(view, {
			name = name,
			text = txt,
			position = offset(x, y),
			size = offset(width, 44),
			textSize = small,
			disabled = disabled,
			strokeOnlyHover = true,
			accent = amber,
			onActivate = action,
		})
		subtle(button)
		return button
	end
	local top = if compact then 0 else math.floor(pad * 0.45)
	local backW = if queued then 64 else 44
	link("ClosePlaylist", if queued then "LEAVE" else "BACK", pad, top, backW, false, function()
		if queued then
			ctx.actions.queue("cancel", token)
		else
			ctx.state.playlistExpanded = false
			rebuild()
		end
	end)
	local title = typeLine(
		"PlaylistTitle",
		if queued then "FINDING PLAYERS" elseif options.quick then "QUICK PLAY" else "PLAY",
		pad + backW + 6,
		top,
		math.max(rail - backW - 6, w * 0.5 - backW - pad),
		44,
		if tiny then 17 elseif compact then 22 else 32,
		colors.Text
	)
	title.FontFace = C.Face(Enum.FontWeight.Heavy)
	local navW = if tiny then 78 elseif compact then 100 else 140
	local function selectDestination(id: string)
		ctx.state.selectedArena = nil
		ctx.state.deployMap = id
		ctx.state.playlistExpanded = false
		rebuild()
	end
	if queued then
		link("PlaylistLoadout", "LOADOUT", w - pad - navW, top, navW, false, function()
			ctx.actions.navigate("loadout")
		end)
	else
		local join = options.live and maps.Get(rs:GetAttribute("VFRotationMap"))
		link(
			"Map_DeadHarbor",
			if join then "JOIN MATCH" else "SOLO RELAY",
			w - pad - 2 * navW - gap,
			top,
			navW,
			not options.solo,
			function()
				if join then
					ctx.state.playlistExpanded = false
					ctx.state.selectedArena = nil
					ctx.state.deployMap = "DeadHarbor"
					ctx.actions.deploy("DeadHarbor")
				else
					selectDestination("DeadHarbor")
				end
			end
		)
		link("Map_TrainingFacility", "PRACTICE", w - pad - navW, top, navW, not options.range, function()
			selectDestination("TrainingFacility")
		end)
	end
	local topY = top + header
	local start = topY + math.clamp(math.floor((h - 620) * 0.18), 0, 96)
	local dock = C.Frame(
		view,
		{ name = "FilterRail", transparency = 1, size = offset(rail, bottom - start), position = offset(pad, start) }
	)
	local refreshBallot
	if queued and token then
		refreshBallot = Q.Ballot(dock, ctx, rail, options.mode, token)
	elseif options.quick then
		local plan = Q.Layout(rail, bottom - start, ctx.textScale())
		local scroll = Instance.new("ScrollingFrame")
		scroll.Name = "PlaylistScroll"
		scroll.Position = offset(0, plan.top)
		scroll.Size = offset(rail, plan.window)
		scroll.CanvasSize = offset(0, plan.height)
		scroll.BorderSizePixel = 0
		scroll.BackgroundTransparency = 1
		scroll.ScrollBarThickness = if plan.height > plan.window then 2 else 0
		scroll.ScrollBarImageColor3 = hex(amber)
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.Parent = dock
		local ui = Q.Mount(scroll, ctx, rail, dock, plan)
		for _, row in ui.rows do
			subtle(row)
			local wash =
				C.Frame(row, { name = "FocusWash", size = UDim2.fromScale(1, 1), color = amber, transparency = 0.86 })
			wash.Visible = false
			row.MouseEnter:Connect(function()
				wash.Visible = true
			end)
			row.MouseLeave:Connect(function()
				wash.Visible = false
			end)
			row.SelectionGained:Connect(function()
				wash.Visible = true
				local y = row.Position.Y.Offset
				local old = scroll.CanvasPosition.Y
				scroll.CanvasPosition = Vector2.new(0, math.clamp(old, y + row.Size.Y.Offset - plan.window, y))
			end)
			row.SelectionLost:Connect(function()
				wash.Visible = false
			end)
		end
		subtle(ui.all)
		subtle(ui.clear)
		ui.find.FontFace = C.Face(Enum.FontWeight.Heavy)
		for i = 0, 2 do
			C.Frame(ui.find, {
				color = "996125",
				size = offset(2, math.floor(plan.footer * 0.44)),
				position = offset(12 + i * 5, math.floor(plan.footer * 0.28)),
				transparency = 0.27,
			}).Rotation =
				18
		end
	else
		typeLine(
			"Session",
			if options.live then "MATCH IN PROGRESS" elseif options.solo then "SOLO PLAY" else "ARENA IN USE",
			pad,
			start + 8,
			rail,
			42,
			if compact then 18 else 26,
			amber
		)
	end

	local pool = {}
	if queued then
		for _, key in { "VFVoteA", "VFVoteB" } do
			local map = maps.Get(rs:GetAttribute(key))
			if map then
				table.insert(pool, map)
			end
		end
	elseif options.explore then
		pool = maps.List()
	end
	local cols = math.max(1, #pool)
	local cardW = math.floor((right - (cols - 1) * gap) / cols)
	local cardH =
		math.max(44, math.min(math.floor(cardW * 0.68), math.floor(h * (if queued then 0.22 else 0.155)), 154))
	local origin = bottom - (if #pool > 0 then cardH else 0)
	local font = math.clamp(math.floor(math.min(right * 0.103, h * 0.092)), 22, 78)
	local legendH = if compact then 18 else 26
	local y = origin - font - legendH - gap
	local legend = typeLine("GalleryTitle", "", mapX, y - legendH, right, legendH, small, amber)
	local location = typeLine("ArenaName", "", mapX, y, right, font + math.floor(font * 0.16), font, colors.Text)
	location.FontFace = C.Face(Enum.FontWeight.Heavy)
	local cards = {}
	local activeId = ""
	local transition: Tween? = nil
	local function show(entry: any)
		if not entry or entry.id == activeId then
			return
		end
		activeId = entry.id
		image.Image = imageFor(entry.id)
		location.Text = string.upper(entry.name)
		if not queued then
			local kind = if options.live then "LIVE MATCH" elseif options.explore then "SOLO MAPS" else "ARENA"
			legend.Text = kind .. "    /    " .. string.upper(entry.environment)
		end
		if not reduced then
			if transition then
				transition:Cancel()
			end
			image.ImageTransparency = 0.34
			transition = game:GetService("TweenService")
				:Create(image, TweenInfo.new(0.24, Enum.EasingStyle.Quad), { ImageTransparency = 0 })
			transition:Play()
		end
		for id, card in cards do
			card.photo.ImageColor3 = hex(if id == activeId then "FFFFFF" else "8C9CAE")
			card.mark.Visible = id == activeId
		end
	end
	for i, entry in pool do
		local b = C.Button(view, {
			name = "Gallery_" .. entry.id,
			text = "",
			size = offset(cardW, cardH),
			position = offset(mapX + (i - 1) * (cardW + gap), origin),
			accent = amber,
			strokeOnlyHover = true,
			onActivate = function()
				if queued and token then
					ctx.actions.vote(token, entry.id)
				elseif options.explore then
					ctx.state.playlistExpanded = false
					ctx.state.deployMap = "DeadHarbor"
					ctx.state.selectedArena = if entry.id == "DeadHarbor" then nil else entry.id
					rebuild()
				end
			end,
		})
		subtle(b)
		local img = photo(b)
		img.Image = imageFor(entry.id)
		shade(b, 90, { 1, 0.92, 0.06 })
		local caption = C.Label(b, {
			name = "MapName",
			text = string.upper(entry.name),
			size = UDim2.new(1, -10, 0, small + 6),
			position = UDim2.new(0, 5, 1, -small - 9),
			textSize = if cardW < 92 then 11 elseif cardW < 130 then 12 else small,
			font = theme.Font.Display,
			truncate = Enum.TextTruncate.AtEnd,
			color = colors.Text,
		})
		if cardW < 92 then
			caption.Size = UDim2.new(1, -4, 0, 30)
			caption.Position = UDim2.new(0, 2, 1, -35)
			caption.TextWrapped = true
			caption.TextScaled = true
			caption.TextYAlignment = Enum.TextYAlignment.Bottom
			local cap = Instance.new("UITextSizeConstraint")
			cap.MaxTextSize = 12
			cap.Parent = caption
		end
		local mark = C.Frame(
			b,
			{ name = "Preview", position = UDim2.new(0, 0, 1, -3), size = UDim2.new(1, 0, 0, 3), color = amber }
		)
		local vote = nil
		if queued then
			vote = C.Label(b, {
				name = "Votes",
				text = "",
				position = offset(4, 2),
				size = offset(math.min(cardW - 8, 114), 20),
				textSize = 12,
				font = theme.Font.Display,
				color = colors.Text,
			})
			vote.BackgroundColor3 = hex(colors.Ink)
			vote.BackgroundTransparency = 0.14
		end
		cards[entry.id] = { photo = img, mark = mark, vote = vote, caption = caption }
		spotlight(b, function()
			show(entry)
		end)
	end
	local initial = if queued then player:GetAttribute("VFVoteChoice") else ctx.state.selectedArena
	show(
		(cards[initial] and maps.Get(initial))
			or pool[1]
			or maps.Get(rs:GetAttribute("VFRotationMap"))
			or maps.List()[1]
	)
	if not queued then
		return
	end
	local function refresh()
		if refreshBallot then
			refreshBallot()
		end
		local deadline = rs:GetAttribute("VFVoteEnd")
		local count = rs:GetAttribute("VFVotePlayers") or 0
		title.Text = if deadline then "MAP VOTE" elseif count < 2 then "FINDING PLAYERS" else "WAITING FOR PARTY"
		legend.Text = if deadline
			then "VOTING CLOSES IN  " .. math.max(0, math.ceil(deadline - workspace:GetServerTimeNow())) .. "s"
			else "MAP PREFERENCE"
		local choice = player:GetAttribute("VFVoteChoice")
		for id, card in cards do
			local mine = id == choice
			local n = rs:GetAttribute("VFVotes_" .. id) or 0
			card.vote.Text = "  " .. n .. (if n == 1 then " VOTE" else " VOTES") .. (if mine then "   /   YOU" else "")
			card.vote.TextColor3 = hex(if mine then amber else colors.Text)
			card.caption.TextColor3 = card.vote.TextColor3
		end
	end
	refresh()
	local changed = player:GetAttributeChangedSignal("VFVoteChoice"):Connect(function()
		local id = player:GetAttribute("VFVoteChoice")
		if cards[id] then
			show(maps.Get(id))
		end
		refresh()
	end)
	view.Destroying:Once(function()
		changed:Disconnect()
	end)
	task.spawn(function()
		while view.Parent do
			task.wait(0.5)
			if view.Parent then
				refresh()
			end
		end
	end)
end
