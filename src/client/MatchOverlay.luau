--!strict
local rs = game.ReplicatedStorage
local player = game.Players.LocalPlayer
local A = require(script.Parent.HudArt)
local mobile = require(rs.shared.MobileLayout)
local ModeHudText = require(rs.shared.ModeHudText)
local audio = require(script.Parent.GameAudio)
local EffectLevels = require(rs.shared.EffectLevels)
local guiService = game:GetService("GuiService")
local ring = require(script.Parent.ObjectiveRing)
local C, G, W = A.cyan, A.amber, A.white
local function attr(k: string): any
	return rs:GetAttribute("VF" .. k)
end
local function tone(s: string)
	if s:find("Vanta") then
		return C
	elseif s:find("Lumen") then
		return G
	end
	return W
end
return function(gui: ScreenGui, events: any)
	local pane, zoom = A.anchor(gui, "Match", 0.5, 0, 620, 120)
	local scores = A.box(pane, 51, -5, 518, 56)
	local clock = A.label(scores, 201, 1, 116, 50, 31, "")
	A.label(scores, 14, 6, 92, 38, 21, "VANTA", C, "r")
	local vs = A.label(scores, 108, 3, 88, 41, 37, "", W)
	local ls = A.label(scores, 322, 3, 88, 41, 37, "", W)
	A.label(scores, 412, 6, 92, 38, 21, "LUMEN", G, "l")
	local left = A.box(scores, 39, 45, 145, 3, A.edge, 0.5)
	local right = A.box(scores, 334, 45, 145, 3, A.edge, 0.5)
	local vBar = A.box(left, 145, 0, 0, 3, C)
	vBar.AnchorPoint = Vector2.new(1, 0)
	local lBar = A.box(right, 0, 0, 0, 3, G)
	local capture = A.box(gui, 0, 0, 296, 42)
	capture.Name = "ControlPoint"
	capture.AnchorPoint = Vector2.new(0.5, 0.5)
	local captureScale = Instance.new("UIScale")
	captureScale.Parent = capture
	local action = A.label(capture, 0, 0, 296, 32, 23, "")
	local track = A.box(capture, 58, 35, 180, 4, A.ink, 0.13)
	local progress = A.box(track, 0, 0, 0, 4, C)
	capture.Visible = false
	local status = A.label(pane, 0, 56, 620, 33, 22, "")
	-- Results only. Each player has a clipped name and an aligned K/D
	-- column. Pool the six rows per team instead of rebuilding labels.
	local result, resultScale = A.anchor(gui, "RoundResults", 0.5, 0.5, 750, 366)
	result.Position = UDim2.fromScale(0.5, 0.49)
	result.Visible = false
	local backdrop = A.wash(result, 0, 0, 750, 366)
	local verdict = A.label(result, 0, 10, 750, 56, 46, "")
	local teams = {}
	for i, side in { "Vanta", "Lumen" } do
		local tint = if i == 1 then C else G
		local group = A.box(result, 0, 0, 352, 276)
		local banner = A.label(group, 12, 0, 230, 40, 29, string.upper(side), tint, "l")
		banner.Name = side
		local total = A.label(group, 243, 0, 96, 40, 33, "", tint, "r")
		A.box(group, 12, 44, 327, 2, tint)
		A.label(group, 254, 46, 85, 23, 17, "K / D", A.muted, "r")
		local rows = {}
		for n = 1, 6 do
			local row = A.box(group, 0, 69 + (n - 1) * 33, 352, 32)
			local name = A.label(row, 12, 0, 221, 32, 21, "", W, "l")
			name.TextTruncate = Enum.TextTruncate.AtEnd
			local ratio = A.label(row, 235, 0, 104, 32, 21, "", W, "r")
			rows[n] = { frame = row, name = name, ratio = ratio }
		end
		teams[i] = { frame = group, score = total, rows = rows, tint = tint, side = side }
	end
	local flagWash = A.wash(pane, 174, 58, 272, 61, 0.12)
	flagWash.Visible = false
	local flags = {}
	for i = 1, 3 do
		local icon, paint = A.diamond(pane, string.char(64 + i), 310 + (i - 2) * 78, 78, 42)
		local owner = A.label(pane, 310 + (i - 2) * 78 - 37, 97, 74, 22, 18, "", W)
		owner.Name = "FlagOwner" .. i
		owner.Visible = false
		flags[i] = { icon = icon, paint = paint, owner = owner, last = "" }
	end
	local markers = {}
	local prevV, prevL, flashV, flashL = 0, 0, 0, 0
	local nextUpdate = 0
	local countdown, heardResult = false, false
	local startedAt, resultAt, wasResult, zoomBase, resultBase = -10, -10, false, 1, 1
	local lastSize = Vector2.zero
	local function invalidate()
		lastSize = Vector2.zero
	end
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(invalidate)
	local topbar = guiService:GetPropertyChangedSignal("TopbarInset"):Connect(invalidate)
	gui.Destroying:Once(function()
		topbar:Disconnect()
	end)
	local function tag(part: BasePart)
		local root, s = A.anchor(gui, "WorldObjective", 0.5, 0.5, 0, 0)
		local ribbon = A.box(root, 18, -14, 135, 28)
		local text = A.label(ribbon, 13, 0, 127, 28, 20, "", W, "l")
		local icon, paint = A.diamond(root, "", 0, 0, 52)
		A.box(root, -1, 32, 2, 23, W)
		return {
			root = root,
			text = text,
			ribbon = ribbon,
			icon = icon,
			scale = s,
			paint = paint,
			near = false,
			part = part,
		}
	end
	local function update(active: boolean, cam: Camera, now: number)
		pane.Visible = active
		if not active then
			countdown, heardResult = false, false
			result.Visible = false
			capture.Visible = false
			if next(markers) then
				for part, m in markers do
					m.root:Destroy()
					markers[part] = nil
				end
			end
			return
		end
		local size = gui.AbsoluteSize
		if size ~= lastSize then
			lastSize = size
			local stack = size.Y > size.X * 1.15
			local w, h = if stack then 376 else 750, if stack then 650 else 366
			result.Size = UDim2.fromOffset(w, h)
			resultScale.Scale = math.min((size.X - 24) / w, (size.Y - 54) / h, 1.28)
			resultBase = resultScale.Scale
			backdrop.Size = result.Size
			local wash = backdrop:FindFirstChildOfClass("Frame")
			if wash then
				wash.Position = UDim2.fromScale(-0.12, 0)
				wash.Size = UDim2.fromScale(1.24, 1)
				wash.BackgroundTransparency = 0.14
			end
			verdict.Size = UDim2.fromOffset(w, 56)
			teams[1].frame.Position = UDim2.fromOffset(12, 77)
			teams[2].frame.Position = if stack then UDim2.fromOffset(12, 358) else UDim2.fromOffset(386, 77)
			zoom.Scale = math.clamp(math.min(size.X / 1610, size.Y / 870), 0.48, 1.04)
			zoomBase = zoom.Scale
			captureScale.Scale = math.max(0.56, zoom.Scale)
			capture.Position = UDim2.fromScale(0.5, 0.342)
			if size.X < size.Y then
				local bands =
					mobile.portraitBands(size.X, size.Y, gui.AbsolutePosition.Y, guiService:GetGuiInset().Y, true)
				capture.Position = UDim2.new(0.5, 0, 0, bands.captureY)
				zoom.Scale = bands.matchScale
				zoomBase = bands.matchScale
				pane.Position = UDim2.fromOffset(bands.headerX, bands.headerY)
			else
				local lift = if size.X < 342 then 4 elseif size.Y < 510 or size.X < 580 then 27 else 41
				pane.Position = UDim2.new(0.5, 0, 0, lift)
			end
		end
		local phase, mode = attr("MatchPhase"), attr("MatchMode") or ""
		local zone, site = attr("Zone"), attr("ChargeSite")
		local team = player:GetAttribute("VFTeam")
		if now >= nextUpdate then
			nextUpdate = now + 0.08
			local a, b = attr("ScoreVanta") or 0, attr("ScoreLumen") or 0
			if a > prevV then
				flashV = now + 0.28
			end
			if b > prevL then
				flashL = now + 0.28
			end
			prevV, prevL = a, b
			vs.Text = tostring(a)
			ls.Text = tostring(b)
			local limit = math.max(1, attr("ScoreLimit") or math.max(a, b))
			vBar.Size = UDim2.fromScale(math.min(1, a / limit), 1)
			lBar.Size = UDim2.fromScale(math.min(1, b / limit), 1)
			local t = math.max(0, attr("MatchClock") or 0)
			clock.Text = string.format("%02d:%02d", t // 60, t % 60)
			flagWash.Visible = mode == "DOMINATION" and phase == "Active"
			for i, f in flags do
				local key = string.char(64 + i)
				local state = attr("Flag" .. i) or ""
				f.icon.Visible = mode == "DOMINATION" and phase == "Active"
				f.owner.Visible = f.icon.Visible
				if f.icon.Visible then
					if state == "Contested" and f.last ~= state then
						events.push(key, "CONTESTED")
					end
					local owner, caption, contested = ModeHudText.flag(state, attr("FlagOwner" .. i))
					f.paint(tone(owner), key)
					f.owner.Text = caption
					f.owner.TextColor3 = if contested then G else W
					f.owner.TextStrokeTransparency = 0.15
					f.last = state
				else
					f.last = ""
				end
			end
			local info = attr("MatchStatus") or ""
			if mode == "SEARCH & DESTROY" then
				info = "R"
					.. tostring(attr("Round"))
					.. "  /  "
					.. (if player:GetAttribute("VFOut")
						then "OUT"
						elseif team == attr("Attack") then "ATTACK"
						elseif site ~= 0 then "HOLD TO DEFUSE"
						else "DEFEND A OR B")
					.. "  "
					.. info
			elseif mode == "KILL CONFIRMED" then
				info = "AMBER   CONFIRM    /    CYAN   DENY"
			elseif mode == "RELAY" then
				info = ModeHudText.relay(info, attr("Holder") or "")
			elseif mode == "TDM" then
				info = ModeHudText.tdm(team, limit, a, b)
			elseif mode == "DOMINATION" then
				-- Keep the owner captions and flag icons clear of a competing status line.
				info = ""
			elseif mode == "FREE FOR ALL" then
				info = "LAST OPERATOR STANDING"
			end
			status.Text = if phase == "LobbyCountdown"
				then string.upper(team or "") .. "   /   GET READY"
				elseif phase == "Halftime" then "HALFTIME    /    SWITCH SIDES"
				elseif phase == "RoundTransition" then attr("MatchStatus") or ""
				else info
			-- A late join, respawn or halftime is not the start of a match.
			if countdown and phase == "Active" then
				audio.Play("RelayLink", { speed = 1.15 })
				startedAt = now
			end
			countdown = phase == "LobbyCountdown"
			result.Visible = phase == "Results"
			if result.Visible and not wasResult then
				resultAt = now
			end
			wasResult = result.Visible
			if not result.Visible then
				heardResult = false
			end
			scores.Visible = not result.Visible
			status.Visible = not result.Visible and not (mode == "DOMINATION" and phase == "Active")
			if result.Visible then
				local winner = attr("MatchWinner")
				-- Phase, winner and team can reach the client on different frames.
				local draw = winner == "Draw"
				local resolved = draw
					or ((winner == "Vanta" or winner == "Lumen") and (team == "Vanta" or team == "Lumen"))
				verdict.Text = if not resolved
					then "RESULTS"
					elseif draw then "DRAW"
					elseif winner == team then "VICTORY"
					else "DEFEAT"
				verdict.TextColor3 = if not resolved or draw then W else tone(winner)
				if resolved and not heardResult then
					heardResult = true
					audio.Play("RelayLink", { speed = if draw then 1 elseif winner == team then 1.6 else 0.72 })
				end
				local roster = game.Players:GetPlayers()
				for i, group in teams do
					group.score.Text = tostring(if i == 1 then a else b)
					local n = 0
					for _, p in roster do
						if p:GetAttribute("VFTeam") == group.side and n < #group.rows then
							n += 1
							local row = group.rows[n]
							row.frame.Visible = true
							row.name.Text = p.DisplayName
							row.ratio.Text = string.format(
								"%d / %d",
								p:GetAttribute("VFRoundKills") or 0,
								p:GetAttribute("VFRoundDeaths") or 0
							)
							row.name.TextColor3 = if p == player then group.tint else W
							row.ratio.TextColor3 = row.name.TextColor3
						end
					end
					for j = n + 1, #group.rows do
						group.rows[j].frame.Visible = false
					end
				end
			end
			local arena = workspace:FindFirstChild("VF_Arena")
			for part, m in markers do
				if not arena or part.Parent ~= arena then
					m.root:Destroy()
					markers[part] = nil
				end
			end
			if arena then
				for _, part in arena:GetChildren() do
					if
						part:IsA("BasePart")
						and (part.Name == "DogTag" or part.Name:match("^Zone%d$"))
						and not markers[part]
					then
						markers[part] = tag(part)
					end
				end
			end
			-- Keep the nearby point readable after its world marker passes
			-- above the camera. All progress and ownership come from the server.
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local show = false
			for part, m in markers do
				local index = tonumber(part.Name:match("^Zone(%d)$"))
				if not index then
					continue
				end
				local state = if mode == "RELAY" then attr("Holder") or "" else attr("Flag" .. index) or ""
				local fraction = tonumber(state:match("(%d+)%%")) or 0
				local contested = state == "Contested"
				local enabled = phase == "Active"
					and (mode ~= "RELAY" or index == zone)
					and (mode ~= "SEARCH & DESTROY" or site == 0 or index == site)
				ring(part, enabled, if contested then G else tone(state), fraction, contested)
				m.near = false
				if enabled and mode == "DOMINATION" and root and root:IsA("BasePart") then
					local d = root.Position - part.Position
					if math.abs(d.Y - 3) < 4 and d.X * d.X + d.Z * d.Z <= 64 and (contested or state:find("%%")) then
						show, m.near = true, true
						local key = string.char(64 + index)
						action.Text = if contested
							then key .. "   CONTESTED"
							else "CAPTURING  " .. key .. "    " .. fraction .. "%"
						action.TextColor3 = if contested then G else W
						track.Visible = not contested
						progress.BackgroundColor3 = tone(state)
						progress.Size = UDim2.fromScale(fraction / 100, 1)
					end
				end
			end
			capture.Visible = show
		end
		local reduced = player:GetAttribute("VFReducedMotion") or game.GuiService.ReducedMotionEnabled
		local shake = EffectLevels.Shake(player:GetAttribute("VFReduceShake"))
		if reduced then
			shake *= 0.5
		end
		-- FEEL-PASS-34: match start and the results card land with a short pop
		-- scaled by Reduce camera shake. Full removes the pop.
		local startPop = math.max(0, 1 - (now - startedAt) / 0.22) ^ 2
		local resultPop = math.max(0, 1 - (now - resultAt) / 0.26) ^ 2
		zoom.Scale = zoomBase * (1 + 0.035 * shake * startPop)
		resultScale.Scale = resultBase * (1 + 0.05 * shake * resultPop)
		vs.TextSize = 37 + (if reduced then 0 else math.max(0, flashV - now) * 23)
		ls.TextSize = 37 + (if reduced then 0 else math.max(0, flashL - now) * 23)
		for part, m in markers do
			local i = tonumber(part.Name:match("^Zone(%d)$"))
			local enabled = phase == "Active"
				and (mode ~= "RELAY" or i == zone)
				and (mode ~= "SEARCH & DESTROY" or site == 0 or i == site)
			local pos = part.Position + Vector3.yAxis * (if i then 9 else 3)
			local pt, visible = cam:WorldToScreenPoint(pos)
			local x, y = pt.X - gui.AbsolutePosition.X, pt.Y - gui.AbsolutePosition.Y
			local s = math.max(0.51, zoom.Scale)
			if math.abs(x - size.X * 0.5) < 72 * s and math.abs(y - size.Y * 0.5) < 70 * s then
				y = size.Y * 0.5 - 81 * s
			end
			m.root.Visible = enabled
				and not m.near
				and visible
				and y > 119 * zoom.Scale
				and y < size.Y - 131 * zoom.Scale
			if not i then
				part.LocalTransparencyModifier = if enabled then 0 else 1
			end
			if not m.root.Visible then
				continue
			end
			m.root.Position = UDim2.fromOffset(x, y)
			m.scale.Scale = s
			local state = if not i then "" elseif mode == "RELAY" then attr("Holder") or "" else attr("Flag" .. i) or ""
			local contested = state == "Contested"
			local deny = not i and part:GetAttribute("VictimTeam") == team
			local key = if not i then "+" elseif mode == "SEARCH & DESTROY" and i == 3 then "B" else string.char(64 + i)
			local col = if not i then (if deny then C else G) elseif contested then G else tone(state)
			if not i then
				part.Color = col
			end
			m.paint(if contested then W else col, key)
			m.text.TextColor3 = if contested then G else W
			local percent = state:match("%d+%%")
			m.ribbon.Visible = (not i or contested or percent ~= nil or mode ~= "DOMINATION") and x + 154 * s < size.X
			m.text.Text = if not i
				then (if deny then "DENY" else "CONFIRM")
				elseif contested then "CONTESTED"
				elseif percent then "CAPTURE  " .. percent
				else math.round((cam.CFrame.Position - part.Position).Magnitude) .. " ST"
		end
	end
	return update
end
