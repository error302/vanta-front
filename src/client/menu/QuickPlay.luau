--!strict
local rs = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local modes = require(rs.shared.GameModeConfig)
local theme = require(rs.shared.Config.MenuTheme)
local C = require(script.Parent.Components)
local emblem = require(script.Parent.Parent.ModeEmblem)
local palette = theme.Color
local function label(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	width: UDim,
	h: number,
	size: number,
	tint: string
)
	return C.Label(parent, {
		text = text,
		position = UDim2.fromOffset(x, y),
		size = UDim2.new(width, UDim.new(0, h)),
		textSize = size,
		color = tint,
		font = theme.Font.Display,
		truncate = Enum.TextTruncate.AtEnd,
	})
end
local function strip(parent: Instance, name: string, height: number)
	local box = C.Frame(parent, { name = name, size = UDim2.new(1, 0, 0, height), transparency = 1 })
	box.LayoutOrder = 1
	return box
end
local function mount(parent: ScrollingFrame, ctx: any, w: number)
	local compact = w < 700 or ctx.layout.height < 520
	local rowH = if compact then 50 else math.clamp(math.floor(ctx.layout.height * 0.077), 58, 78)
	local mask = player:GetAttribute("VFQuickModes") or modes.All
	local box = strip(parent, "QuickPlay", 52 + (rowH + 4) * #modes.Order)
	local tiny = w < 480
	local header =
		label(box, "", 0, 0, UDim.new(1, if tiny then -218 else -294), 44, if compact then 13 else 16, palette.Amber)
	local markers = {}
	local find: TextButton
	local clear: TextButton
	local firstRow: TextButton?
	local function update(value: number, save: boolean)
		mask = value
		local count = 0
		for id, marker in markers do
			local checked = bit32.btest(mask, modes.Bits[id])
			marker.fill.Visible = checked
			marker.band.Visible = checked
			marker.title.TextColor3 = Color3.fromHex(if checked then palette.Text else palette.Muted)
			if checked then
				count += 1
			end
		end
		header.Text = (if tiny then "" else "QUICK PLAY     ") .. count .. " / " .. #modes.Order
		find.Interactable = count > 0
		find.Selectable = count > 0
		-- Keep a route back to Select All even when Find Match is disabled.
		if firstRow then
			firstRow.NextSelectionUp = if count > 0 then find else clear
		end
		clear.NextSelectionRight = if count > 0 then find else nil
		find.BackgroundTransparency = if count > 0 then 0 else 0.67
		find.Text = if count > 0 then "FIND MATCH" else "SELECT MODE"
		if save then
			ctx.actions.queue("filter", mask)
		end
	end
	local function action(name: string, text: string, right: number, width: number, callback: () -> ())
		return C.Button(box, {
			name = name,
			text = text,
			primary = name == "FindMatch",
			size = UDim2.fromOffset(width, 44),
			position = UDim2.new(1, -right - width, 0, 0),
			textSize = if compact then 12 else 15,
			onActivate = callback,
		})
	end
	local wide = if tiny then 98 else 116
	local small = if tiny then 50 else 68
	find = action("FindMatch", "FIND MATCH", 0, wide, function()
		if modes.ValidFilter(mask) then
			ctx.actions.queue("queue", mask)
		end
	end)
	clear = action("ClearModes", "CLEAR", wide + 6, small, function()
		update(0, true)
	end)
	local all = action(
		"AllModes",
		if tiny then "ALL" else "SELECT ALL",
		wide + small + 12,
		if tiny then 46 else 92,
		function()
			update(modes.All, true)
		end
	)
	all.NextSelectionRight, clear.NextSelectionLeft, find.NextSelectionLeft = clear, all, clear
	local previous = find
	for i, id in modes.Order do
		local spec = modes.Get(id)
		local row = C.Button(box, {
			name = "Filter_" .. id,
			text = "",
			position = UDim2.fromOffset(0, 52 + (i - 1) * (rowH + 4)),
			size = UDim2.new(1, 0, 0, rowH),
			accent = palette.Amber,
			onActivate = function()
				update(bit32.bxor(mask, modes.Bits[id]), true)
			end,
		})
		local band = C.Frame(row, { size = UDim2.new(0, 3, 1, 0), color = palette.Amber })
		emblem(row, id, rowH - 6).Position = UDim2.fromOffset(9, 3)
		local x = rowH + 15
		local title = label(
			row,
			spec.label,
			x,
			math.floor(rowH * 0.09),
			UDim.new(1, -x - (if tiny then 84 else 144)),
			math.floor(rowH * 0.43),
			if compact then 15 else 19,
			palette.Text
		)
		local objective = label(
			row,
			spec.objective,
			x,
			math.floor(rowH * 0.5),
			UDim.new(1, -x - 52),
			math.floor(rowH * 0.39),
			if compact then 12 else 15,
			palette.Muted
		)
		objective.FontFace = C.Face(Enum.FontWeight.Medium)
		local capacity = label(
			row,
			if tiny then "2–12" else "2–12 PLAYERS",
			0,
			0,
			UDim.new(0, if tiny then 40 else 96),
			if tiny then 26 else rowH,
			if compact then 12 else 14,
			palette.Muted
		)
		capacity.Position = UDim2.new(1, if tiny then -84 else -143, 0, 0)
		local check = C.Frame(
			row,
			{ color = palette.Ink, size = UDim2.fromOffset(20, 20), position = UDim2.new(1, -36, 0.5, -10) }
		)
		C.Stroke(check, palette.Muted, 0.18, 1)
		local fill = C.Frame(check, { color = palette.Amber, size = UDim2.fromScale(1, 1) })
		for _, piece in { { 5, 10, 7, 45 }, { 9, 9, 11, -48 } } do
			C.Frame(fill, {
				color = palette.Ink,
				size = UDim2.fromOffset(piece[3], 3),
				position = UDim2.fromOffset(piece[1] - 2, piece[2]),
			}).Rotation =
				piece[4]
		end
		if i == 1 then
			firstRow = row
			all.NextSelectionDown, clear.NextSelectionDown = row, row
		end
		previous.NextSelectionDown = row
		row.NextSelectionUp = previous
		previous = row
		markers[id] = { fill = fill, band = band, title = title }
	end
	update(mask, false)
end
local function ballot(parent: ScrollingFrame, ctx: any, w: number, mode: string, token: number)
	local party = ctx.party()
	local rows = if #party.members > 1 then math.ceil(#party.members / 2) else 0
	local box = strip(parent, "Matchmaking", 54 + rows * 24)
	emblem(box, mode, 48)
	local status = label(box, "", 56, 0, UDim.new(1, -180), 25, if w < 600 then 14 else 18, palette.Text)
	local agreed = label(box, "", 56, 24, UDim.new(1, -180), 24, 12, palette.Muted)
	local button = C.Button(box, {
		name = "VoteRandom",
		text = "RANDOM",
		size = UDim2.fromOffset(112, 44),
		position = UDim2.new(1, -112, 0, 2),
		textSize = 13,
		onActivate = function()
			ctx.actions.vote(token, "Random")
		end,
	})
	local entries = {}
	if rows > 0 then
		for i, peer in party.members do
			local name = label(box, "", 0, 52 + math.floor((i - 1) / 2) * 24, UDim.new(0.5, -6), 23, 13, palette.Text)
			name.Position += UDim2.fromScale(((i - 1) % 2) * 0.5, 0)
			entries[peer] = name
		end
	end
	local names = { "TDM", "RELAY", "DOM", "KC", "S&D", "FFA" }
	local function refresh()
		local count = rs:GetAttribute("VFVotePlayers") or 0
		local mask = rs:GetAttribute("VFVoteMask") or 0
		local chosen = {}
		for i, key in modes.Order do
			if bit32.btest(mask, modes.Bits[key]) then
				table.insert(chosen, names[i])
			end
		end
		local current = rs:GetAttribute("VFVoteMode") or mode
		if current ~= mode then
			mode = current
			emblem(box, mode, 48)
		end
		status.Text = modes.Get(mode).label .. "   /   " .. count .. " OF 12"
		agreed.Text = (if rows > 0 then "PARTY   " else "") .. table.concat(chosen, "   ")
		button.Text = (if player:GetAttribute("VFVoteChoice") == "Random" then "✓  " else "")
			.. "RANDOM   "
			.. (rs:GetAttribute("VFVotes_Random") or 0)
		for peer, view in entries do
			local ready = peer:GetAttribute("VFQueue") == "queued"
			view.Text = peer.DisplayName .. "  /  " .. (if ready then "READY" else "WAITING")
			view.TextColor3 = Color3.fromHex(if ready then palette.Amber else palette.Muted)
		end
	end
	refresh()
	return refresh
end
return { Mount = mount, Ballot = ballot }
