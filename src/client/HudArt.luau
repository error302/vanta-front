--!strict
-- 1672 x 941 design units. Shared item imagery for the field kit, rewards and the match HUD.
local A = {}
A.white = Color3.fromHex("F7FAFF")
A.ink = Color3.fromHex("090F17")
A.amber = Color3.fromHex("FFB334")
A.cyan = Color3.fromHex("37DEFA")
A.muted = Color3.fromHex("ABB8C6")
A.edge = Color3.fromHex("758799")
local function frame(p: Instance, x: number, y: number, w: number, h: number, c: Color3?, a: number?): Frame
	local o = Instance.new("Frame")
	o.BorderSizePixel = 0
	o.Size = UDim2.fromOffset(w, h)
	o.Position = UDim2.fromOffset(x, y)
	o.BackgroundColor3 = c or A.ink
	o.BackgroundTransparency = if c then a or 0 else 1
	o.Parent = p
	return o
end
A.box = frame
function A.anchor(p: Instance, name: string, x: number, y: number, w: number, h: number)
	local f = frame(p, 0, 0, w, h)
	f.Name = name
	f.AnchorPoint = Vector2.new(x, y)
	f.Position = UDim2.fromScale(x, y)
	local s = Instance.new("UIScale")
	s.Parent = f
	return f, s
end
-- Soft contrast only under the glyphs. The surrounding sky and scene stay
-- visible instead of outlining each piece of transient information.
function A.wash(p: Instance, x: number, y: number, w: number, h: number, transparency: number?)
	local f = frame(p, x, y, w, h)
	local shade = frame(f, -w * 0.12, 0, w * 1.24, h, A.ink, transparency or 0.45)
	local ramp = Instance.new("UIGradient")
	ramp.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.36),
		NumberSequenceKeypoint.new(0.5, 0.12),
		NumberSequenceKeypoint.new(0.75, 0.36),
		NumberSequenceKeypoint.new(1, 1),
	})
	ramp.Parent = shade
	return f
end
local fonts = {}
local function label(
	p: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	t: string,
	c: Color3?,
	align: string?,
	italic: boolean?
): TextLabel
	local o = Instance.new("TextLabel")
	o.BackgroundTransparency = 1
	o.Size = UDim2.fromOffset(w, h)
	o.Position = UDim2.fromOffset(x, y)
	local key = if italic then 3 elseif size >= 29 then 2 else 1
	if not fonts[key] then
		fonts[key] = Font.new(
			"rbxasset://fonts/families/RobotoCondensed.json",
			if key == 1 then Enum.FontWeight.Medium else Enum.FontWeight.Bold,
			if italic then Enum.FontStyle.Italic else Enum.FontStyle.Normal
		)
	end
	o.FontFace = fonts[key]
	o.TextSize = if key == 1 then math.round(size * 1.07) else size
	o.Text = t
	o.TextColor3 = c or A.white
	o.TextStrokeTransparency = 0.34
	o.TextXAlignment = if align == "l"
		then Enum.TextXAlignment.Left
		elseif align == "r" then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Center
	o.Parent = p
	return o
end
A.label = label
local function line(p: Instance, x: number, y: number, u: number, v: number, width: number, c: Color3)
	local a, b = u - x, v - y
	local o = frame(p, (x + u) / 2, (y + v) / 2, math.sqrt(a * a + b * b) + 0.6, width, c)
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Rotation = math.deg(math.atan2(b, a))
	return o
end
A.line = line
local cut = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.48, 1),
	NumberSequenceKeypoint.new(0.52, 0),
	NumberSequenceKeypoint.new(1, 0),
})
local function wedge(p: Instance, x: number, y: number, w: number, h: number, angle: number, c: Color3, a: number)
	local b = frame(p, x, y, w, h, c, a)
	local g = Instance.new("UIGradient")
	g.Rotation = angle
	g.Transparency = cut
	g.Parent = b
	return b
end
-- Opposite bevels with optional four-cut or slanted ends.
function A.panel(
	p: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	k: number,
	edge: Color3?,
	style: string?,
	tone: Color3?
)
	local box = frame(p, x, y, w, h)
	local border = edge or A.edge
	local bg = tone or A.ink
	local a = 0.13
	local beams = {}
	local function stroke(x1: number, y1: number, x2: number, y2: number)
		table.insert(beams, line(box, x1, y1, x2, y2, 1.75, border))
	end
	frame(box, k, 0, w - 2 * k, h, bg, a)
	if style == "wing" or style == "reverse" then
		local right = style == "wing"
		wedge(box, 0, 0, k, h, if right then -45 else 45, bg, a)
		wedge(box, w - k, 0, k, h, if right then 135 else 225, bg, a)
		local l, r = if right then 0 else k, if right then k else 0
		stroke(l, 0, w - r, 0)
		stroke(r, h, w - l, h)
		stroke(l, 0, r, h)
		stroke(w - r, 0, w - l, h)
	else
		local q = if style == "all" then k else 0
		frame(box, 0, k, k, h - k - q, bg, a)
		frame(box, w - k, q, k, h - k - q, bg, a)
		wedge(box, 0, 0, k, k, 45, bg, a)
		wedge(box, w - k, h - k, k, k, 225, bg, a)
		if q > 0 then
			wedge(box, 0, h - k, k, k, -45, bg, a)
			wedge(box, w - k, 0, k, k, 135, bg, a)
			stroke(w - k, 0, w, k)
			stroke(0, h - k, k, h)
		end
		stroke(k, 0, w - q, 0)
		stroke(w, q, w, h - k)
		stroke(w, h - k, w - k, h)
		stroke(w - k, h, q, h)
		stroke(0, h - q, 0, k)
		stroke(0, k, k, 0)
	end
	local last = border
	local function tint(c: Color3)
		if c == last then
			return
		end
		last = c
		for _, o in beams do
			o.BackgroundColor3 = c
		end
	end
	return box, tint
end
local function circle(p: Instance, x: number, y: number, r: number, c: Color3, stroke: number?)
	local f = frame(p, x - r, y - r, 2 * r, 2 * r, c, if stroke then 1 else 0)
	Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
	if stroke then
		local o = Instance.new("UIStroke")
		o.Thickness = stroke
		o.Color = c
		o.Parent = f
	end
	return f
end
-- One transparent render per item across all surfaces. Fit preserves the
-- silhouette, and the original material colors are independent of tier state.
local rewardImage = require(script.Parent.RewardImages)
local RewardArt = require(script.Parent.RewardArt)
local itemImages: { [string]: string } = table.freeze({
	["UAV"] = "rbxassetid://124738684174200",
	["Care Package"] = "rbxassetid://84903070955224",
	["Guardian"] = "rbxassetid://72076837913176",
	Frag = "rbxassetid://76003423880060",
	Smoke = "rbxassetid://123621904708042",
})

function A.icon(p: Instance, id: string, x: number, y: number, c: Color3, factor: number?)
	local f = frame(p, x - 21, y - 21, 42, 42)
	f.Name = id
	if factor then
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(x, y)
		Instance.new("UIScale", f).Scale = factor
	end
	local art = rewardImage(f, id)
	local source = itemImages[id]
	if not art and source then
		art = Instance.new("ImageLabel")
		art.Name = "ItemArt"
		art.BackgroundTransparency = 1
		art.Size = UDim2.fromScale(1, 1)
		art.ScaleType = Enum.ScaleType.Fit
		art.Image = source
		art.Parent = f
	end
	if art then
		local cutout = art
		return function(col: Color3)
			cutout.ImageTransparency = if col == A.edge then 0.47 elseif col == A.muted then 0.18 else 0
		end
	end
	local view = RewardArt.draw(f, id)
	if view then
		return function(col: Color3)
			view.ImageTransparency = if col == A.edge then 0.47 elseif col == A.muted then 0.18 else 0
		end
	end
	local function path(points: { number }, width: number)
		for i = 1, #points - 2, 2 do
			line(f, points[i], points[i + 1], points[i + 2], points[i + 3], width, c)
		end
	end
	if id == "FLOW" then
		for _, t in { 0, 11 } do
			path({ 8, 21 + t, 21, 10 + t, 34, 21 + t }, 6)
		end
	elseif id == "RELAY" then
		for _, a in { -1, 1 } do
			for _, b in { -1, 1 } do
				circle(f, 21 + a * 13, 21 + b * 13, 6, c, 2.5)
				line(f, 21, 21, 21 + a * 13, 21 + b * 13, 3.5, c)
			end
		end
		circle(f, 21, 21, 5, c)
	elseif id == "CAPACITOR" then
		path({ 30, 4, 13, 23, 26, 21, 13, 38 }, 5)
	elseif id == "RepairPatch" then
		-- Original utility pictogram, consistent with the existing health plus.
		local patch = frame(f, 5, 7, 32, 28, c, 0.12)
		Instance.new("UICorner", patch).CornerRadius = UDim.new(0, 5)
		frame(f, 15, 18, 12, 6, A.ink)
		frame(f, 18, 15, 6, 12, A.ink)
	elseif id == "HP" then
		frame(f, 2, 15, 38, 12, c)
		frame(f, 15, 2, 12, 38, c)
	else
		circle(f, 21, 21, 14, c, 3)
		for _, s in { -1, 1 } do
			line(f, 21, 21 + 10 * s, 21, 21 + 20 * s, 3, c)
			line(f, 21 + 10 * s, 21, 21 + 20 * s, 21, 3, c)
		end
	end
	local parts = f:GetDescendants()
	local prev = c
	return function(col: Color3)
		if col == prev then
			return
		end
		prev = col
		for _, part in parts do
			if part:IsA("UIStroke") then
				part.Color = col
			elseif part:IsA("Frame") and part.BackgroundColor3 ~= A.ink then
				part.BackgroundColor3 = col
			end
		end
	end
end
function A.diamond(p: Instance, key: string, x: number, y: number, k: number)
	local f = frame(p, x, y, k, k)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	local side = math.round(k * 0.68)
	local body = frame(f, k / 2, k / 2, side, side, A.ink, 0.47)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Rotation = 45
	local rim = Instance.new("UIStroke")
	rim.Thickness = math.max(1.35, k * 0.044)
	rim.Parent = body
	local t = label(f, 0, 0, k, k, math.round(k * 0.56), key)
	return f, function(c: Color3, caption: string)
		rim.Color = c
		t.TextColor3 = c
		t.Text = caption
	end
end
return A
