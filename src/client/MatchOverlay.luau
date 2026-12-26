--!strict
local rs = game.ReplicatedStorage
local player = game.Players.LocalPlayer
local A = require(script.Parent.HudArt)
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
	local center = A.box(pane, 215, 0, 190, 50, A.ink, 0.08)
	local clock = A.label(center, 35, 0, 120, 50, 34, "")
	local v = A.panel(pane, 0, 0, 250, 50, 26, C, "wing", Color3.fromHex("062330"))
	local l = A.panel(pane, 370, 0, 250, 50, 26, G, "reverse", Color3.fromHex("291F16"))
	A.line(v, 225, 1, 250, 49, 6, C)
	A.line(l, 25, 1, 0, 49, 6, G)
	A.label(v, 28, 0, 132, 50, 29, "VANTA", C)
	local vs = A.label(v, 148, -1, 85, 50, 43, "", C)
	local ls = A.label(l, 17, -1, 85, 50, 43, "", G)
	A.label(l, 102, 0, 122, 50, 29, "LUMEN", G)
	local status = A.label(pane, 0, 56, 620, 33, 22, "")
	local result = A.panel(pane, 81, 95, 458, 328, 16, A.edge, "all")
	local verdict = A.label(result, 0, 12, 458, 46, 38, "")
	local board = A.label(result, 12, 60, 434, 256, 19, "")
	local flags = {}
	for i = 1, 3 do
		local icon, paint = A.diamond(pane, string.char(64 + i), 310 + (i - 2) * 69, 87, 54)
		flags[i] = { icon = icon, paint = paint, last = "" }
	end
	local markers = {}
	local prevV, prevL, flashV, flashL = 0, 0, 0, 0
	local nextUpdate = 0
	local lastSize = Vector2.zero
	local function tag(part: BasePart)
		local root, s = A.anchor(gui, "WorldObjective", 0.5, 0.5, 0, 0)
		local ribbon, line = A.panel(root, 16, -14, 135, 28, 5)
		local text = A.label(ribbon, 13, 0, 121, 28, 18, "")
		local icon, paint = A.diamond(root, "", 0, 0, 52)
		A.box(root, -1, 32, 2, 23, W)
		return {
			root = root,
			text = text,
			ribbon = ribbon,
			icon = icon,
			scale = s,
			paint = paint,
			line = line,
			part = part,
		}
	end
	local function update(active: boolean, cam: Camera, now: number)
		pane.Visible = active
		if not active then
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
			zoom.Scale = math.min(size.X / 1640, size.Y / 780, 1.55)
			pane.Position = UDim2.new(0.5, 0, 0, math.max(4, 6 * zoom.Scale))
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
			local t = math.max(0, attr("MatchClock") or 0)
			clock.Text = string.format("%02d:%02d", t // 60, t % 60)
			for i, f in flags do
				local key = string.char(64 + i)
				local state = attr("Flag" .. i) or ""
				f.icon.Visible = mode == "DOMINATION" and phase == "Active"
				if f.icon.Visible then
					if state == "Contested" and f.last ~= state then
						events.push(key, "CONTESTED")
					end
					f.paint(if state == "Contested" then G else tone(state), key)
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
				info ..= "   " .. string.upper(attr("Holder") or "")
			elseif mode == "TDM" or mode == "DOMINATION" then
				info = ""
			end
			status.Text = if phase == "LobbyCountdown"
				then string.upper(team or "") .. "   /   GET READY"
				elseif phase == "Halftime" then "HALFTIME    /    SWITCH SIDES"
				elseif phase == "RoundTransition" then attr("MatchStatus") or ""
				else info
			result.Visible = phase == "Results"
			if result.Visible then
				local winner = attr("MatchWinner")
				verdict.Text = if winner == "Draw" then "DRAW" elseif winner == team then "VICTORY" else "DEFEAT"
				local lines = { "TEAM       OPERATOR       K / D" }
				for _, side in { "Vanta", "Lumen" } do
					for _, p in game.Players:GetPlayers() do
						if p:GetAttribute("VFTeam") == side then
							table.insert(
								lines,
								string.format(
									"%s     %s     %d / %d",
									string.upper(side),
									p.DisplayName,
									p:GetAttribute("VFRoundKills") or 0,
									p:GetAttribute("VFRoundDeaths") or 0
								)
							)
						end
					end
				end
				board.Text = table.concat(lines, "\n")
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
		end
		local reduced = player:GetAttribute("VFReducedMotion") or game.GuiService.ReducedMotionEnabled
		vs.TextSize = 43 + (if reduced then 0 else math.max(0, flashV - now) * 23)
		ls.TextSize = 43 + (if reduced then 0 else math.max(0, flashL - now) * 23)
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
			m.root.Visible = enabled and visible and y > 119 * zoom.Scale and y < size.Y - 131 * zoom.Scale
			part.LocalTransparencyModifier = if enabled then 0 else 1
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
			m.line(col)
			local progress = state:match("%d+%%")
			m.ribbon.Visible = (not i or contested or progress ~= nil or mode ~= "DOMINATION") and x + 154 * s < size.X
			m.text.Text = if not i
				then (if deny then "DENY" else "CONFIRM")
				elseif contested then "CONTESTED"
				elseif progress then "LINK  " .. progress
				else math.round((cam.CFrame.Position - part.Position).Magnitude) .. " ST"
		end
	end
	return update
end
