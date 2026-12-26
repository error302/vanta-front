--!strict
local p = game.Players.LocalPlayer
local rs = game.ReplicatedStorage
local A = require(script.Parent.HudArt)
local kit = require(rs.shared.FieldKit)
local audio = require(script.Parent.GameAudio)
local W, C, G = A.white, A.cyan, A.amber
local function sound(id: string)
	audio.Play("Hud" .. id)
	if id == "Activate" or id == "Ready" or id == "Score" then
		task.delay(if id == "Ready" then 0.095 else 0.045, function()
			audio.Play("HudClick", { speed = if id == "Activate" then 1.25 elseif id == "Score" then 0.83 else 1 })
		end)
	end
end
return function(gui: ScreenGui)
	local feed, fs = A.anchor(gui, "EliminationFeed", 1, 0, 302, 92)
	local rows = {}
	for i = 1, 2 do
		local box = A.panel(feed, 0, (i - 1) * 45, 302, 39, 9)
		A.icon(box, "Target", 28, 19, W, 0.71)
		local who = A.label(box, 52, 0, 96, 39, 22, "", W, "l")
		who.TextTruncate = Enum.TextTruncate.AtEnd
		A.label(box, 143, 0, 14, 39, 21, "•", G)
		local what = A.label(box, 168, 0, 131, 39, 22, "", G, "l")
		rows[i] = { box = box, who = who, what = what, expires = 0 }
		box.Visible = false
	end
	local function push(who: string, what: string, col: Color3?)
		do
			local i = 2
			rows[i].expires = rows[1].expires
			rows[i].who.Text = rows[1].who.Text
			rows[i].what.Text = rows[1].what.Text
			rows[i].what.TextColor3 = rows[1].what.TextColor3
		end
		local r = rows[1]
		r.who.Text = who
		r.what.Text = what
		r.what.TextColor3 = col or G
		r.expires = os.clock() + 2.8
	end
	local function operator(player: Player)
		return string.upper((player:GetAttribute("VFOperator") or "op_zero"):gsub("^op_", ""))
	end
	local function observe(other: Player)
		if other == p then
			return
		end
		local n = other:GetAttribute("VFRoundKills") or 0
		other:GetAttributeChangedSignal("VFRoundKills"):Connect(function()
			local v = other:GetAttribute("VFRoundKills") or 0
			if
				v > n
				and gui.Enabled
				and rs:GetAttribute("VFPvP")
				and p:GetAttribute("VFDeployReady") == "DeadHarbor"
			then
				push(operator(other), "ELIMINATION", if other:GetAttribute("VFTeam") == "Vanta" then C else G)
			end
			n = v
		end)
	end
	game.Players.PlayerAdded:Connect(observe)
	for _, pl in game.Players:GetPlayers() do
		observe(pl)
	end
	local score, scale = A.anchor(gui, "PersonalScore", 0.5, 0, 330, 83)
	local amount = A.label(score, 0, 0, 330, 49, 47, "", W, nil, true)
	local reason = A.label(score, 0, 48, 330, 31, 27, "", G)
	local banner, bs = A.anchor(gui, "StreakNotice", 0.5, 0, 452, 68)
	local bannerPanel, tint = A.panel(banner, 0, 0, 452, 68, 17, A.edge, "all")
	A.box(bannerPanel, 108, 10, 2, 48, A.muted)
	local name = A.label(bannerPanel, 125, 3, 315, 37, 29, "", W, "l")
	local detail = A.label(bannerPanel, 126, 37, 300, 25, 22, "", G, "l")
	local shapes = {}
	for i, id in kit.names do
		A.icon(bannerPanel, id, 57, 34, G, 1.12)
		shapes[i] = bannerPanel:FindFirstChild(id)
	end
	local queue = {}
	local area, az = A.anchor(gui, "HarborArrival", 0, 1, 335, 66)
	local panel = A.panel(area, 0, 0, 335, 66, 12)
	A.box(panel, 13, 11, 4, 43, G)
	local entry = A.label(panel, 26, 4, 300, 28, 23, "", W, "l")
	local route = A.label(panel, 26, 32, 300, 27, 18, "", C, "l")
	local function streak(i: number, status: string)
		if status == "ACTIVE" then
			for j = #queue, 1, -1 do
				if queue[j].i == i then
					table.remove(queue, j)
				end
			end
		end
		table.insert(queue, { i = i, status = status })
	end
	local edges = {}
	for i = 0, 3 do
		local edge = A.box(gui, 0, 0, 1, 1, Color3.fromHex("F34B36"), 1)
		edge.Size = if i % 2 == 0 then UDim2.fromScale(0.16, 1) else UDim2.fromScale(1, 0.16)
		edge.Position = UDim2.fromScale(if i == 2 then 0.84 else 0, if i == 3 then 0.84 else 0)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = i * 90
		gradient.Transparency = NumberSequence.new(0, 1)
		gradient.Parent = edge
		table.insert(edges, edge)
	end
	-- A split pennant brackets earned plays below the crosshair. No extra points.
	local pennant = A.box(score, 0, 0, 330, 49)
	local strokes = {}
	for _, side in { -1, 1 } do
		local function slash(x: number, y: number, u: number, v: number, color: Color3)
			table.insert(strokes, A.line(pennant, 165 + side * x, y, 165 + side * u, v, 4, color))
		end
		slash(78, 13, 65, 34, G)
		slash(90, 13, 77, 34, C)
		slash(91, 13, 119, 13, C)
	end
	local lastDown = -10
	local tally = 0
	local lastStamp = nil
	local prev = { 0, 0, 0, 0, 0 }
	local oldHealth = 0
	local start, notice, arrival, damage = -10, -10, -10, -10
	local lastTier = 0
	local size = Vector2.zero
	local lastTouch = false
	local base = 1
	local function update(h: Humanoid, c: Model, now: number)
		local stamp = h:GetAttribute("VFSpawnAt")
		local reduced = p:GetAttribute("VFReducedMotion") == true or game.GuiService.ReducedMotionEnabled
		local touch = game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
		if size ~= gui.AbsoluteSize or touch ~= lastTouch then
			lastTouch = touch
			size = gui.AbsoluteSize
			base = math.min(size.X / 1672, size.Y / 790, 1.4)
			local small = size.X < 900 or size.Y < 440
			fs.Scale = math.max(base, if small then 0.415 else 0.63)
			-- Reserve the launcher, the mobile menu and the full slide-in distance.
			local offset = if touch
				then math.ceil(68 * math.clamp(math.min(size.Y / 375, size.X / 690), 0.8, 1.12)) + 47
				else 64
			local edge = offset + math.ceil(fs.Scale * 28)
			local tight = size.X / 2 - edge - 302 * fs.Scale < math.min(310 * size.X / 1640, 310 * size.Y / 780) + 6
			feed.Position =
				UDim2.new(1, -edge, 0, if tight then math.max(32, 55 * base + 6) else (if small then 10 else 20))
			az.Scale = math.max(base, 0.52)
			area.Position = UDim2.new(0, 16, 1, -math.max(100, 135 * base))
		end
		if stamp ~= lastStamp then
			lastStamp = stamp
			table.clear(queue)
			for _, r in rows do
				r.expires = 0
			end
			for i = 1, 5 do
				prev[i] = 0
			end
			oldHealth = h.Health
			lastDown = -10
			tally = 0
			start, notice, damage = -10, -10, -10
			arrival = if p:GetAttribute("VFEntry") and p:GetAttribute("VFDeployReady") == "DeadHarbor" then now else -10
			if arrival == now then
				audio.Play("HarborDrop")
				entry.Text = "DH  /  " .. p:GetAttribute("VFEntry")
				route.Text = if rs:GetAttribute("VFPvP")
					then require(rs.shared.GameModeConfig).Get(rs:GetAttribute("VFMatchMode")).objective
					else "QUAY   /   EXCHANGE   /   NORTH SHED"
			end
		end
		if h.Health < oldHealth then
			damage = now
			arrival = -10
		end
		oldHealth = h.Health
		local fade = math.max(
			if h.Health < 32 then 0.19 else 0,
			(if reduced then 0.23 else 0.52) * math.max(0, 1 - (now - damage) / 0.42)
		)
		for _, edge in edges do
			edge.BackgroundTransparency = 1 - fade
		end
		area.Visible = now - arrival < 2.1 and size.X >= 900 and now - start > 1.2
		local delta, caption = 0, ""
		local highlight = nil
		for i, key in kit.counters do
			local v = c:GetAttribute(key) or 0
			local diff = v - prev[i]
			prev[i] = v
			if diff > 0 then
				delta += diff * kit.weights[i]
				if i == 1 then
					push(operator(p), "ELIMINATION")
					caption = "ELIMINATION"
					highlight = kit.highlight(v, diff, now - lastDown, h.Health / math.max(1, h.MaxHealth))
					lastDown = now
					sound("Score")
				elseif i == 2 then
					caption = "HEADSHOT"
				elseif i == 3 then
					caption = "RELAY CAPTURE"
				elseif i == 4 then
					caption = "CAPTURE"
					sound("Score")
				else
					caption = if diff == 50 then "DENIED" else "CONFIRMED"
				end
			end
		end
		if delta > 0 then
			-- Combine attribute packets that arrive on adjacent frames.
			local merge = now - start < 0.16
			tally = if merge then tally + delta else delta
			start = now
			amount.Text = "+" .. tally
			if highlight or not (merge and pennant.Visible) then
				reason.Text = highlight or caption
				pennant.Visible = highlight ~= nil
			end
		end
		local age = now - start
		score.Visible = age < 1.18
		if score.Visible then
			local t = math.clamp((age - 0.83) / 0.35, 0, 1)
			scale.Scale = math.max(0.53, base) * (if reduced then 1 else 1 + 0.24 * math.max(0, 1 - age / 0.16))
			score.Position =
				UDim2.new(0.5, 0, 0.5, math.max(37, base * 76) - (if reduced then 0 else 12 * math.min(1, age / 0.68)))
			if pennant.Visible then
				for _, stroke in strokes do
					stroke.BackgroundTransparency = t
				end
			end
			for _, tgt in { amount, reason } do
				tgt.TextTransparency = t
				tgt.TextStrokeTransparency = 0.05 + 0.95 * t
			end
		end
		for i, r in rows do
			r.box.Visible = r.expires > now
			if r.box.Visible then
				r.box.Position = UDim2.fromOffset(
					if reduced then 0 else 28 * math.max(0, 1 - (now + 2.8 - r.expires) / 0.14) ^ 2,
					(i - 1) * 45
				)
			end
		end
		local item = queue[1]
		if item and (now - notice > 1.5 or item.status == "ACTIVE") then
			table.remove(queue, 1)
			local i = item.i
			lastTier = i
			notice = now
			local active = item.status == "ACTIVE"
			name.Text = kit.names[i] .. " " .. item.status
			detail.Text = kit.tiers[i] .. " POINTS"
			detail.TextColor3 = if active then C else G
			tint(if active then C else A.edge)
			for j, f in shapes do
				f.Visible = j == i
			end
			sound(if active then "Activate" else "Ready")
		end
		local ageB = now - notice
		banner.Visible = ageB < 1.43 and lastTier > 0
		if banner.Visible then
			bs.Scale = math.max(0.45, base)
			local top = if rs:GetAttribute("VFPvP") then math.max(52, 132 * base) else math.max(56, 110 * base)
			banner.Position = UDim2.new(
				0.5,
				0,
				0,
				math.min(top, size.Y * 0.32) - (if reduced then 0 else 12 * math.max(0, 1 - ageB / 0.14) ^ 2)
			)
		end
	end
	return { update = update, streak = streak, sound = sound, push = push }
end
