--!strict
-- The server owns the result, level, save acknowledgement and return clock.
local shared = game.ReplicatedStorage.shared
local photo = require(shared.Config.BrandAssets).MapImages.DeadHarbor
local tweenService = game:GetService("TweenService")
local hex = Color3.fromHex
local white, muted, gold, ice = hex("F7FAFC"), hex("C0D2DC"), hex("FFCB74"), hex("6AECEF")
local center, right = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local function frame(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3?)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color or white
	f.BackgroundTransparency = if color then 0 else 1
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.Parent = parent
	return f
end

local function gradient(item: GuiObject, a: Color3, b: Color3, angle: number)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = angle
	g.Parent = item
	return g
end

return function(owner: ScreenGui, relayCount: number)
	local player = game.Players.LocalPlayer
	local screen = Instance.new("ScreenGui")
	screen.Name = "VF_SoloDebrief"
	screen.DisplayOrder = 24
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screen.ClipToDeviceSafeArea = false
	screen.Enabled = false
	screen.Parent = owner.Parent
	local root = frame(screen, "SoloAccountResult", 0, 0, 0, 0, hex("102637"))
	root.Size = UDim2.fromScale(1, 1)
	root.Visible = false
	local vista = Instance.new("ImageLabel")
	vista.Name = "DeadHarbor"
	vista.Size = root.Size
	vista.BackgroundTransparency = 1
	vista.ScaleType = Enum.ScaleType.Crop
	vista.Image = if photo > 0 then "rbxassetid://" .. photo else ""
	vista.ImageColor3 = hex("93BACC")
	vista.Parent = root
	local veil = frame(root, "Atmosphere", 0, 0, 0, 0, Color3.new(1, 1, 1))
	veil.Size = root.Size
	local shade = gradient(veil, hex("040911"), hex("0A1D2A"), -25)
	shade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.01),
		NumberSequenceKeypoint.new(0.49, 0.1),
		NumberSequenceKeypoint.new(0.84, 0.38),
		NumberSequenceKeypoint.new(1, 0.14),
	})
	local canvas = frame(root, "SafeContent", 0, 0, 1000, 420)
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.52)
	local scale = Instance.new("UIScale")
	scale.Parent = canvas
	local caps: { [UITextSizeConstraint]: number } = {}
	local function label(
		parent: Instance,
		name: string,
		value: string,
		x: number,
		y: number,
		w: number,
		h: number,
		size: number,
		color: Color3,
		align: Enum.TextXAlignment?
	)
		local l = Instance.new("TextLabel")
		l.Name, l.Text, l.TextColor3 = name, value, color
		l.BackgroundTransparency = 1
		l.Position, l.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		l.TextXAlignment = align or Enum.TextXAlignment.Left
		local face = Font.fromEnum(if size >= 30 then Enum.Font.Oswald else Enum.Font.RobotoCondensed)
		if size >= 30 or name == "Mode" then
			face.Weight = Enum.FontWeight.Bold
		end
		l.FontFace = face
		l.TextSize = size
		l.TextScaled = true
		local cap = Instance.new("UITextSizeConstraint")
		cap.MinTextSize, cap.MaxTextSize = 1, size
		cap.Parent = l
		caps[cap] = size
		l.Parent = parent
		return l
	end
	local summary = frame(canvas, "Run", 0, 0, 470, 350)
	for i = 0, 2 do
		frame(summary, "Slash", 5 + i * 11, 6, 7, 20, gold).Rotation = 23
	end
	label(summary, "Mode", "SOLO RELAY     /     DEAD HARBOR", 51, 0, 419, 32, 22, gold)
	local title = label(summary, "Outcome", "", 0, 33, 470, 88, 75, white)
	local steps = {}
	for i = 1, relayCount do
		local pip = frame(summary, "Link" .. i, 4 + (i - 1) * 26, 134, 18, 14, ice)
		steps[i] = pip
	end
	local linked = label(summary, "Linked", "", 12 + relayCount * 26, 122, 370, 36, 23, muted)
	local earned = label(summary, "EarnedXP", "", 0, 166, 470, 88, 78, ice)
	local guidance = label(summary, "FirstLink", "Link a relay to earn XP", 0, 257, 460, 34, 24, muted)
	local lines = {}
	local keys = { "COMPLETION", "PARTICIPATION", "OBJECTIVE", "OUTCOME" }
	local names = { "Match completion", "Participation", "Relays linked", "Victory bonus" }
	for i, key in keys do
		local row = frame(summary, key, 0, 0, 410, 32)
		label(row, "Reason", names[i], 0, 0, 267, 32, 23, muted)
		local value = label(row, key .. "Value", "", 270, 0, 140, 32, 24, white, right)
		lines[i] = { row = row, value = value }
	end
	local career = frame(canvas, "Career", 540, 0, 460, 350)
	-- Faceted VANTA mark with a level in the cutout. The rank supplies its metal tint.
	local crest = frame(career, "Insignia", 230, 104, 0, 0)
	local facets = {}
	for _, sign in { -1, 1 } do
		for i = 0, 2 do
			local wing = frame(crest, "Wing", sign * (108 - 14 * i), -18 + i * 16, 68 - i * 6, 8, white)
			wing.AnchorPoint = Vector2.new(0.5, 0.5)
			wing.Rotation = -sign * 18
			gradient(wing, hex("476C82"), white, if sign < 0 then 0 else 180)
		end
		local blade = frame(crest, "Blade", sign * 46, 0, 19, 158, white)
		blade.AnchorPoint = Vector2.new(0.5, 0.5)
		blade.Rotation = sign * 34
		table.insert(facets, gradient(blade, white, muted, 90))
		local edge = frame(crest, "Edge", sign * 38, -5, 3, 141, gold)
		edge.AnchorPoint, edge.Rotation = Vector2.new(0.5, 0.5), sign * 34
	end
	frame(crest, "Point", -6, 74, 12, 12, gold).Rotation = 45
	local levelTitle = label(crest, "LevelLabel", "LEVEL", -47, -70, 94, 25, 18, gold, center)
	local level = label(crest, "Level", "", -42, -50, 84, 62, 51, white, center)
	local rank = label(career, "Rank", "", 0, 193, 460, 56, 46, white, center)
	local rail = frame(career, "Progress", 10, 269, 440, 9, hex("415364"))
	local fill = frame(rail, "Earned", 0, 0, 0, 9, white)
	gradient(fill, hex("13AECF"), ice, 0)
	local current = label(career, "LevelXP", "", 10, 287, 165, 36, 22, white)
	local nextRank = label(career, "NextRank", "", 175, 287, 275, 36, 22, ice, right)
	local footer = frame(canvas, "Footer", 0, 368, 1000, 52)
	local rule = frame(footer, "Rule", 0, 0, 0, 1, muted)
	rule.Size, rule.BackgroundTransparency = UDim2.new(1, 0, 0, 1), 0.58
	local save = label(footer, "PersistenceStatus", "", 0, 9, 480, 36, 21, gold)
	local timer = label(footer, "Return", "", 0, 9, 420, 36, 21, white, right)
	local function layout()
		local size = root.AbsoluteSize
		local stack = size.Y > size.X
		local w, h = if stack then 470 else 1000, if stack then 800 else 420
		canvas.Size = UDim2.fromOffset(w, h)
		scale.Scale = math.max(0.05, math.min(size.X * 0.89 / w, size.Y * 0.87 / h))
		career.Position = if stack then UDim2.fromOffset(5, 355) else UDim2.fromOffset(540, 0)
		footer.Position = UDim2.fromOffset(0, if stack then 713 else 368)
		footer.Size = UDim2.fromOffset(w, if stack then 87 else 52)
		save.Size = UDim2.fromOffset(w / (if stack then 1 else 2), 36)
		timer.Position = UDim2.fromOffset(if stack then 0 else w - 420, if stack then 44 else 9)
		timer.TextXAlignment = if stack then Enum.TextXAlignment.Left else right
		local factor = math.clamp((player:GetAttribute("VFTextScale") or 100) / 100, 0.85, 1.3)
		for cap, base in caps do
			cap.MaxTextSize = math.clamp(math.round(base * factor * math.max(1, scale.Scale)), 1, 100)
		end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	local settings = player:GetAttributeChangedSignal("VFTextScale"):Connect(layout)
	layout()
	local captured: number? = nil
	local previous, shown, tween = nil, nil, nil :: Tween?
	local function hide()
		if not root.Visible and captured == nil then
			return
		end
		if tween then
			tween:Cancel()
		end
		tween, shown, captured, previous = nil, nil, nil, nil
		screen.Enabled, root.Visible = false, false
	end
	-- Leave the screen in the same frame that the lobby claims focus, even
	-- when the next relay HUD heartbeat is still a tenth of a second away.
	local menu = player:GetAttributeChangedSignal("VFMenuOpen"):Connect(function()
		if player:GetAttribute("VFMenuOpen") then
			hide()
		end
	end)
	local function observe(count: number)
		if root.Visible then
			hide()
		end
		if captured == nil then
			previous = player:GetAttribute("VFLastAwardId")
		end
		captured = count
	end
	local function update(
		subject: Player,
		mode: string,
		outcome: string,
		left: number,
		finish: number?,
		best: number,
		record: boolean
	)
		root.Visible, screen.Enabled = true, true
		local won = outcome == "Complete"
		title.Text = if won then "ALL RELAYS ONLINE" else "TIME EXPIRED"
		local count = if won then relayCount else captured
		for i, pip in steps do
			pip.Visible = count ~= nil
			pip.BackgroundColor3 = if count and i <= count then ice else hex("465A6B")
		end
		linked.Text = if count then string.format("%d / %d RELAYS LINKED", count, relayCount) else ""
		if won and finish then
			linked.Text = string.format("%.1fs   /   ", finish)
				.. (if record then "NEW BEST" else string.format("BEST   %.1fs", best))
		end
		timer.Text = string.format("RETURNING TO LOBBY     %02d", left)
		local source = shared:FindFirstChild("ResultProgress")
		local data = source
			and require(source :: ModuleScript).Read(function(key: string)
				return subject:GetAttribute(key)
			end, mode, outcome)
		if not data or data.id == previous or captured == nil then
			shown = nil
			earned.Text, save.Text = "XP PENDING", "AWAITING MATCH RESULT"
			save.TextColor3, career.Visible = gold, false
			guidance.Visible = false
			for _, line in lines do
				line.row.Visible = false
			end
			return
		end
		save.Text = data.status
		save.TextColor3 = if data.saved then muted else gold
		career.Visible = true
		if shown == data.id then
			return
		end
		shown = data.id
		guidance.Visible = data.total == 0
		earned.Text = string.format("+%d XP", data.total)
		local n = 0
		for i, line in lines do
			local points = data.values[i]
			line.row.Visible = points > 0
			line.value.Text = string.format("+%d XP", points)
			if points > 0 then
				line.row.Position = UDim2.fromOffset(0, 257 + n * 33)
				n += 1
			end
		end
		local progress = data.progress
		levelTitle.Text = if progress.into < data.total then "LEVEL UP" else "LEVEL"
		level.Text, rank.Text = tostring(progress.level), progress.rank.name
		current.Text = string.format("%d / %d XP", progress.into, progress.span)
		nextRank.Text = data.nextText
		for _, g in facets do
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, white),
				ColorSequenceKeypoint.new(0.42, hex(progress.rank.accent)),
				ColorSequenceKeypoint.new(0.52, hex("4F667B")),
				ColorSequenceKeypoint.new(1, white),
			})
		end
		local goal = UDim2.fromScale(progress.fraction, 1)
		if player:GetAttribute("VFReducedMotion") or game.GuiService.ReducedMotionEnabled or data.total == 0 then
			fill.Size = goal
		else
			fill.Size = UDim2.fromScale(math.max(0, progress.into - data.total) / progress.span, 1)
			tween = tweenService:Create(
				fill,
				TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = goal }
			)
			tween:Play()
		end
	end
	return {
		observe = observe,
		update = update,
		hide = hide,
		destroy = function()
			hide()
			settings:Disconnect()
			menu:Disconnect()
			screen:Destroy()
		end,
	}
end
