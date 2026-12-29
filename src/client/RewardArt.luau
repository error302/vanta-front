--!strict
-- Original Vanta miniatures, shared by the item viewer and local field cues.
-- The long axis is X, with the nose at +X. No mesh or texture fetches.
local Rewards = require(game.ReplicatedStorage.shared.RewardSelection)
local Art = {}
local v = Vector3.new
local cf = CFrame.new
local angle = CFrame.Angles
local rad = math.rad
local shell, metal, carbon, glass, edge = "B9C7CB", "5F7380", "202C38", "133B50", "E5ECE6"
local colors = {
	"",
	"",
	"",
	"F69B32",
	"61F2FF",
	"A2E374",
	"FF7360",
	"FFCB51",
	"59F9D2",
	"FF9346",
	"F57453",
	"48EAFF",
	"FFC647",
	"B094FF",
	"71DEF6",
	"65FFBD",
	"FF874F",
	"BE82FF",
	"FFDA65",
	"52F5DF",
	"FF8C43",
	"6FD6FF",
}
local function build(index: number, detailed: boolean?)
	local model = Instance.new("Model")
	model.Name = Rewards.names[index]
	local trim = colors[index]
	local brass = "AE8057"
	local dark = "101822"
	local mid = "354856"
	local function part(
		color: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		rot: CFrame?,
		shape: string?
	)
		local p = if shape == "w" then Instance.new("WedgePart") else Instance.new("Part")
		if p:IsA("Part") then
			if shape == "c" then
				p.Shape = Enum.PartType.Cylinder
			elseif shape == "s" then
				p.Shape = Enum.PartType.Ball
			end
		end
		p.Size = v(w, h, d)
		p.CFrame = cf(x, y, z) * (rot or CFrame.identity)
		p.Color = Color3.fromHex(color)
		p.Material = if color == trim and math.max(w, h, d) < 0.85
			then Enum.Material.Neon
			elseif color == carbon then Enum.Material.SmoothPlastic
			else Enum.Material.Metal
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Parent = model
	end
	local function lens(x: number, y: number, z: number, size: number, rot: CFrame?)
		local dir = rot or CFrame.identity
		for i, c in { metal, dark, trim } do
			local p = v(x, y, z) + dir.RightVector * ((i - 1) * size * 0.1)
			local r = size * ({ 1, 0.84, 0.55 })[i]
			part(c, p.X, p.Y, p.Z, size * 0.18, r, r, dir, "c")
			if i == 3 and size > 0.85 then
				local inset = p + dir.RightVector * size * 0.096
				part(glass, inset.X, inset.Y, inset.Z, size * 0.052, size * 0.39, size * 0.39, dir, "c")
				local center = inset + dir.RightVector * size * 0.04
				part(trim, center.X, center.Y, center.Z, size * 0.05, size * 0.205, size * 0.205, dir, "c")
			end
		end
	end
	local function panel(x: number, y: number, z: number, w: number, h: number, d: number, tilt: number)
		local rot = angle(0, 0, rad(tilt))
		part(shell, x, y, z, w, h, d, rot)
		part(metal, x - w * 0.32, y + h * 0.34 - w * 0.32 * math.sin(rad(tilt)), z, w * 0.28, h * 0.52, d * 1.01, rot)
		if detailed then
			for _, s in { -1, 1 } do
				for _, k in { -1, 1 } do
					part(
						carbon,
						x + w * s * 0.39,
						y + h * 0.53 + w * s * 0.39 * math.sin(rad(tilt)),
						z + d * k * 0.39,
						0.08,
						0.13,
						0.13,
						angle(0, 0, math.pi / 2),
						"c"
					)
				end
			end
		end
		for a = -1, 1 do
			part(
				carbon,
				x + a * 0.21,
				y + h / 2 + a * 0.21 * math.sin(rad(tilt)),
				z,
				0.11,
				0.06,
				d * 0.72,
				angle(0, 0, rad(tilt))
			)
		end
	end
	local function wing(x: number, y: number, z: number, side: number, length: number, sweep: number)
		local yaw = angle(0, rad(-side * sweep), 0)
		part(metal, x, y, z, 1.58, 0.22, length, yaw)
		part(shell, x + 0.08, y + 0.14, z, 1.2, 0.14, length * 0.93, yaw)
		part(mid, x + 0.18, y + 0.22, z, 0.72, 0.07, length * 0.82, yaw)
		part(trim, x + 0.18, y + 0.26, z, 0.17, 0.07, length * 0.7, yaw)
		local endcap = yaw:VectorToWorldSpace(v(0, 0, side * length * 0.33))
		part(brass, x + endcap.X, y + 0.32, z + endcap.Z, 1.58, 0.11, 0.28, yaw)
		part(
			carbon,
			x - math.sin(rad(sweep)) * length * 0.45,
			y + 0.14,
			z + side * math.cos(rad(sweep)) * length * 0.45,
			1.54,
			0.44,
			0.32,
			angle(0, 0, rad(-13))
		)
	end
	local function hub(x: number, y: number, z: number, d: number)
		local rot = angle(0, 0, math.pi / 2)
		part(carbon, x, y, z, 0.26, d, d, rot, "c")
		part(trim, x, y + 0.09, z, 0.15, d * 0.87, d * 0.87, rot, "c")
		part(glass, x, y + 0.15, z, 0.14, d * 0.71, d * 0.71, rot, "c")
		for i = 0, 2 do
			part(metal, x, y + 0.23, z, d * 0.82, 0.06, 0.10, angle(0, rad(i * 60), 0))
		end
		part(edge, x, y + 0.24, z, 0.18, d * 0.28, d * 0.28, rot, "c")
	end
	if index == 4 or index == 13 then
		local heavy = index == 13
		part(carbon, 0, 0, 0, 4.6, 0.95, 2.35)
		panel(0, 0.61, 0, 3.8, 0.46, 2, -5)
		part(trim, 2.33, 0, 0, 0.12, 0.32, 1.8)
		for _, s in { -1, 1 } do
			if heavy then
				part(carbon, 0, -0.2, s * 1.57, 5.4, 1.58, 0.92)
			end
			for _, x in (if heavy then { -1.8, 0, 1.8 } else { -1.7, 1.7 }) do
				local rot = angle(0, -s * math.pi / 2, 0)
				part(carbon, x, -0.25, s * 1.55, 1.1, 1.84, 1.84, rot, "c")
				lens(x, -0.25, s * 2.1, 1.27, rot)
				if detailed then
					for j = 1, 12 do
						local r = j * math.pi / 6
						part(
							mid,
							x + math.cos(r) * 0.917,
							-0.25 + math.sin(r) * 0.917,
							s * 1.55,
							0.115,
							0.265,
							1,
							angle(0, s * 0.18, r)
						)
					end
				end
			end
			part(if heavy then metal else trim, 0, 0.65, s * 1.42, if heavy then 5 else 1.6, 0.27, 0.86)
		end
		if heavy then
			part(metal, -0.5, 1.4, 0, 2.4, 1.18, 2, angle(0, 0, rad(-7)))
			lens(0.76, 1.3, 0, 1.45)
			panel(-0.46, 2.07, 0, 2.3, 0.21, 2, -6)
		else
			part(carbon, -1.65, 1.6, 0, 0.1, 2.2, 0.1, angle(0, 0, rad(15)))
			part(trim, -1.93, 2.68, 0, 0.18, 0.32, 0.18)
			lens(1, 0.82, 0, 0.9)
		end
	elseif index == 21 then
		part(carbon, -0.28, 0, 0, 3.55, 1.13, 1.28)
		panel(0.55, 0.53, 0, 2, 0.58, 1.56, 12)
		part(shell, 1.74, 1, 0, 1.55, 1.16, 1.38, angle(0, 0, -0.23))
		part(carbon, 2.42, 0.84, 0, 0.77, 0.75, 1.24)
		part(trim, 2.83, 1.02, 0, 0.09, 0.24, 1.06)
		part(metal, -2.81, 0.69, 0, 2, 0.24, 0.26, angle(0, 0, -0.56))
		part(brass, -1.36, 0.48, 0, 1.28, 0.52, 1.45, angle(0, 0, -0.22))
		part(mid, 1.28, 0.39, 0, 0.53, 1.7, 1.56, angle(0, 0, 0.68))
		part(carbon, 1.8, 1.57, 0, 0.89, 0.16, 1.47, angle(0, 0, -0.25))
		part(metal, 2.43, 0.55, 0, 0.69, 0.23, 1.25, angle(0, 0, -0.12))
		for _, s in { -1, 1 } do
			part(carbon, 1.32, 1.76, s * 0.54, 0.39, 0.88, 0.23, angle(0, 0, 0.26))
			part(glass, 2.01, 1.13, s * 0.70, 1.06, 0.39, 0.13, angle(0, 0, -0.23))
			part(trim, 2.04, 1.13, s * 0.78, 0.56, 0.125, 0.12, angle(0, 0, -0.23))
			part(metal, -0.11, -0.1, s * 0.63, 1.3, 0.54, 0.12)
			part(brass, 1.22, 1.71, s * 0.67, 0.14, 0.66, 0.1, angle(0, 0, 0.26))
			for _, a in { -1, 1 } do
				local x = a * 1.38 + s * 0.23
				part(metal, x, -0.61, s * 0.78, 0.79, 1.65, 0.54, angle(0, 0, -a * 0.45))
				lens(x, 0, s * 1.04, 0.76, angle(0, -s * math.pi / 2, 0))
				part(edge, x - a * 0.14, -1.74, s * 0.78, 0.4, 1.33, 0.4, angle(0, 0, a * 0.32))
				part(carbon, x + 0.22, -2.4, s * 0.78, 0.84, 0.39, 0.6)
				part(brass, x + 0.42, -2.34, s * 0.78, 0.52, 0.28, 0.66, angle(0, 0, -0.25))
				part(carbon, x - a * 0.36, -1.27, s * 0.78, 0.58, 0.6, 0.54, angle(0, 0, a * 0.32))
				part(mid, x - a * 0.23, -0.61, s * 1.06, 0.33, 0.86, 0.11, angle(0, 0, -a * 0.45))
				if detailed then
					lens(x - a * 0.36, -1.27, s * 1.06, 0.47, angle(0, -s * math.pi / 2, 0))
				end
			end
		end
	elseif index == 7 or index == 11 or index == 18 or index == 19 then
		local core = index == 18
		part(if core then "593B7F" else glass, 0, 0, 0, 3.6, 3.6, 3.6, nil, "s")
		for j = -2, 2 do
			local d = math.sqrt(3.6 * 3.6 - j * j) + 0.11
			part(if j == 0 then brass else trim, j * 0.5, 0, 0, 0.18, d, d, nil, "c")
		end
		local n = if index == 19 then 3 elseif index == 11 then 6 elseif core then 10 else 4
		for i = 1, n do
			local r = i * 2 * math.pi / n
			local y, z = math.cos(r), math.sin(r)
			local rot = angle(r, 0, 0)
			if core then
				for j = 0, 1 do
					part(
						if j == 0 then metal else edge,
						0,
						y * (2 + j * 0.74),
						z * (2 + j * 0.74),
						0.36,
						0.24,
						1.12 + j * 0.44,
						rot * angle(0, j * 0.42, 0)
					)
				end
			else
				part(carbon, 0, y * 1.66, z * 1.66, 3.5, 0.53, 1.44, rot)
				part(
					shell,
					-0.28,
					y * 2,
					z * 2,
					if index == 7 then 4.8 else 3,
					0.42,
					1.28,
					rot * angle(0, 0, if index == 19 then 0.42 else -0.1)
				)
				part(trim, 0.57, y * 2.32, z * 2.32, 0.44, 0.16, 1.14, rot)
			end
		end
		lens(1.78, 0, 0, if core then 1.44 else 2.6)
	elseif index == 9 or index == 10 then
		part(carbon, 0, 0, 0, 3, 1.9, 1.86)
		panel(-0.2, 1, 0, 3, 0.42, 1.96, 0)
		local n = if index == 9 then 5 else 1
		for i = 1, n do
			local y = if n == 1 then 0 else math.sin(i * math.pi * 2 / n) * 0.87
			local z = if n == 1 then 0 else math.cos(i * math.pi * 2 / n) * 0.87
			local d = if n == 1 then 1.94 else 0.89
			part(metal, 1.85, y, z, 2.42, d, d, nil, "c")
			part(brass, 2.7, y, z, 0.19, d * 1.07, d * 1.07, nil, "c")
			part(dark, 1.78, y, z, 0.32, d * 1.04, d * 1.04, nil, "c")
			lens(3.06, y, z, d)
		end
		for _, s in { -1, 1 } do
			part(trim, -0.15, 0, s, 1.62, 0.29, 0.14)
			part(metal, -1.14, 0, s, 0.72, 1.77, 0.24, angle(0, 0, 0.14))
			part(brass, 0.86, 0, s, 0.16, 1.64, 0.18)
			if index == 10 then
				for _, k in { -1, 1 } do
					part(metal, k, -1.79, s, 0.48, 2.98, 0.49, angle(-s * 0.45, 0, k * 0.49))
					part(carbon, k * 1.64, -3, s * 1.58, 1, 0.38, 0.9)
				end
			else
				part(metal, -0.95, -1.27, s * 0.53, 0.71, 1.83, 0.52, angle(0, 0, -0.31))
			end
		end
	elseif index == 15 or index == 6 then
		part(carbon, 0, 0, 0, 2.12, 1.6, 1.9)
		panel(0, 0.92, 0, 2.13, 0.38, 1.94, 0)
		lens(1, 0, 0, 1.83)
		for _, s in { -1, 1 } do
			if index == 15 then
				part(edge, 0, 0, s * 2.98, 2.36, 0.19, 3.75)
				for x = -1, 1 do
					for i = 0, 3 do
						part(if i == 0 then trim else glass, x * 0.76, 0.15, s * (1.75 + i * 0.87), 0.68, 0.18, 0.79)
					end
				end
			else
				for i = 0, 2 do
					part(metal, -1 + i, 0.96, s * (1.3 + i * 0.47), 0.57, 3.3 - i * 0.64, 0.3, angle(s * 0.37, 0, 0.5))
					part(trim, -1.69 + i * 1.14, 2.26 - i * 0.25, s * (1.78 + i * 0.39), 0.6, 0.3, 0.36)
				end
			end
		end
	elseif index == 22 then
		for i = 1, 5 do
			local x, y, z = math.cos(i * 2.51) * 2, math.sin(i * 2.51) * 1.9, (i - 3) * 1.3
			part(mid, x, y, z, 2, 0.9, 0.9, nil, "s")
			part(brass, x + 0.18, y, z, 0.28, 0.96, 0.96, nil, "c")
			part(trim, x - 0.87, y, z, 0.46, 0.42, 0.42, nil, "c")
			lens(x + 0.83, y, z, 0.79)
			for _, s in { -1, 1 } do
				part(edge, x - 0.4, y + 0.28, z + s * 0.87, 0.59, 0.13, 1.63, angle(0, -s * 0.56, 0))
			end
		end
	else
		local large = index == 20 or index == 17
		part(carbon, 0, 0, 0, 5, 1.08, 1.52)
		panel(-0.65, 0.66, 0, 2.8, 0.38, 1.4, 4)
		part(glass, 1.37, 0.46, 0, 1.67, 0.58, 1.31, angle(0, 0, -0.26))
		part(shell, 2.76, 0, 0, 1.5, 0.96, 1.43, angle(0, -math.pi / 2, 0), "w")
		lens(2.51, -0.12, 0, 0.85)
		for _, s in { -1, 1 } do
			part(trim, 0.41, 0.12, s * 0.8, 3, 0.2, 0.1)
			part(metal, 1.53, 0.14, s * 0.79, 1.9, 0.54, 0.21, angle(0, 0, -0.26))
			part(brass, -1.47, 0.17, s * 0.79, 0.4, 1.2, 0.22, angle(0, 0, -0.2))
			if index == 12 or index == 16 or index == 20 then
				for _, k in { -1, 1 } do
					part(metal, k, 0, s * 1.53, 0.43, 0.32, 2.58, angle(0, s * k * 0.42, 0))
					if index ~= 16 or k == -1 then
						hub(k * 1.52, 0.32, s * 2.62, if large then 2.72 else 2.24)
					else
						lens(k * 1.52, 0.23, s * 2.53, 1.45)
					end
				end
			end
			if index ~= 12 then
				wing(
					if index == 14 then -0.56 else 0,
					0,
					s * 2.13,
					s,
					if large then 4.7 else 3.85,
					if index == 14 then 44 elseif index == 5 then -29 else 14
				)
			end
			if large or index == 14 then
				part(metal, -0.68, -0.34, s * 1.55, 4.76, 1.25, 1.25, nil, "c")
				lens(1.7, -0.34, s * 1.55, 1.22)
			end
			part(edge, -2.18, 0.79, s * 0.7, 1.37, 1.32, 0.22, angle(s * 0.42, 0, 0.48))
		end
		if index == 8 then
			for i = -1, 1 do
				lens(2.14, 0.42, i * 1.62, 1.27)
			end
		end
	end
	return model
end

function Art.draw(frame: Frame, name: string): ViewportFrame?
	local index = table.find(Rewards.names, name)
	if not index or index <= 3 then
		return nil
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "ItemArt"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromHex("97A7BE")
	view.LightColor = Color3.fromHex("FFF3DF")
	view.LightDirection = v(-0.35, -1, -0.44)
	local scale = frame:FindFirstChildOfClass("UIScale")
	local model = build(index, scale and scale.Scale >= 3.3)
	model.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	local pose = model:GetBoundingBox()
	local axis = if index == 15
		then v(0.8, 1.4, 0.6)
		elseif index == 18 or index == 19 then v(1, 0.49, 0.65)
		else v(0.68, 0.63, 1)
	local rotation = CFrame.lookAt(pose.Position + axis.Unit, pose.Position).Rotation
	local distance = 0
	local slope = math.tan(rad(12)) * 0.94
	for _, part in model:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local localCF = rotation:Inverse() * (part.CFrame - pose.Position)
		for _, axisVector in { v(1, 0, slope), v(-1, 0, slope), v(0, 1, slope), v(0, -1, slope) } do
			local n = localCF:VectorToObjectSpace(axisVector)
			local support = v(math.abs(n.X), math.abs(n.Y), math.abs(n.Z)):Dot(part.Size) * 0.5
			distance = math.max(distance, (localCF.Position:Dot(axisVector) + support) / slope)
		end
	end
	cam.CFrame = rotation + pose.Position + axis.Unit * distance
	cam.Parent = view
	view.CurrentCamera = cam
	view.Parent = frame
	return view
end
Art.build = build
return Art
