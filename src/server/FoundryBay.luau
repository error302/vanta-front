--!strict
-- Align the removable Foundry skin to the cloned room, never to a world origin.
local v, cf, rgb = Vector3.new, CFrame.new, Color3.fromHex
local metal, brick = Enum.Material.Metal, Enum.Material.Brick
local paint = Enum.Material.SmoothPlastic
local iron, oxide, gold, enamel = "313B40", "A15131", "E6A043", "DBD7C5"

return function(course: Model, art: Model)
	local deck = course:FindFirstChild("Deck")
	if not deck or not deck:IsA("BasePart") then
		return
	end
	local anchor = deck.Position + v(0, 0.8, 36)
	local crown: BasePart? = nil
	local panels = art:GetChildren()
	for _, p in panels do
		if not p:IsA("Part") or p.Name ~= "Cladding" or not p.Anchored or p.CanCollide or p.CanTouch or p.CanQuery then
			return
		end
		if
			(p.Size - v(39, 0.6, 3.6)).Magnitude < 0.01 and (not crown or p.CFrame.Position.X > crown.CFrame.Position.X)
		then
			crown = p
		end
	end
	if not crown then
		return
	end
	local delta = anchor + v(25, 14.3, -14) - crown.CFrame.Position
	-- Quay geometry, hit markers and the source parked models never move.
	for _, panel in panels do
		local p = panel :: Part
		p.CFrame += delta
		local pos = p.CFrame.Position - anchor
		if pos.X > 0 and math.abs(pos.Z + 14) < 0.01 and math.abs(p.Size.X - 31) < 0.01 then
			-- The light belongs in the lintel, clear of the player's view.
			p.Size = v(30, 0.085, 0.55)
			p.CFrame += v(0, 0.125, 0.54)
			p.Color = rgb("FFEDCA")
		elseif math.abs(pos.X - 49) < 0.01 and (p.Size - v(3, 0.14, 10)).Magnitude < 0.01 then
			p.Size = v(0.68, 0.14, 8)
			p.Color = rgb("F4D7AC")
		end
	end
	local function part(
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		tone: string,
		mat: Enum.Material?,
		tilt: number?
	): Part
		local p = Instance.new("Part")
		p.Name = "Cladding"
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Size = v(w, h, d)
		p.Material = mat or metal
		p.Color = rgb(tone)
		p.CFrame = cf(anchor + v(x, y, z)) * CFrame.Angles(0, 0, tilt or 0)
		p.Parent = art
		return p
	end
	for _, item in course:GetChildren() do
		if not item:IsA("BasePart") then
			continue
		end
		local pos = item.Position - anchor
		if pos.X < 0 then
			continue
		end
		if item.Name == "Panel" then
			item.Material = brick
			item.Color = rgb("965F4D")
			if pos.Z > -42 and pos.Z < 2 then
				-- Recessed factory glazing with a steel sill and concrete plinth.
				local z = pos.Z
				part(53.44, 10.65, z, 0.21, 5.9, 12.65, iron)
				part(53.30, 10.65, z, 0.10, 5.26, 12.1, "71939C", Enum.Material.Glass)
				part(53.16, 7.75, z, 0.54, 0.32, 12.8, "A69E88", Enum.Material.Concrete)
				part(53.20, 11.45, z, 0.13, 0.18, 12.2, iron)
				for _, gap in { -3, 0, 3 } do
					part(53.20, 10.65, z + gap, 0.13, 5.4, 0.17, iron)
				end
				part(53.38, 2.18, z, 0.38, 3.12, 15.6, "8A8880", Enum.Material.Concrete)
			end
		elseif item.Name == "Pier" or item.Name == "Gate" or item.Name == "Header" then
			item.Color = rgb(iron)
		elseif item.Name == "GateLight" or item.Name == "Band" then
			item.Color = rgb(gold)
		elseif item.Name == "Wayfinding" and pos.Z > -20 then
			item.Color = rgb(oxide)
			item.Material = metal
			local label = item:FindFirstChildWhichIsA("TextLabel", true)
			if label then
				label.Text = "02     /     TARGETS"
				label.TextColor3 = rgb(enamel)
				label.Font = Enum.Font.GothamBold
			end
		end
	end
	-- Paired jambs with safety stripes, base shoes and diagonal gussets.
	for _, s in { -1, 1 } do
		local x = 25 + 18 * s
		part(x, 6.36, -12.89, 1.9, 7.26, 0.26, oxide)
		part(x + 0.85 * s, 6.36, -12.73, 0.12, 7.28, 0.21, enamel)
		part(x, 3.82, -12.70, 1.83, 1.83, 0.14, gold, paint)
		for j = 0, 2 do
			part(x, 3.25 + j * 0.55, -12.61, 1.88, 0.23, 0.065, iron, paint, -0.28 * s)
		end
		part(x - 2.55 * s, 8.38, -14, 5.1, 0.48, 1.17, iron, metal, 0.69 * s)
		part(x - 2.55 * s, 8.38, -13.36, 5.05, 0.15, 0.12, gold, metal, 0.69 * s)
		part(x, 12, -12.71, 1.95, 3.8, 0.4, iron, Enum.Material.DiamondPlate)
		part(x, 14.76, -14, 2.12, 0.38, 2.1, iron)
	end
	-- A weather hood and a narrow perimeter service rail above the fascia.
	part(25, 14.11, -12.1, 38.8, 0.21, 1.85, "7E8984")
	part(25, 14.17, -11.19, 38.95, 0.31, 0.16, iron)
	for _, y in { 15.35, 16.56 } do
		part(25, y, -13, 37, 0.105, 0.105, gold)
	end
	for j = 0, 6 do
		part(7 + 6 * j, 15.58, -13, 0.125, 2.18, 0.125, iron)
	end
	-- Recessed service channels along the lane, with a painted threshold.
	for _, x in { 11.4, 38.6 } do
		part(x, 0.222, -49, 0.56, 0.028, 69, iron, Enum.Material.DiamondPlate)
		part(x + 0.38, 0.22, -49, 0.09, 0.025, 69, enamel, paint)
		part(x, 0.219, -5, 0.14, 0.026, 15.6, gold, paint)
	end
	for j = 0, 6 do
		part(15 + j * 3.3, 0.223, -11.2, 2.18, 0.024, 0.35, enamel, paint)
	end
end
