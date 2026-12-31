--!strict
-- Passive presentation only. Keep results alive while the player's character is down.
local storage = game.ReplicatedStorage
local data = require(storage.shared.ResultProgress)
local maps = require(storage.shared.MapRotationConfig)
local photographs = require(storage.shared.Config.BrandAssets).MapImages
local style = require(script.Parent.DebriefStyle)
local frame = style.frame
local white, muted, gold, ice =
	Color3.fromHex("F7FAFC"), Color3.fromHex("C0D2DC"), Color3.fromHex("FFCB74"), Color3.fromHex("6AECEF")
local right = Enum.TextXAlignment.Right
local function place(o: GuiObject, x: number, y: number, w: number, h: number)
	o.Position, o.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
end

local function higher(a: Player, b: Player)
	local ka, kb = a:GetAttribute("VFRoundKills") or 0, b:GetAttribute("VFRoundKills") or 0
	if ka ~= kb then
		return ka > kb
	end
	local da, db = a:GetAttribute("VFRoundDeaths") or 0, b:GetAttribute("VFRoundDeaths") or 0
	if da ~= db then
		return da < db
	end
	return a.UserId < b.UserId
end

type Board = { map: string?, roster: { Player }, clock: number?, scores: { [string]: number? } }
return function(owner: ScreenGui, readBoard: () -> Board)
	local player = game.Players.LocalPlayer
	local screen, root, vista, canvas, scale, caps, label = style.create(owner, "VF_MatchDebrief", "RoundResults")
	local summary = frame(canvas, "Summary", 0, 0, 400, 330)
	local emblem = require(script.Parent.ModeEmblem)
	local displayMode = ""
	local modeLabel = label(summary, "Mode", "", 49, 0, 355, 32, 22, gold)
	local verdict = label(summary, "Outcome", "RESULTS", 0, 33, 385, 85, 75, white)
	local earned = label(summary, "EarnedXP", "", 0, 117, 385, 78, 65, ice)
	local reasons = {}
	for i, name in { "Match completion", "Participation", "Objectives", "Victory bonus" } do
		local row = frame(summary, "Source" .. i, 0, 0, 370, 32)
		label(row, "Reason", name, 0, 0, 246, 32, 23, muted)
		local value = label(row, "Amount", "", 249, 0, 121, 32, 23, white, right)
		reasons[i] = { root = row, value = value }
	end
	local teams = {}
	for i, side in { "Vanta", "Lumen" } do
		local color = if i == 1 then ice else gold
		local panel = frame(canvas, side, 0, 0, 360, 340)
		local heading = label(panel, "Team", string.upper(side), 0, 0, 220, 58, 40, color)
		local score = label(panel, "Score", "", 241, 0, 119, 58, 47, color, right)
		local rule = frame(panel, "Line", 0, 64, 360, 3, color)
		local column = label(panel, "Operator", "OPERATOR", 8, 70, 181, 30, 18, muted)
		local stats = label(panel, "Stats", "KILLS    /    DEATHS", 193, 70, 159, 30, 18, muted, right)
		local rows = {}
		for n = 1, 6 do
			local row = frame(panel, "Row" .. n, 0, 0, 360, 36, color)
			local marker = frame(row, "Local", 0, 1, 4, 34, color)
			local name = label(row, "NameLabel", "", 12, 0, 211, 36, 24, white)
			name.TextScaled = false
			name.TextWrapped = false
			name.TextTruncate = Enum.TextTruncate.AtEnd
			local kd = label(row, "KillsDeaths", "", 228, 0, 124, 36, 24, white, right)
			rows[n] = { root = row, marker = marker, name = name, kd = kd }
		end
		teams[i] = {
			side = side,
			panel = panel,
			color = color,
			heading = heading,
			rule = rule,
			score = score,
			column = column,
			stats = stats,
			rows = rows,
		}
	end
	local career = frame(canvas, "Career", 0, 350, 1170, 112)
	local crest, levelTitle, level, tint = style.insignia(career, label)
	local badgeScale = Instance.new("UIScale")
	badgeScale.Parent = crest
	local rank = label(career, "Rank", "", 177, 24, 235, 54, 37, white)
	local current = label(career, "LevelXP", "", 422, 12, 248, 39, 24, white)
	local nextRank = label(career, "NextRank", "", 683, 12, 487, 39, 24, ice, right)
	local rail = frame(career, "Progress", 422, 62, 748, 10, Color3.fromHex("415364"))
	local fill = frame(rail, "Earned", 0, 0, 0, 10, white)
	style.gradient(fill, Color3.fromHex("13AECF"), ice, 0)
	local footer = frame(canvas, "Footer", 0, 464, 1170, 46)
	local line = frame(footer, "Line", 0, 0, 0, 1, muted)
	line.Size, line.BackgroundTransparency = UDim2.new(1, 0, 0, 1), 0.55
	local save = label(footer, "PersistenceStatus", "", 0, 6, 465, 35, 21, gold)
	local timer = label(footer, "Return", "", 710, 6, 460, 35, 21, white, right)
	local base, stack = 1, false
	local function layout()
		local size = root.AbsoluteSize
		stack = size.Y > size.X
		local w, h = if stack then 488 else 1170, if stack then 930 else 512
		canvas.Size = UDim2.fromOffset(w, h)
		base = math.max(0.05, math.min(size.X * 0.91 / w, size.Y * 0.86 / h))
		scale.Scale = base
		local factor = math.clamp((player:GetAttribute("VFTextScale") or 100) / 100, 0.85, 1.3)
		for cap, sz in caps do
			cap.MaxTextSize = math.clamp(math.round(sz * factor * math.max(1, base)), 1, 100)
		end
		place(modeLabel, 49, 0, if stack then 439 else 355, 32)
		place(verdict, 0, 33, if stack then 253 else 385, if stack then 60 else 85)
		if stack then
			place(earned, 262, 33, 226, 60)
			earned.TextXAlignment = right
		else
			place(earned, 0, 117, 385, 78)
			earned.TextXAlignment = Enum.TextXAlignment.Left
		end
		for i, g in teams do
			local pw, header, rh = if stack then 488 else 360, if stack then 60 else 103, if stack then 30 else 39
			place(
				g.panel,
				if stack then 0 else 422 + (i - 1) * 388,
				if stack then 215 + (i - 1) * 251 else 0,
				pw,
				header + 6 * rh
			)
			place(g.heading, 0, 0, pw - 120, if stack then 36 else 58)
			place(g.score, pw - 119, 0, 119, if stack then 36 else 58)
			place(g.rule, 0, if stack then 37 else 64, pw, 2)
			place(g.column, 10, header - 31, 180, 30)
			place(g.stats, pw - 170, header - 31, 160, 30)
			g.column.Visible = not stack
			g.stats.Visible = not stack
			for n, r in g.rows do
				place(r.root, 0, header + (n - 1) * rh - (if stack then 17 else 0), pw, rh - 1)
				place(r.marker, 0, 0, 4, rh - 1)
				place(r.name, 12, 0, pw - 141, rh - 1)
				r.name.TextSize = math.min(rh - 4, math.round(23 * factor))
				place(r.kd, pw - 125, 0, 115, rh - 1)
			end
		end
		place(career, 0, if stack then 699 else 350, w, 110)
		crest.Position = UDim2.fromOffset(80, 53)
		badgeScale.Scale = 0.51
		place(rank, 171, if stack then 0 else 23, if stack then 310 else 236, 55)
		place(current, if stack then 171 else 422, if stack then 51 else 12, if stack then 150 else 248, 36)
		place(nextRank, if stack then 171 else 683, if stack then 86 else 12, if stack then 317 else 487, 36)
		nextRank.TextXAlignment = if stack then Enum.TextXAlignment.Left else right
		place(rail, if stack then 0 else 422, if stack then 133 else 62, if stack then 488 else 748, 10)
		place(footer, 0, if stack then 860 else 464, w, 46)
		place(timer, if stack then 0 else 710, if stack then 36 else 6, 460, 35)
		timer.TextXAlignment = if stack then Enum.TextXAlignment.Left else right
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	local setting = player:GetAttributeChangedSignal("VFTextScale"):Connect(layout)
	layout()

	local previous, shown = nil, nil
	local observed = false
	local tween: Tween? = nil
	local function hide()
		if tween then
			tween:Cancel()
		end
		tween, previous, shown, observed = nil, nil, nil, false
		screen.Enabled, root.Visible = false, false
	end
	local menu = player:GetAttributeChangedSignal("VFMenuOpen"):Connect(function()
		if player:GetAttribute("VFMenuOpen") then
			hide()
		end
	end)
	local function observe()
		if root.Visible then
			hide()
		end
		if not observed then
			previous = player:GetAttribute("VFLastAwardId")
			observed = true
		end
	end
	local function show(subject: Player, mode: string, outcome: string?)
		screen.Enabled, root.Visible = true, true
		local board = readBoard()
		local map = maps.Get(board.map)
		local photo = map and photographs[map.id]
		vista.Image = if photo and photo > 0 then "rbxassetid://" .. photo else ""
		if displayMode ~= mode then
			displayMode=mode
			emblem(summary,mode,38)
		end
		modeLabel.Text = mode .. (if map then "    /    " .. string.upper(map.name) else "")
		verdict.Text = if outcome == "Win"
			then "VICTORY"
			elseif outcome == "Loss" then "DEFEAT"
			elseif outcome == "Draw" then "DRAW"
			else "RESULTS"
		local clock = board.clock
		timer.Text = if type(clock) == "number"
			then string.format(if player:GetAttribute("VFQuickActive") then "NEXT MAP VOTE     %02d" else "RETURNING TO LOBBY     %02d", math.max(0, clock))
			else ""
		local roster = board.roster
		table.sort(roster, higher)
		for _, g in teams do
			local score = board.scores[g.side]
			g.score.Text = if score ~= nil then tostring(score) else "–"
			g.heading.Text = string.upper(g.side) .. (if stack then "     K / D" else "")
			local n = 0
			for _, p in roster do
				if p:GetAttribute("VFTeam") ~= g.side or n == #g.rows then
					continue
				end
				n += 1
				local r = g.rows[n]
				local me = p == subject
				r.root.Visible = true
				r.root.BackgroundTransparency = if me then 0.82 elseif n % 2 == 0 then 0.96 else 1
				r.marker.Visible = me
				r.name.Text = (if me then "YOU    " else "") .. p.DisplayName
				r.name.TextColor3 = if me then g.color else white
				r.kd.TextColor3 = r.name.TextColor3
				r.kd.Text = string.format(
					"%d   /   %d",
					p:GetAttribute("VFRoundKills") or 0,
					p:GetAttribute("VFRoundDeaths") or 0
				)
			end
			for j = n + 1, #g.rows do
				g.rows[j].root.Visible = false
			end
		end
		local award = data.Read(function(k: string)
			return subject:GetAttribute(k)
		end, mode, outcome)
		if not award or not observed or award.id == previous then
			earned.Text, save.Text = "XP PENDING", "AWAITING MATCH RESULT"
			save.TextColor3, career.Visible = gold, false
			for _, r in reasons do
				r.root.Visible = false
			end
			shown = nil
			return
		end
		earned.Text = string.format("+%d XP", award.total)
		save.Text, save.TextColor3 = award.status, if award.saved then muted else gold
		career.Visible = true
		local n = 0
		for i, r in reasons do
			local points = award.values[i]
			r.root.Visible = points > 0
			if points > 0 then
				place(r.root, 0, if stack then 94 + n * 29 else 199 + n * 34, if stack then 488 else 370, 32)
				r.value.Position = UDim2.fromOffset(if stack then 367 else 249, 0)
				r.value.Text = "+" .. points .. " XP"
				n += 1
			end
		end
		if shown == award.id then
			return
		end
		shown = award.id
		local progress = award.progress
		levelTitle.Text = if progress.into < award.total then "LEVEL UP" else "LEVEL"
		level.Text, rank.Text = tostring(progress.level), progress.rank.name
		tint(progress.rank.accent)
		current.Text = string.format("%d / %d XP", progress.into, progress.span)
		nextRank.Text = award.nextText
		local goal = UDim2.fromScale(progress.fraction, 1)
		if tween then
			tween:Cancel()
		end
		if subject:GetAttribute("VFReducedMotion") or game.GuiService.ReducedMotionEnabled or award.total == 0 then
			fill.Size = goal
		else
			fill.Size = UDim2.fromScale(math.max(0, progress.into - award.total) / progress.span, 1)
			local anim =
				game:GetService("TweenService")
					:Create(fill, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = goal })
			tween = anim
			anim:Play()
		end
	end
	return {
		update = show,
		observe = observe,
		hide = hide,
		pop = function(multiplier: number)
			scale.Scale = base * multiplier
		end,
		destroy = function()
			hide()
			menu:Disconnect()
			setting:Disconnect()
			screen:Destroy()
		end,
	}
end
