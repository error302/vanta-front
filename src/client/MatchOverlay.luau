--!strict
local rs = game.ReplicatedStorage
local players = game.Players
local player = players.LocalPlayer
local icons: any = {
	TDM = "✕",
	RELAY = "◆",
	DOMINATION = "⚑",
	["KILL CONFIRMED"] = "◇",
	["SEARCH & DESTROY"] = "◈",
	["FREE FOR ALL"] = "✚",
}
local function attr(key: string): any
	return rs:GetAttribute("VF" .. key)
end
local function teamName(t: string): string
	return if t == "" then "OPEN" else string.upper(t:gsub("Lumen", "BLU"):gsub("Vanta", "RED"))
end
local function line(parent: Instance, y: number, h: number, size: number)
	local t = Instance.new("TextLabel")
	t.BackgroundColor3 = Color3.fromHex("10141A")
	t.BackgroundTransparency = 0.22
	t.BorderSizePixel = 0
	t.TextColor3 = Color3.fromHex("F1F5F7")
	t.Text = ""
	t.Font = Enum.Font.RobotoCondensed
	t.TextSize = size
	t.Position = UDim2.fromOffset(0, y)
	t.Size = UDim2.new(1, 0, 0, h)
	t.Parent = parent
	return t
end
return function(gui: ScreenGui)
	local pane = Instance.new("Frame")
	pane.Name = "Match"
	pane.Visible = false
	pane.BackgroundTransparency = 1
	pane.AnchorPoint = Vector2.new(0.5, 0)
	pane.Size = UDim2.fromOffset(350, 54)
	pane.Position = UDim2.new(0.5, 0, 0, 8)
	pane.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = pane
	local score = line(pane, 0, 29, 19)
	score.RichText = true
	local status = line(pane, 30, 24, 14)
	local verdict = line(pane, 68, 35, 23)
	local board = line(pane, 104, 232, 16)
	local points = line(pane, 55, 22, 15)
	points.TextColor3 = Color3.fromHex("FFD178")
	local previous, untilTime, nextUpdate = 0, 0, 0
	local markers: { [BasePart]: BillboardGui } = {}
	return function(active: boolean)
		pane.Visible = active
		local now = os.clock()
		if now < nextUpdate then
			return
		end
		nextUpdate = now + 0.1
		for p, b in markers do
			if not active or not p:IsDescendantOf(workspace) then
				b:Destroy()
				markers[p] = nil
			end
		end
		if not active then
			previous = 0
			return
		end
		scale.Scale = math.clamp(math.min(gui.AbsoluteSize.X / 760, gui.AbsoluteSize.Y / 395), 0.58, 1.12)
		local phase, mode = attr("MatchPhase"), attr("MatchMode") or ""
		local team = player:GetAttribute("VFTeam")
		local clock = attr("MatchClock") or 0
		local red = if player:GetAttribute("VFColorblind") then "FFBC53" else "FF786A"
		score.Text = string.format(
			'<font color="#83D6FF">BLU  %d</font>    %s  %s   %02d:%02d    <font color="#%s">%d  RED</font>',
			attr("ScoreLumen") or 0,
			icons[mode] or "",
			({ ["KILL CONFIRMED"] = "KC", ["SEARCH & DESTROY"] = "S&D", DOMINATION = "DOM" } :: any)[mode] or mode,
			clock // 60,
			clock % 60,
			red,
			attr("ScoreVanta") or 0
		)
		local info = attr("MatchStatus") or ""
		if mode == "DOMINATION" then
			local flags = {}
			for i = 1, 3 do
				table.insert(flags, string.char(64 + i) .. " [" .. teamName(attr("Flag" .. i) or "") .. "]")
			end
			info = table.concat(flags, "   ")
		elseif mode == "RELAY" then
			info ..= "   /   " .. teamName(attr("Holder") or "")
		elseif mode == "SEARCH & DESTROY" then
			local attack = team == attr("Attack")
			if not attack and attr("ChargeSite") == 0 and not string.find(info, "PLANT ") then
				info = "GUARD A OR B"
			end
			if not attack and attr("ChargeSite") ~= 0 and not string.find(info, "DEFUSE") then
				info ..= "  /  HOLD TO DEFUSE"
			end
			info = "R"
				.. tostring(attr("Round"))
				.. "  "
				.. (if player:GetAttribute("VFOut") then "OUT" elseif attack then "ATTACK" else "DEFEND")
				.. "   /   "
				.. info
		elseif mode == "KILL CONFIRMED" then
			info = "AMBER   CONFIRM     /     BLUE   DENY"
		elseif mode == "FREE FOR ALL" then
			info = "LAST STANDING"
		else
			info = "TEAM DEATHMATCH    /    FIRST TO 75"
		end
		status.Text = if phase == "LobbyCountdown"
			then teamName(team or "") .. "   //   GET READY"
			elseif phase == "Halftime" then "HALFTIME   //   SWITCH SIDES"
			elseif phase == "RoundTransition" then attr("MatchStatus") or ""
			else info
		local results = phase == "Results"
		verdict.Visible = results
		board.Visible = results
		if results then
			local winner = attr("MatchWinner")
			verdict.Text = if winner == "Draw" then "DRAW" elseif winner == team then "VICTORY" else "DEFEAT"
			local rows = { "TEAM        OPERATOR        K  /  D" }
			for _, side in { "Lumen", "Vanta" } do
				for _, p in players:GetPlayers() do
					if p:GetAttribute("VFTeam") == side then
						table.insert(
							rows,
							string.format(
								"%s     %s     %d / %d",
								teamName(side),
								p.DisplayName,
								p:GetAttribute("VFRoundKills") or 0,
								p:GetAttribute("VFRoundDeaths") or 0
							)
						)
					end
				end
			end
			board.Text = table.concat(rows, "\n")
		end
		local value = player.Character and player.Character:GetAttribute("VFTagPoints") or 0
		if value > previous then
			points.Text = if value - previous == 50 then "+50   DENIED" else "+100   CONFIRMED"
			untilTime = now + 0.85
		end
		previous = value
		points.Visible = now < untilTime and not results
		local arena = workspace:FindFirstChild("VF_Arena")
		if not arena then
			return
		end
		for _, p in arena:GetChildren() do
			if not p:IsA("BasePart") then
				continue
			end
			local i = tonumber(p.Name:match("^Zone(%d)$"))
			local tag = p.Name == "DogTag"
			if not i and not tag then
				continue
			end
			local mark = markers[p]
			if not mark then
				mark = Instance.new("BillboardGui")
				mark.Adornee = p
				mark.Size = UDim2.fromOffset(82, 20)
				mark.StudsOffsetWorldSpace = Vector3.yAxis * (if tag then 1.8 else 5)
				mark.AlwaysOnTop = true
				mark.Parent = gui
				line(mark, 0, 20, 14).Name = "Caption"
				markers[p] = mark
			end
			mark.Enabled = phase == "Active"
				and (mode ~= "RELAY" or i == attr("Zone"))
				and (mode ~= "SEARCH & DESTROY" or attr("ChargeSite") == 0 or i == attr("ChargeSite"))
			local caption = mark:FindFirstChild("Caption") :: TextLabel
			if tag then
				local deny = p:GetAttribute("VictimTeam") == team
				p.Color = Color3.fromHex(if deny then "83D6FF" else "FFBC53")
				caption.TextColor3 = p.Color
				caption.Text = if deny then "DENY" else "CONFIRM"
			elseif i then
				local key = if mode == "RELAY"
					then "◆"
					elseif mode == "SEARCH & DESTROY" and i == 3 then "B"
					else string.char(64 + i)
				caption.Text = key
					.. "   "
					.. math.round((workspace.CurrentCamera.CFrame.Position - p.Position).Magnitude)
					.. " st"
				p.LocalTransparencyModifier = if mark.Enabled then 0 else 1
			end
		end
	end
end
