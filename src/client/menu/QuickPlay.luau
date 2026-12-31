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
local function layout(w: number, h: number, percent: number)
	local scale = math.clamp(percent, theme.TextScale.Min, theme.TextScale.Max) / 100
	local footer = math.clamp(math.floor(h * 0.11), 44, 60)
	local window = math.max(44, h - 52 - footer)
	local visible = math.clamp(math.floor(window / 44), 1, #modes.Order)
	local row = math.clamp(math.floor(window / visible), 44, math.ceil(78 * scale))
	window = visible * row
	return {
		footer = footer,
		top = 44,
		window = window,
		row = row,
		height = row * #modes.Order,
		scale = scale,
		tiny = w < 300,
	}
end

local function mount(parent: Instance, ctx: any, w: number, dock: Instance, plan: any)
	local rowH = plan.row
	local mask = player:GetAttribute("VFQuickModes") or modes.All
	local box = strip(parent, "QuickPlay", plan.height)
	local tiny = plan.tiny
	local header = label(dock, "", 0, 0, UDim.new(1, -112), 44, if tiny then 12 else 15, palette.Amber)
	local markers = {}
	local rows = {}
	local find: TextButton
	local clear: TextButton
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
		header.Text = (if w < 244 then "" else "MODES    ")
			.. count
			.. " / "
			.. #modes.Order
			.. (if w >= 365 then "       2–12 PLAYERS" else "")
		find.Interactable = count > 0
		find.Selectable = count > 0
		find.BackgroundTransparency = if count > 0 then 0 else 0.67
		find.Text = if count > 0 then "FIND MATCH" else "SELECT MODE"
		rows[#rows].NextSelectionDown = if count > 0 then find else clear
		if save then
			ctx.actions.queue("filter", mask)
		end
	end
	find = C.Button(dock, {
		name = "FindMatch",
		text = "FIND MATCH",
		primary = true,
		position = UDim2.new(0, 0, 1, -plan.footer),
		size = UDim2.new(1, 0, 0, plan.footer),
		textSize = if tiny then 16 else 21,
		onActivate = function()
			if modes.ValidFilter(mask) then
				ctx.actions.queue("queue", mask)
			end
		end,
	})
	clear = C.Button(dock, {
		name = "ClearModes",
		text = "CLEAR",
		position = UDim2.new(1, -56, 0, 0),
		size = UDim2.fromOffset(56, 44),
		textSize = 13,
		strokeOnlyHover = true,
		onActivate = function()
			update(0, true)
		end,
	})
	local all = C.Button(dock, {
		name = "AllModes",
		text = "ALL",
		position = UDim2.new(1, -104, 0, 0),
		size = UDim2.fromOffset(44, 44),
		textSize = 13,
		strokeOnlyHover = true,
		onActivate = function()
			update(modes.All, true)
		end,
	})
	all.NextSelectionRight, clear.NextSelectionLeft = clear, all
	for i, id in modes.Order do
		local spec = modes.Get(id)
		local row = C.Button(box, {
			name = "Filter_" .. id,
			text = "",
			position = UDim2.fromOffset(0, (i - 1) * rowH),
			size = UDim2.new(1, -4, 0, rowH),
			accent = palette.Amber,
			strokeOnlyHover = true,
			onActivate = function()
				update(bit32.bxor(mask, modes.Bits[id]), true)
			end,
		})
		local artSize = math.min(rowH - 6, if tiny then 33 else 62)
		local x = artSize + (if tiny then 6 else 15)
		local band = C.Frame(row, {
			size = UDim2.new(1, 0, 0, 1),
			position = UDim2.new(0, 0, 1, -1),
			transparency = 0.76,
			color = palette.Muted,
		})
		emblem(row, id, artSize).Position = UDim2.fromOffset(0, math.floor((rowH - artSize) / 2))
		local font = math.clamp(math.floor((w - x - 32) / 9), 12, math.round((if tiny then 14 else 18) * plan.scale))
		local title = label(row, spec.label, x, 0, UDim.new(1, -x - 28), math.floor(rowH * 0.59), font, palette.Text)
		local objective = label(
			row,
			spec.objective,
			x,
			math.floor(rowH * 0.53),
			UDim.new(1, -x - 24),
			math.floor(rowH * 0.42),
			if tiny then 11 else math.round(13 * plan.scale),
			palette.Muted
		)
		objective.FontFace = C.Face(Enum.FontWeight.Medium)
		local check = C.Frame(
			row,
			{ color = palette.Ink, size = UDim2.fromOffset(16, 16), position = UDim2.new(1, -22, 0.5, -8) }
		)
		C.Stroke(check, palette.Muted, 0.32, 1)
		local fill = C.Frame(check, { color = palette.Amber, size = UDim2.fromScale(1, 1) })
		for _, piece in { { 2, 8, 6, 45 }, { 5, 7, 10, -48 } } do
			C.Frame(fill, {
				color = palette.Ink,
				size = UDim2.fromOffset(piece[3], 2),
				position = UDim2.fromOffset(piece[1], piece[2]),
			}).Rotation =
				piece[4]
		end
		row.NextSelectionUp = rows[i - 1] or clear
		if i > 1 then
			rows[i - 1].NextSelectionDown = row
		end
		rows[i] = row
		markers[id] = { fill = fill, band = band, title = title }
	end
	all.NextSelectionDown, clear.NextSelectionDown = rows[1], rows[1]
	find.NextSelectionUp = rows[#rows]
	update(mask, false)
	return { find = find, clear = clear, all = all, rows = rows }
end
local function ballot(parent: Instance, ctx: any, w: number, mode: string, token: number)
	local party = ctx.party()
	local rows = if #party.members > 1 then math.ceil(#party.members / 2) else 0
	local box = strip(parent, "Matchmaking", 116 + rows * 24)
	emblem(box, mode, 48)
	local status = label(box, "", 56, 0, UDim.new(1, -56), 25, if w < 260 then 13 else 18, palette.Text)
	local agreed = label(box, "", 56, 24, UDim.new(1, -56), 24, 12, palette.Muted)
	local button = C.Button(box, {
		name = "VoteRandom",
		text = "RANDOM",
		size = UDim2.new(1, 0, 0, 44),
		position = UDim2.fromOffset(0, 58 + rows * 24),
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
		status.Text = if w < 300
			then string.format("%s    %d/12", names[table.find(modes.Order, mode) or 1], count)
			else modes.Get(mode).label .. "   /   " .. count .. " OF 12"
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
return { Layout = layout, Mount = mount, Ballot = ballot }
