--!strict
-- Original Vanta result receipt: passive, no focusable controls, no animation
-- or input ownership. Shared by the real PvP and Solo Relay result surfaces.
local rs = game.ReplicatedStorage
local A = require(script.Parent.HudArt)
local Data = require(rs.shared.ResultProgress)

return function(parent: Instance)
	local root = A.box(parent, 0, 0, 352, 146, A.ink, 0.08)
	root.Name = "AccountXPReceipt"
	root.Active = false
	root.Selectable = false
	root.ZIndex = 12
	local constraints: { [TextLabel]: UITextSizeConstraint } = {}
	local function label(name: string, size: number, color: Color3, align: string): TextLabel
		local l = A.label(root, 0, 0, 1, 1, size, "", color, align)
		l.Name = name
		l.ZIndex = 13
		l.TextStrokeTransparency = 0.58
		l.Active, l.Selectable = false, false
		-- Fit long truthful rank/status labels instead of truncating information.
		l.TextWrapped = false
		l.TextScaled = true
		local constraint = Instance.new("UITextSizeConstraint")
		constraint.MinTextSize, constraint.MaxTextSize = 10, size
		constraint.Parent = l
		constraints[l] = constraint
		return l
	end
	local heading = label("Heading", 18, A.muted, "l")
	heading.Text = "ACCOUNT XP"
	local total = label("EarnedXP", 40, A.cyan, "l")
	local status = label("PersistenceStatus", 15, A.amber, "l")
	local rank = label("Rank", 20, A.white, "l")
	local nextRank = label("NextRank", 16, A.muted, "l")
	local accent = A.box(root, 0, 0, 352, 2, A.cyan)
	accent.ZIndex = 13
	local divider = A.box(root, 10, 0, 332, 1, A.edge, 0.50)
	divider.ZIndex = 13
	local track = A.box(root, 10, 0, 332, 5, A.edge, 0.5)
	track.ZIndex = 13
	local bar = A.box(track, 0, 0, 0, 5, A.cyan)
	bar.ZIndex = 14
	local names = { "COMPLETION", "PARTICIPATION", "OBJECTIVE", "OUTCOME" }
	local compactNames = { "COMPLETE", "PARTICIP.", "OBJECTIVE", "OUTCOME" }
	local rows = {}
	for i, name in names do
		local title = label(name, 18, A.muted, "l")
		local value = label(name .. "Value", 18, A.white, "r")
		rows[i] = { title = title, value = value }
	end
	local function place(l: TextLabel, x: number, y: number, w: number, h: number, size: number, scale: number)
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.fromOffset(w, h)
		l.TextSize = math.min(h - 2, math.round(size * scale))
		constraints[l].MaxTextSize = l.TextSize
	end
	local function layout(w: number, h: number, compact: boolean, textScale: number?)
		local t = math.clamp((if type(textScale) == "number" then textScale else 100) / 100, 1, 1.3)
		root.Size = UDim2.fromOffset(w, h)
		accent.Size = UDim2.fromOffset(w, 2)
		if compact then
			place(heading, 10, 4, 110, 22, 16, t)
			place(status, 123, 4, w - 133, 22, 14, t)
			status.TextXAlignment = Enum.TextXAlignment.Right
			place(total, 10, 29, 100, 43, 30, t)
			-- Give each two-column stat pair a real gutter. Right-aligned values
			-- otherwise touch the next left-aligned label at compact scale.
			local start, gutter, innerGap, valueWidth = 118, 14, 5, 34
			local columnWidth = math.floor((w - 10 - start - gutter) / 2)
			local titleWidth = columnWidth - valueWidth - innerGap
			for i, row in rows do
				local col, line = (i - 1) % 2, math.floor((i - 1) / 2)
				local x, y = start + col * (columnWidth + gutter), 29 + line * 24
				row.title.Text = compactNames[i]
				place(row.title, x, y, titleWidth, 23, 13, t)
				place(row.value, x + titleWidth + innerGap, y, valueWidth, 23, 14, t)
			end
			divider.Position, divider.Size = UDim2.fromOffset(10, 79), UDim2.fromOffset(w - 20, 1)
			place(rank, 10, 82, w - 20, 22, 18, t)
			track.Position, track.Size = UDim2.fromOffset(10, 107), UDim2.fromOffset(w - 20, 5)
			place(nextRank, 10, 116, w - 20, 24, 15, t)
		else
			place(heading, 12, 6, w - 24, 24, 18, t)
			place(total, 12, 33, w - 24, 44, 38, t)
			place(status, 12, 78, w - 24, 24, 15, t)
			status.TextXAlignment = Enum.TextXAlignment.Left
			divider.Position, divider.Size = UDim2.fromOffset(12, 107), UDim2.fromOffset(w - 24, 1)
			for i, row in rows do
				local y = 110 + (i - 1) * 22
				row.title.Text = names[i]
				place(row.title, 12, y, w - 86, 22, 16, t)
				place(row.value, w - 68, y, 56, 22, 17, t)
			end
			place(rank, 12, 204, w - 24, 25, 19, t)
			track.Position, track.Size = UDim2.fromOffset(12, 233), UDim2.fromOffset(w - 24, 5)
			place(nextRank, 12, 242, w - 24, 28, 16, t)
		end
	end
	local function update(player: Player, mode: string, outcome: string?)
		local data = Data.Read(function(key)
			return player:GetAttribute(key)
		end, mode, outcome)
		if not data then
			total.Text = "XP --"
			status.Text = "NO RECEIPT YET"
			status.TextColor3 = A.muted
			rank.Visible, nextRank.Visible, track.Visible, divider.Visible = false, false, false, false
			for _, row in rows do
				row.title.Visible, row.value.Visible = false, false
			end
			return
		end
		total.Text = string.format("+%d XP", data.total)
		total.TextColor3 = if data.total > 0 then A.cyan else A.white
		status.Text, status.TextColor3 = data.status, if data.saved then A.cyan else A.amber
		for i, row in rows do
			row.title.Visible, row.value.Visible = true, true
			row.value.Text = "+" .. data.values[i]
		end
		rank.Visible, nextRank.Visible, track.Visible, divider.Visible = true, true, true, true
		rank.Text = data.rankText
		rank.TextColor3 = A.white
		nextRank.Text = data.nextText
		bar.Size = UDim2.fromScale(data.progress.fraction, 1)
	end
	return { root = root, layout = layout, update = update }
end
