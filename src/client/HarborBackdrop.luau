--!strict
-- DEV_ONLY. A static, client-side freight berth beyond the training deck.
local v, rgb = Vector3.new, Color3.fromHex
local iron, steel, black = rgb("364550"), rgb("657783"), rgb("182733")
local rust, gold, enamel = rgb("954334"), rgb("C47B36"), rgb("BDCBC8")
local warm, red = rgb("FFD49A"), rgb("FF5641")
local freight = { rgb("325976"), rust, rgb("42675C"), rgb("99754E"), rgb("465568") }

return function(parent: Instance)
	local berth = Instance.new("Model")
	berth.Name = "VF_FreightBerth"
	local function box(name: string, p: Vector3, size: Vector3, color: Color3, glow: boolean?): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = p
		part.Material = if glow then Enum.Material.Neon else Enum.Material.Metal
		part.Color = color
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = berth
		return part
	end
	local function span(a: Vector3, b: Vector3, width: number, color: Color3)
		local bar = box("Truss", (a + b) / 2, v(width, width, (a - b).Magnitude), color)
		bar.CFrame = CFrame.lookAt(bar.Position, b)
	end
	local function lamp(p: Vector3, color: Color3)
		box("Beacon", p, v(0.62, 0.7, 0.62), color, true)
	end

	-- Open portal over the central sightline. Two planes of stays separate in TPS.
	local x, z = 5, -104
	local function crane(dx: number, y: number, dz: number): Vector3
		return v(x + dx, y, z + dz)
	end
	for _, s in { -1, 1 } do
		for _, d in { -3, 3 } do
			span(crane(s * 18, 0, d), crane(s * 11, 33, d), 2.1, iron)
			span(crane(s * 13, 23, d), crane(s * 24, 33, d), 1.1, gold)
			span(crane(s * 11, 33, d), crane(-2, 53, d), 1.25, iron)
			for _, endX in { 26, 43 } do
				span(crane(-2, 53, d), crane(s * endX, 34.5, d), 0.24, black)
			end
		end
		box("Walkway", crane(0, 33, s * 3), v(89, 2.25, 1.45), iron)
		box("SafetyRail", crane(0, 35.2, s * 3.6), v(89, 0.22, 0.22), gold)
		for n = -5, 5 do
			box("Post", crane(n * 8, 34.6, s * 3.6), v(0.18, 1.45, 0.18), steel)
		end
		box("Stop", crane(s * 44, 33.6, 0), v(1.5, 3.4, 8), gold)
		lamp(crane(s * 44, 35.7, 3), red)
		box("WorkLight", crane(s * 31, 31.7, 2), v(3, 0.32, 1), warm, true)
	end
	box("Crown", crane(-2, 53, 0), v(3, 1.2, 8), steel)
	lamp(crane(-2, 54, 0), red)
	box("Deck", crane(0, 32, 0), v(87, 0.6, 6), black)
	box("MotorHouse", crane(-16, 36.6, 0), v(10, 5, 6), enamel)
	box("Vents", crane(-16, 36.8, 3.08), v(7, 1.5, 0.24), iron)
	box("Trolley", crane(18, 31, 0), v(7, 2, 8), gold)
	box("Cab", crane(15, 28.8, 3), v(3, 3.2, 3), steel)
	box("CabGlass", crane(15, 29, 3.1), v(3.1, 1.8, 3.1), black)
	for _, s in { -1, 1 } do
		span(crane(19 + s * 2, 30, 0), crane(19 + s * 3, 23, 0), 0.19, black)
	end
	box("Spreader", crane(19, 23, 0), v(10, 1.2, 2), gold)
	for n = -2, 2 do
		box("Stripe", crane(19 + n * 1.8, 23, 1), v(0.68, 1.24, 0.1), black).Orientation = v(0, 0, -24)
	end

	-- Cargo vessel. The bridge windows and funnel remain visible above the wall.
	box("Hull", v(79, 8, -137), v(91, 29, 26), black)
	box("Gunwale", v(79, 22.6, -137), v(92, 1, 27), rust)
	for row = 0, 2 do
		for col = 0, 3 - row do
			box("Cargo", v(70 + col * 15, 26 + row * 6, -132), v(14.8, 5.84, 11), freight[(col * 3 + row) % 5 + 1])
		end
	end
	box("Funnel", v(56, 34, -142), v(8, 24, 8), rust)
	box("Exhaust", v(56, 46, -142), v(8.4, 3.5, 8.4), black)
	box("Bridge", v(48, 30, -132), v(15, 16, 12), enamel)
	for level = 0, 2 do
		box("Gallery", v(48, 27 + level * 3, -132), v(17, 0.45, 14), iron)
	end
	box("Wheelhouse", v(48, 39, -132), v(21, 3.2, 14), iron)
	for i = -4, 4 do
		box("Window", v(48 + i * 2.2, 39, -124.9), v(1.8, 1.55, 0.25), if i % 3 == 0 then warm else black, i % 3 == 0)
	end
	box("Roof", v(48, 41, -132), v(22, 0.85, 15), enamel)
	box("Mast", v(48, 46, -132), v(0.54, 10, 0.54), steel)
	for i = 1, 2 do
		box("Radar", v(48, 42 + i * 3, -132), v(10 - i * 2, 0.46, 0.65), enamel)
	end
	lamp(v(48, 51.5, -132), red)
	lamp(v(38, 41.8, -125), rgb("58EBB0"))

	for _, s in { -1, 1 } do
		-- Freight on the raised apron. Only the nearest visible faces get ribs.
		for col = 0, 3 do
			local high = (col + s) % 3
			local y = 21 + high * 4
			local center = v(s * 65, y, -80 + col * 24)
			box("Stack", v(center.X, (y - 4) / 2, center.Z), v(12, y - 4, 23.8), iron)
			box("Container", center, v(12, 8, 23.8), freight[(col + s) % 5 + 1])
			for i = -3, 3 do
				box("Rib", center + v(-s * 6, 0, i * 3), v(0.45, 7.5, 0.54), black)
			end
			for _, side in { -1, 1 } do
				box("Frame", center + v(-s * 6, side * 3.8, 0), v(0.58, 0.46, 23.9), steel)
			end
		end
		for _, depth in { -94, -52, -15 } do
			local post = v(s * (if depth == -94 then 34 else 57), 0, depth)
			box("Pole", post + v(0, 14, 0), v(0.58, 28, 0.58), iron)
			for _, side in { -1, 1 } do
				local tip = post + v(side * 3, 29, 0)
				span(post + v(0, 27, 0), tip, 0.4, steel)
				box("Shade", tip, v(2.3, 0.65, 1.5), black)
				box("Flood", tip - v(0, 0.37, 0), v(2, 0.22, 1.4), warm, true)
			end
		end
	end

	-- Replace the old distant skyline locally. Preserve all original map geometry.
	local foundry = workspace:FindFirstChild("VF_Foundry")
	local hidden: { [BasePart]: number } = {}
	if foundry then
		for _, p in foundry:GetChildren() do
			if p:IsA("BasePart") and p.Position.Z < -100 and not p.CanCollide then
				hidden[p] = p.LocalTransparencyModifier
				p.LocalTransparencyModifier = 1
			end
		end
	end
	berth.Destroying:Connect(function()
		for p, prior in hidden do
			if p.Parent and p.LocalTransparencyModifier == 1 then
				p.LocalTransparencyModifier = prior
			end
		end
	end)
	berth.Parent = parent
end
