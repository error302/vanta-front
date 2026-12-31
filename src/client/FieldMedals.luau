--!strict
-- Single pooled flight medal. Keep the reticle and the scorestreak notification lane clear.
local A = require(script.Parent.HudArt)
local Run = require(game.ReplicatedStorage.shared.MedalRun)
local hex = Color3.fromHex
local function metal(shadow: string, body: string, light: string)
	local key = ColorSequenceKeypoint.new
	return ColorSequence.new({
		key(0, hex(shadow)),
		key(0.15, hex(body)),
		key(0.32, hex(light)),
		key(0.47, hex(body)),
		key(0.52, hex(shadow)),
		key(0.8, hex(body)),
		key(1, hex(light)),
	})
end
local silver = metal("3D5361", "C0D6E2", "FFFFFF")
local gold = metal("753613", "EBA84A", "FFFACE")
local ice = metal("0E4965", "36C9F3", "F0FCFF")
local fire = metal("821D16", "FF7035", "FFF1BB")
local ink = hex("08121D")
local function die(parent: Instance)
	local face = A.box(parent, 38, 1, 154, 96)
	local highlights = {}
	local function part(
		host: Instance,
		x: number,
		y: number,
		w: number,
		h: number,
		r: number,
		round: boolean,
		tint: ColorSequence?,
		adaptive: boolean?
	)
		local f = A.box(host, x, y, w, h, if tint then Color3.new(1, 1, 1) else ink)
		f.AnchorPoint = Vector2.one / 2
		f.Rotation = r
		if round then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = f
		end
		if tint then
			local g = Instance.new("UIGradient")
			g.Color = tint
			g.Rotation = 62 - r
			g.Parent = f
			if adaptive then
				table.insert(highlights, g)
			end
		end
		return f
	end
	for s = -1, 1, 2 do
		for i = 0, 3 do
			local x, y = 77 + s * (49 - 4 * i), 29 + 10 * i
			local angle = -s * (22 + i * 4)
			part(face, x, y, 54 - i * 6, 13, angle, false, nil)
			part(face, x, y - 1, 50 - i * 6, 9, angle, false, if i == 0 then gold else silver, i == 0)
		end
		for i = 0, 3 do
			part(face, 77 + s * (39 - i * 5), 58 + i * 7, 7, 16, -s * (21 + i * 10), true, gold, true)
		end
	end
	part(face, 77, 47, 82, 82, 0, true, nil)
	part(face, 77, 46, 78, 78, 0, true, silver)
	part(face, 77, 46, 70, 70, 0, true, nil)
	part(face, 77, 46, 65, 65, 0, true, gold, true)
	part(face, 77, 46, 58, 58, 0, true, nil)
	for i = 0, 3 do
		local a = i * math.pi / 2
		part(face, 77 + math.cos(a) * 36, 46 + math.sin(a) * 36, 8, 8, 45, false, gold, true)
	end
	local function layer()
		return A.box(face, 0, 0, 154, 96)
	end
	local scope = layer()
	part(scope, 77, 46, 37, 37, 0, true, silver)
	part(scope, 77, 46, 30, 30, 0, true, nil)
	for side = -1, 1, 2 do
		part(scope, 77 + side * 17, 46, 16, 4, 0, false, gold)
		part(scope, 77, 46 + side * 17, 4, 16, 0, false, gold)
	end
	part(scope, 77, 46, 8, 8, 45, false, gold)
	local chain = layer()
	local streaks = {}
	for i = 1, 4 do
		streaks[i] = part(chain, 77, 46, 7, 34, -31, false, gold, true)
	end
	local shield = layer()
	for s = -1, 1, 2 do
		part(shield, 77 + s * 9, 52, 23, 8, -s * 35, false, silver)
		part(shield, 77 + s * 9, 41, 23, 8, -s * 35, false, gold, true)
	end
	local flag = layer()
	part(flag, 69, 46, 4, 39, 0, false, silver)
	part(flag, 82, 36, 21, 15, 0, false, gold, true)
	part(flag, 77, 64, 24, 4, 0, false, silver)
	part(face, 77, 85, 14, 14, 45, false, gold, true)
	part(face, 77, 85, 7, 7, 45, false, nil)
	return function(name: string)
		scope.Visible = name == "HEADSHOT"
		shield.Visible = name == "BREAKWATER"
		flag.Visible = name == "TAKEOVER"
		chain.Visible = not (scope.Visible or shield.Visible or flag.Visible)
		local n = if name == "DOUBLE KILL" then 2 elseif name == "TRIPLE KILL" then 3 else 4
		for i, v in streaks do
			v.Visible = i <= n
			v.Position = UDim2.fromOffset(77 + (i - (n + 1) / 2) * 10, 46)
			v.Size = UDim2.fromOffset(7, if n > 2 and (i == 1 or i == n) then 23 else 34)
		end
		for _, g in highlights do
			g.Color = if scope.Visible then gold elseif flag.Visible or shield.Visible then ice else fire
		end
	end
end
return function(gui: ScreenGui)
	local run = Run.new()
	local root, scale = A.anchor(gui, "FieldMedal", 0.5, 0, 230, 128)
	root.Visible = false
	local surface = Instance.new("CanvasGroup")
	surface.Size = UDim2.fromScale(1, 1)
	surface.BackgroundTransparency = 1
	surface.Parent = root
	local selectMark = die(surface)
	local caption = A.label(surface, 0, 94, 230, 31, 27, "", A.white)
	caption.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	caption.TextStrokeTransparency = 0.08
	local function reset()
		run = Run.new()
		root.Visible = false
	end
	local function record(now: number, downs: number, heads: number, captures: number, clutch: boolean)
		Run.record(run, now, downs, heads, captures, clutch)
	end
	local function step(now: number, x: number, top: number, height: number, reduced: boolean, blocked: boolean)
		if not run.active and #run.pending == 0 then
			return
		end
		local span = height * 0.5 - top - 18
		local name, age = Run.next(run, now, blocked or span < 39)
		root.Visible = name ~= nil
		if not name then
			return
		end
		if caption.Text ~= name then
			selectMark(name)
			caption.Text = name
		end
		local ease = math.max(0, 1 - age / 0.18) ^ 3
		local fade = math.clamp((age - 0.84) / 0.28, 0, 1)
		local base = math.min(math.clamp(height / 910, 0.40, 1.15), span / 137)
		scale.Scale = base
			* (if reduced then 1 else 1 - 0.21 * ease + 0.05 * math.sin(math.min(1, age / 0.23) * math.pi))
		root.Position = UDim2.fromOffset(x, top + (if reduced then 0 else 6 * base * ease))
		surface.GroupTransparency = fade
	end
	return { reset = reset, record = record, step = step }
end
