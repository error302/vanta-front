--!strict
-- Vanta flight marks. Folded vanes, split-metal chevrons and a north star.
-- All coordinates use the same 100-unit die for the roster, badge and career.
local metal = {
	{ "738DA6", "F3FAFF", "9EB2C2" },
	{ "A45128", "FFDFB0", "D78B52" },
	{ "137996", "CFFBFF", "47DCE9" },
	{ "976110", "FFF4BB", "FFBC44" },
	{ "9F3420", "FFE7B3", "FF7842" },
	{ "AC731C", "FFF9CE", "FFC959" },
}
local hex = Color3.fromHex
local function finish(a: string, b: string, c: string)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex(a)),
		ColorSequenceKeypoint.new(0.32, hex(b)),
		ColorSequenceKeypoint.new(0.48, hex(c)),
		ColorSequenceKeypoint.new(0.51, hex(a)),
		ColorSequenceKeypoint.new(0.86, hex(c)),
		ColorSequenceKeypoint.new(1, hex(b)),
	})
end
local silver = finish("547188", "FFFFFF", "A4B9CA")
return function(parent: Instance, tier: number, small: boolean?)
	local old = parent:FindFirstChild("Insignia")
	if old and old:GetAttribute("Tier") == tier then
		return old
	end
	if old then
		old:Destroy()
	end
	local root = Instance.new("Frame")
	root.Name = "Insignia"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root:SetAttribute("Tier", tier)
	local m = metal[tier] or metal[1]
	local enamel = finish(m[1], m[2], m[3])
	local function piece(
		name: string,
		x: number,
		y: number,
		w: number,
		h: number,
		angle: number,
		surface: ColorSequence?
	)
		local p = Instance.new("Frame")
		p.Name = name
		p.BorderSizePixel = 0
		p.AnchorPoint = Vector2.one / 2
		p.Position = UDim2.fromScale(x / 100, y / 100)
		p.Size = UDim2.fromScale(w / 100, h / 100)
		p.Rotation = angle
		p.BackgroundColor3 = if surface then Color3.new(1, 1, 1) else hex("101823")
		if surface then
			local g = Instance.new("UIGradient")
			g.Rotation = 90 - angle
			g.Color = surface
			g.Parent = p
		end
		p.Parent = root
	end
	local elite = tier >= 4
	local apex = tier == 6
	local bands = if tier == 1 then 1 elseif tier == 2 or elite then 2 else 3
	for side = -1, 1, 2 do
		for i = 1, bands do
			local y = 78 - (i - 1) * 16
			local w = if elite then 33 else 39
			piece("Bevel", 50 + side * w * 0.42, y, w + 3, 17, -side * 31, nil)
			piece("Fold", 50 + side * w * 0.42, y - 1, w, 12, -side * 31, if i == 1 and elite then silver else enamel)
		end
		if elite then
			for i = 0, tier - 3 do
				local length = 34 - 4 * i
				piece(
					"Vane",
					50 + side * (33 - 2 * i),
					26 + i * 10,
					length,
					if small then 7 else 8,
					-side * (if apex then 28 else 17),
					if i == 0 then enamel else silver
				)
			end
		elseif tier == 2 or tier == 3 then
			piece("Pin", 50 + side * 34, 36, 9, 27, side * 18, enamel)
		end
	end
	local y = if tier == 3 then 27 elseif elite then 39 else 38
	local size = if tier == 3 then 30 elseif elite then 40 else 43
	piece("Shadow", 50, y, size + 6, size + 6, 45, nil)
	piece("Rim", 50, y, size, size, 45, if elite then enamel else silver)
	piece("Inlay", 50, y, size * 0.72, size * 0.72, 45, nil)
	if tier >= 5 then
		piece("Star", 50, y, 10, 47, 0, enamel)
		piece("Star", 50, y, 39, 9, 0, enamel)
		if apex then
			piece("Crown", 50, 9, 11, 11, 45, silver)
			for side = -1, 1, 2 do
				piece("Crown", 50 + side * 14, 14, 7, 7, 45, enamel)
			end
		end
	end
	piece("Cut", 50, y, size * 0.42, size * 0.42, 45, if tier == 5 then silver else enamel)
	if not small then
		piece("Glint", 50, y - 2, 5, 5, 45, silver)
		for side = -1, 1, 2 do
			piece("Rivet", 50 + side * size * 0.60, y, 3, 3, 45, silver)
		end
	end
	root.Parent = parent
	return root
end
