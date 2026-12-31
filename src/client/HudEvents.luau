--!strict
local p = game.Players.LocalPlayer
local rs = game.ReplicatedStorage
local A = require(script.Parent.HudArt)
local Rewards = require(rs.shared.RewardSelection)
local kit = require(rs.shared.FieldKit)
local mobile = require(rs.shared.MobileLayout)
local EffectLevels = require(rs.shared.EffectLevels)
local HurtDirection = require(rs.shared.HurtDirection)
local guiService = game:GetService("GuiService")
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
return function(gui: ScreenGui, aimLayer: ScreenGui)
	local feed, fs = A.anchor(gui, "EliminationFeed", 1, 0, 302, 92)
	local rows = {}
	for i = 1, 2 do
		local box = A.box(feed, 0, (i - 1) * 32, 302, 31)
		local who = A.label(box, 0, 0, 126, 31, 21, "", W, "r")
		who.TextTruncate = Enum.TextTruncate.AtEnd
		A.icon(box, "Target", 150, 15, W, 0.54)
		local what = A.label(box, 174, 0, 128, 31, 20, "", G, "l")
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
	local score, scale = A.anchor(gui, "PersonalScore", 0, 0.5, 293, 38)
	local amount = A.label(score, 0, 0, 79, 38, 33, "", Color3.fromHex("FFCF73"), "r")
	local reason = A.label(score, 92, 1, 200, 36, 22, "", W, "l")
	local precision = Color3.fromHex("FFCB74")
	local standard = Color3.fromHex("FFCF73")
	local strong = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	local normal = reason.FontFace
	local banner, bs = A.anchor(gui, "StreakNotice", 0.5, 0, 452, 68)
	local bannerPanel = A.wash(banner, 0, 0, 452, 68)
	local signal = A.box(bannerPanel, 108, 12, 3, 44, G)
	local name = A.label(bannerPanel, 125, 3, 315, 37, 29, "", W, "l")
	local detail = A.label(bannerPanel, 126, 37, 300, 25, 22, "", G, "l")
	local shape: Instance? = nil
	local queue = {}
	local area, az = A.anchor(gui, "HarborArrival", 0, 1, 335, 66)
	local panel = A.wash(area, 0, 0, 335, 66)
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
			-- Confirm the input before queued readiness announcements.
			table.insert(queue, 1, { i = i, status = status })
			return
		end
		table.insert(queue, { i = i, status = status })
	end
	local edges = {}
	for i = 0, 3 do
		-- Feedback follows the camera viewport. Interactions stay in the device safe area.
		local edge = A.box(aimLayer, 0, 0, 1, 1, Color3.fromHex("E03C30"), 1)
		edge.Name = "ImpactEdge" .. i
		edge.ZIndex = 0
		edge.Size = if i % 2 == 0 then UDim2.fromScale(0.16, 1) else UDim2.fromScale(1, 0.16)
		edge.Position = UDim2.fromScale(if i == 2 then 0.84 else 0, if i == 3 then 0.84 else 0)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = i * 90
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.35, 0.68),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = edge
		table.insert(edges, edge)
	end
	-- FEEL-PASS-34: pooled damage direction markers. The server marks the
	-- attacker position on the character (VFHitFrom / VFHitAt). A marker sits
	-- at the hit bearing around the centre and fades on its own. It is
	-- information, not a flash: Reduce flash only lowers its opacity.
	local hurt = {}
	for i = 1, 2 do
		local pivot = A.box(aimLayer, 0, 0, 0, 0, Color3.fromHex("FF4A3A"), 1)
		pivot.Name = "HurtDirection" .. i
		pivot.AnchorPoint = Vector2.new(0.5, 0.5)
		pivot.Position = UDim2.fromScale(0.5, 0.5)
		pivot.BackgroundTransparency = 1
		pivot.Visible = false
		-- Bright bar with a dark underlay so the marker reads on red and orange
		-- container walls, not only on sky or concrete.
		local parts = {}
		for _, spec in
			{
				{ "Halo", 68, 12, "07101A", 0, 0.62 },
				{ "TipHalo", 32, 7, "07101A", -9, 0.62 },
				{ "Arc", 58, 6, "FF5148", 0, 1 },
				{ "Tip", 28, 3, "FFEDE8", -9, 0.8 },
			}
		do
			local bar = Instance.new("Frame")
			bar.Name = spec[1]
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Size = UDim2.fromOffset(spec[2], spec[3])
			bar.BackgroundColor3 = Color3.fromHex(spec[4])
			bar.BorderSizePixel = 0
			bar.Parent = pivot
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = bar
			parts[#parts + 1] = { frame = bar, lift = spec[5], weight = spec[6] }
		end
		hurt[i] = { pivot = pivot, parts = parts, at = -10, direction = Vector3.zero }
	end
	local nextHurt = 0
	local lastHurtAt: any = nil
	-- Highlights earn a short amber underline, with the same points as before.
	local pennant = A.box(score, 92, 33, 53, 2, G)
	local medals = require(script.Parent.FieldMedals)(gui)
	local lastDown = -10
	local tally = 0
	local lastStamp = nil
	local prev = { 0, 0, 0, 0, 0 }
	local oldHealth = 0
	local start, notice, arrival, damage = -10, -10, -10, -10
	local lastTier = 0
	local size = Vector2.zero
	local lastTouch = false
	local lastMatch = false
	local insetChanged = guiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
		size = Vector2.zero
	end)
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		size = Vector2.zero
	end)
	gui.Destroying:Once(function()
		insetChanged:Disconnect()
	end)
	local noticeCenter, noticeY, noticeScale = 0, 0, 0
	local base = 1
	-- FEEL-PASS-34: death and pickup cues use their own signals, because the
	-- live render path stops on the lethal frame (Health > 0 gate). Health
	-- regeneration is not a pickup; only repair and the guard-kill reward are.
	local function watchBody(character: Model?)
		local body = character
			and (character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5))
		if not body or not body:IsA("Humanoid") then
			return
		end
		local last = body.Health
		body:GetPropertyChangedSignal("Health"):Connect(function()
			local health = body.Health
			if last > 0 and health <= 0 then
				audio.Play("DeathDown")
			end
			last = health
		end)
		body:GetAttributeChangedSignal("VFRepairAt"):Connect(function()
			audio.Play("HudPickup", { speed = 1.12 })
		end)
	end
	task.spawn(function()
		watchBody(p.Character)
	end)
	p.CharacterAdded:Connect(function(character)
		task.spawn(watchBody, character)
	end)
	rs:GetAttributeChangedSignal("VFRelayGunKill"):Connect(function()
		if rs:GetAttribute("VFRelayGunKill") == true then
			-- Guard-kill health reward during the relay.
			audio.Play("HudPickup", { speed = 1.16 })
		end
	end)
	local function update(h: Humanoid, c: Model, now: number)
		local stamp = h:GetAttribute("VFSpawnAt")
		local reduced = p:GetAttribute("VFReducedMotion") == true or game.GuiService.ReducedMotionEnabled
		-- FEEL-PASS-33: damage edges follow Reduce flash; score pop and banner
		-- travel follow Reduce camera shake. Both default to Low.
		local shake = EffectLevels.Shake(p:GetAttribute("VFReduceShake"))
		local flash = EffectLevels.Flash(p:GetAttribute("VFReduceFlash"), p:GetAttribute("VFReducedFlash"))
		if reduced then
			flash *= 0.5
			shake *= 0.5
		end
		local touch = game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
		local match = rs:GetAttribute("VFPvP") == true
		if size ~= gui.AbsoluteSize or touch ~= lastTouch or match ~= lastMatch then
			lastMatch = match
			lastTouch = touch
			size = gui.AbsoluteSize
			base = math.min(size.X / 1672, size.Y / 790, 1.4)
			local small = size.X < 900 or size.Y < 440
			if size.X < size.Y then
				local bands =
					mobile.portraitBands(size.X, size.Y, gui.AbsolutePosition.Y, guiService:GetGuiInset().Y, match)
				noticeCenter, noticeY, noticeScale = bands.noticeCenter, bands.noticeTop, bands.noticeScale
			else
				local hud = mobile.hud(size.X, size.Y)
				local below = hud.header + (if match
					then 4 + 99 * hud.match
					else math.ceil(48 * hud.solo) + 1 + 24 * math.max(0.72, hud.solo))
				noticeCenter = size.X / 2
				noticeY = math.ceil(below) + 5
				noticeScale = math.max(0.45, base)
			end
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
			medals.reset()
			table.clear(queue)
			for _, r in rows do
				r.expires = 0
			end
			for i = 1, 5 do
				prev[i] = c:GetAttribute(kit.counters[i]) or 0
			end
			oldHealth = h.Health
			lastDown = -10
			tally = 0
			start, notice, damage = -10, -10, -10
			lastHurtAt = nil
			for _, m in hurt do
				m.at = -10
			end
			arrival = if p:GetAttribute("VFEntry") and p:GetAttribute("VFDeployReady") == "DeadHarbor" then now else -10
			if arrival == now then
				audio.Play("HarborDrop")
				entry.Text = "DH  /  " .. p:GetAttribute("VFEntry")
				route.Text = if rs:GetAttribute("VFPvP")
					then require(rs.shared.GameModeConfig).Get(rs:GetAttribute("VFMatchMode")).objective
					else "QUAY   /   EXCHANGE   /   NORTH SHED"
			else
				-- FEEL-PASS-34: every other spawn (arena, training, re-entry) gets a short cue.
				audio.Play("SpawnReady")
			end
		end
		if h.Health < oldHealth then
			damage = now
			arrival = -10
		end
		oldHealth = h.Health
		-- Freeze the incoming direction at impact, then project it against
		-- the current heading. This never tracks an attacker after the hit.
		local hitAt = c:GetAttribute(HurtDirection.AtAttr)
		local cam = workspace.CurrentCamera
		if typeof(hitAt) == "number" and hitAt ~= lastHurtAt and cam then
			local from = c:GetAttribute(HurtDirection.FromAttr)
			if typeof(from) == "Vector3" then
				lastHurtAt = hitAt
				local at = HurtDirection.LocalStart(hitAt, workspace:GetServerTimeNow(), now)
				if at then
					local root = h.RootPart
					local origin = if root then root.Position else cam.CFrame.Position
					nextHurt = nextHurt % #hurt + 1
					local slot = hurt[nextHurt]
					slot.at = at
					slot.direction = from - origin
				end
			end
		end
		local directed = false
		local aimSize = aimLayer.AbsoluteSize
		local radius = math.clamp(math.min(aimSize.X, aimSize.Y) * 0.22, 64, 160)
		for _, m in hurt do
			local alpha = HurtDirection.Visual(now - m.at, flash)
			m.pivot.Visible = alpha > 0.01 and cam ~= nil
			if m.pivot.Visible and cam then
				directed = true
				m.pivot.Rotation = HurtDirection.Bearing(cam.CFrame.LookVector, Vector3.zero, m.direction)
				for _, part in m.parts do
					part.frame.Position = UDim2.fromOffset(0, -radius + part.lift)
					part.frame.BackgroundTransparency = 1 - alpha * part.weight
				end
			end
		end
		-- A directed hit replaces the uniform edge tint with its bearing marker.
		-- Low health keeps the steady edge veil at every level.
		local fade = math.max(
			if h.Health < 32 then 0.16 else 0,
			if directed then 0 else (if reduced then 0.23 else 0.52) * flash * math.max(0, 1 - (now - damage) / 0.42)
		)
		for _, edge in edges do
			edge.BackgroundTransparency = 1 - fade
		end
		area.Visible = now - arrival < 2.1 and size.X >= 900 and now - start > 1.2
		local delta, caption = 0, ""
		local downs, heads, captures = 0, 0, 0
		local headshot = false
		local highlight = nil
		for i, key in kit.counters do
			local v = c:GetAttribute(key) or 0
			local diff = v - prev[i]
			prev[i] = v
			if diff > 0 then
				delta += diff * kit.weights[i]
				if i == 1 then
					downs = diff
					push(operator(p), "ELIMINATION")
					caption = "ELIMINATION"
					highlight = kit.highlight(v, diff, now - lastDown, h.Health / math.max(1, h.MaxHealth))
					lastDown = now
					sound("Score")
				elseif i == 2 then
					heads = diff
					headshot = true
				elseif i == 3 then
					captures += diff
					caption = "RELAY CAPTURE"
				elseif i == 4 then
					captures += diff
					caption = "CAPTURE"
					sound("Score")
				else
					caption = if diff == 50 then "DENIED" else "CONFIRMED"
				end
			end
		end
		if delta > 0 then
			if downs + heads + captures > 0 then
				medals.record(now, downs, heads, captures, highlight == "BREAKWATER")
			end
			-- Combine attribute packets that arrive on adjacent frames.
			local merge = now - start < 0.16
			tally = if merge then tally + delta else delta
			start = now
			amount.Text = "+" .. tally
			local callout = kit.callout(reason.Text, highlight or (if headshot then "HEADSHOT" else caption), merge)
			local precise = callout == "HEADSHOT"
			local featured = precise or callout == "CROSSFLOW" or callout == "BREAKWATER"
			reason.Text = callout
			reason.FontFace = if featured then strong else normal
			reason.TextColor3 = if precise then precision else W
			amount.TextColor3 = if precise then W else standard
			pennant.Visible = featured
			pennant.BackgroundColor3 = if precise then precision else G
		end
		local age = now - start
		score.Visible = age < 1.18
		if score.Visible then
			local t = math.clamp((age - 0.83) / 0.35, 0, 1)
			local rise = if reduced then 0 else math.min(1, age / 0.42)
			scale.Scale = math.max(0.5, base) * (if reduced then 1 else 1 + 0.10 * shake * math.max(0, 1 - age / 0.14))
			-- Touch keeps a shorter, lower line clear of the aim and fire buttons.
			score.AnchorPoint = if touch then Vector2.new(0.5, 0) else Vector2.new(0, 0.5)
			score.Position = if touch
				then UDim2.new(0.5, 0, 0.5, math.max(32, base * 68) - 5 * rise)
				else UDim2.new(0.5, math.max(34, base * 58), 0.5, -base * (10 + 11 * rise))
			if pennant.Visible then
				pennant.BackgroundTransparency = t
			end
			for _, tgt in { amount, reason } do
				tgt.TextTransparency = t
				tgt.TextStrokeTransparency = 0.21 + 0.79 * t
			end
		end
		for i, r in rows do
			r.box.Visible = r.expires > now
			if r.box.Visible then
				r.box.Position = UDim2.fromOffset(
					if reduced then 0 else 28 * math.max(0, 1 - (now + 2.8 - r.expires) / 0.14) ^ 2,
					(i - 1) * 32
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
			name.Text = Rewards.names[i] .. " " .. item.status
			name.TextSize = math.min(29, math.floor(520 / #name.Text))
			detail.Text = Rewards.cost[i] .. " POINTS"
			detail.TextColor3 = if active then C else G
			signal.BackgroundColor3 = detail.TextColor3
			if shape then
				shape:Destroy()
			end
			A.icon(bannerPanel, Rewards.names[i], 57, 34, G, 1.12)
			shape = bannerPanel:FindFirstChild(Rewards.names[i])
			sound(if active then "Activate" else "Ready")
		end
		local ageB = now - notice
		banner.Visible = ageB < 1.43 and lastTier > 0 and noticeScale > 0
		medals.step(now, noticeCenter, noticeY, size.Y, reduced, banner.Visible or noticeScale <= 0)
		if banner.Visible then
			bs.Scale = noticeScale
			-- Enter inside the reserved lane, never slide over the objective text.
			local offset = if reduced then 0 else 3 * shake * math.max(0, 1 - ageB / 0.14) ^ 2
			banner.Position = UDim2.fromOffset(noticeCenter, noticeY - offset)
		end
	end
	return { update = update, streak = streak, sound = sound, push = push }
end
