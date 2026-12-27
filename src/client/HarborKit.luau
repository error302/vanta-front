--!strict
-- PROPOSED field interpretations of roster sections 3.2, 3.4 and 3.6.
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromHex
local cloth: { [string]: boolean } = {
	Jacket = true,
	Bib = true,
	Lapel = true,
	Harness = true,
	Lining = true,
	Collar = true,
	RaceCollar = true,
	Seam = true,
	Sleeve = true,
	Pocket = true,
	Cowl = true,
	Hood = true,
	Placket = true,
	Fold = true,
	Woven = true,
}
local hardware: { [string]: boolean } =
	{ Zip = true, Clasp = true, Lock = true, Insert = true, Filter = true, Sensor = true }
local moulded: { [string]: boolean } = {
	Intake = true,
	Chin = true,
	Jaw = true,
	Headset = true,
	Lock = true,
	Insert = true,
	Shoulder = true,
	Cap = true,
	Guard = true,
	Knee = true,
	Gasket = true,
	Visor = true,
	Lapel = true,
	Pocket = true,
	Bib = true,
	Backplate = true,
}
local dark, hair = rgb("181E26"), rgb("14141A")
local function dress(id: string, model: Model, parts: { BasePart }, offsets: { CFrame }, bones: { string }): BasePart
	local nova, echo = id == "op_nova", id == "op_echo"
	local jacket = rgb(if nova then "57428F" elseif echo then "9E9582" else "343B42")
	local trim = rgb(if nova then "25AFA9" elseif echo then "D4A657" else "287578")
	local skin = rgb(if nova then "AD7459" elseif echo then "BC876D" else "664032")
	-- Tint the cloned undersuit only. Retain the authored fabric and wear.
	if nova or echo then
		local tint = rgb(if nova then "5D789D" else "798D8C")
		for i, part in parts do
			if bones[i] ~= "ARC7" and part:IsA("MeshPart") then
				local surface = part:FindFirstChildOfClass("SurfaceAppearance")
				if surface then
					part.Color = Color3.new(1, 1, 1)
					surface.Color = if surface:GetAttribute("VFApproved") == true
						then rgb(if nova then "B2ADDC" else "DDCDAF")
						else tint
				else
					part.Color = if part.TextureID == "" then dark else tint
				end
			end
		end
	end
	local bone = "Head"
	local function add(name: string, size: Vector3, pose: CFrame, color: Color3, flat: boolean?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Anchored = true
		p.CastShadow = false
		p.CanTouch = false
		p.CanCollide = false
		p.CanQuery = false
		p.Material = if cloth[name]
			then Enum.Material.Fabric
			elseif hardware[name] then Enum.Material.Metal
			elseif name == "Sole" or name == "Cuff" or name == "Gasket" then Enum.Material.Rubber
			else Enum.Material.SmoothPlastic
		if not flat or (nova and moulded[name]) then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		p.Parent = model
		table.insert(parts, p)
		table.insert(offsets, pose)
		table.insert(bones, bone)
		return p
	end
	-- Locked collections use the same inspection rig. These branches are
	-- presentation only. The server still owns the equip allowlist.
	local phantom = id == "op_phantom"
	local ronin = id == "op_ronin"
	local synthetic = id == "op_protocol09"
	local wraith = id == "op_wraith"
	if phantom or ronin or synthetic or wraith then
		local graphite = rgb("151E2B")
		local coat =
			rgb(if phantom then "334868" elseif ronin then "41363D" elseif synthetic then "ADB6BD" else "202230")
		local seam =
			rgb(if phantom then "65BAE1" elseif ronin then "D5773B" elseif synthetic then "EB583C" else "BE2842")
		local function plate(name: string, size: Vector3, pose: CFrame, color: Color3)
			return add(name, size, pose, color, true)
		end
		local front = cf(0, 5.33, -0.025)
		local head = add("Head", v(1, 1.15, 1.07), front, graphite)
		if phantom then
			add("Hood", v(1.32, 1.56, 1.19), front * cf(0, 0.04, 0.17), coat)
			add("Peak", v(1.14, 0.41, 0.95), front * cf(0, 0.434, -0.15) * rot(0.18, 0, 0), coat)
			add("Cowl", v(1.26, 0.54, 1.09), front * cf(0, -0.5, 0.01), coat)
			for _, s in { -1, 1 } do
				add("Fold", v(0.29, 1.04, 0.47), front * cf(s * 0.432, 0, -0.212) * rot(0, 0, -s * 0.15), coat)
				plate("Trace", v(0.036, 0.24, 0.055), front * cf(s * 0.11, -0.164, -0.498) * rot(0, 0, -s * 0.52), seam)
			end
		elseif ronin then
			add("Hair", v(1.06, 0.79, 1.21), front * cf(0, 0.315, 0.031), hair)
			add("Knot", v(0.58, 0.49, 0.6), front * cf(0.05, 0.737, 0.312), hair)
			add("Tie", v(0.54, 0.092, 0.6), front * cf(0.05, 0.606, 0.312), seam)
			add("Brow", v(1.027, 0.46, 1.173), front * cf(0, 0.115, -0.02), rgb("93573F"))
			add("Mask", v(1.01, 0.7, 1.136), front * cf(0, -0.209, -0.045), coat)
		elseif synthetic then
			add("Porcelain", v(1.04, 1.12, 1.19), front * cf(0, 0.061, 0), coat)
			plate("Optic", v(0.69, 0.44, 0.16), front * cf(0, 0, -0.487), graphite)
			plate("Scanner", v(0.04, 0.34, 0.044), front * cf(0.086, 0, -0.57), seam)
			plate("Jaw", v(0.46, 0.304, 0.35), front * cf(0, -0.323, -0.316), coat)
		else
			add("Cap", v(1.063, 0.68, 1.14), front * cf(0, 0.26, 0.055), coat)
			plate("Shade", v(0.898, 0.081, 0.47), front * cf(0, 0.194, -0.433) * rot(-0.14, 0, 0), graphite)
			add("Respirator", v(0.68, 0.55, 0.53), front * cf(0, -0.229, -0.321), coat)
			for i = -1, 1 do
				plate("Filter", v(0.048, 0.16, 0.047), front * cf(i * 0.092, -0.229, -0.567), graphite)
			end
		end
		for _, s in { -1, 1 } do
			local eye = front * cf(0.187 * s, 0.049, if ronin then -0.559 else -0.517) * rot(0, -s * 0.31, s * 0.12)
			plate("Visor", v(0.397, 0.174, 0.097), eye, graphite)
			plate("Signal", v(if synthetic then 0.113 else 0.244, 0.043, 0.039), eye * cf(0, 0, -0.058), seam).Material =
				Enum.Material.Neon
			if not phantom then
				plate("Audio", v(0.148, 0.43, 0.308), front * cf(s * 0.477, -0.05, 0.031), coat)
				plate("Trim", v(0.048, 0.194, 0.067), front * cf(s * 0.55, -0.05, 0.021), seam)
			end
		end
		bone = "UpperTorso"
		add("Jacket", v(1.48, 1.59, 1.15), cf(0, 3.94, 0), coat)
		add("Collar", v(1.25, 0.465, 1.132), cf(0, 4.547, 0.03), if ronin then seam else graphite)
		plate("Spine", v(0.61, 1.01, 0.137), cf(0, 4.04, 0.5), graphite)
		local sash = cf(0, 4.021, -0.56) * rot(0, 0, if ronin then 0.58 elseif wraith then -0.35 else 0)
		plate("Placket", v(if synthetic then 0.76 else 0.39, 1.21, 0.11), sash, graphite)
		if ronin then
			for i = -3, 3 do
				plate(
					"Weave",
					v(0.33, 0.059, 0.027),
					sash * cf(0, i * 0.147, -0.063) * rot(0, 0, if i % 2 == 0 then 0.34 else -0.34),
					seam
				)
			end
		else
			plate("Zip", v(0.047, 0.995, 0.037), sash * cf(0, 0.04, -0.063), seam)
		end
		for _, s in { -1, 1 } do
			local side = if s < 0 then "Left" else "Right"
			local vest = cf(s * 0.434, 4.073, -0.43) * rot(0, -s * 0.25, -s * 0.15)
			plate("ShoulderSeam", v(0.237, 0.78, 0.175), vest, coat)
			plate("Inset", v(0.063, 0.36, 0.037), vest * cf(0, 0.102, -0.094), seam)
			bone = side .. "UpperArm"
			local pad = cf(s * 0.84, 4.14, 0) * rot(0, 0, s * 0.17)
			add("Sleeve", v(0.629, 0.95, 0.736), pad, coat)
			if synthetic or wraith or (ronin and s == -1) then
				for i = 0, 2 do
					plate(
						"Scale",
						v(0.207, 0.179, 0.58),
						pad * cf(s * (0.263 - i * 0.032), 0.244 - i * 0.149, 0) * rot(0, 0, -0.2 * s),
						if i == 1 and ronin then seam else coat
					)
				end
			end
			add("Band", v(0.633, 0.101, 0.741), pad * cf(0, -0.26, 0), seam)
			bone = side .. "LowerArm"
			add(
				"Guard",
				v(0.543, 0.69, 0.57),
				cf(0.938 * s, 3.124, 0) * rot(0, 0, 0.193 * s),
				if synthetic then coat else graphite
			)
			bone = side .. "LowerLeg"
			plate("Shin", v(0.395, 0.525, 0.143), cf(s * 0.397, 1.461, -0.255), coat)
		end
		return head
	end
	-- NOVA wears a split race visor and a cropped circuit jacket. Build the
	-- same cosmetic pieces on the existing pose chain in all four renderers.
	if nova then
		local carbon, plum, edge = rgb("192039"), rgb("3C325F"), rgb("8770BF")
		local glass, mint, metal = rgb("10203A"), rgb("7AF5E7"), rgb("647386")
		local function shell(name: string, size: Vector3, frame: CFrame, color: Color3)
			return add(name, size, frame, color, true)
		end
		local helmet = cf(0, 5.35, -0.015)
		local head = add("Head", v(1.005, 1.15, 1.12), helmet, carbon)
		add("Crown", v(1.045, 0.7, 1.15), helmet * cf(0, 0.23, 0.024), plum)
		add("Seal", v(0.97, 0.69, 1.06), helmet * cf(0, -0.235, -0.03), dark)
		shell("Chin", v(0.37, 0.235, 0.18), helmet * cf(0, -0.33, -0.466) * rot(-0.33, 0, 0), carbon)
		shell("Intake", v(0.24, 0.054, 0.04), helmet * cf(0, -0.31, -0.558), dark)
		-- Offset racing stripe runs over the crown and down the nape.
		for i = -1, 2 do
			local ridge = helmet * rot(-0.31 - i * 0.46, 0, 0) * cf(-0.165, 0.565, 0)
			shell("Crest", v(0.103, 0.054, 0.3), ridge, if i == 2 then trim else edge)
		end
		for _, s in { -1, 1 } do
			local lens = helmet * cf(s * 0.216, 0.012, -0.481) * rot(0, -0.39 * s, 0.13 * s)
			shell("Gasket", v(0.531, 0.36, 0.107), lens, dark)
			shell("Visor", v(0.505, 0.258, 0.075), lens * cf(0, 0, -0.073), glass).Material = Enum.Material.Metal
			shell("Signal", v(0.367, 0.024, 0.017), lens * cf(0, 0.038, -0.108), mint).Material = Enum.Material.Neon
			shell("GlassEdge", v(0.245, 0.027, 0.021), lens * cf(s * 0.123, -0.068, -0.116), trim)
			local side = helmet * cf(s * 0.465, 0, 0.018)
			shell("Headset", v(0.16, 0.42, 0.355), side * rot(-0.19, 0, 0), plum)
			shell("Lock", v(0.045, 0.216, 0.207), side * cf(s * 0.09, 0, 0), metal)
			shell("Insert", v(0.05, 0.112, 0.107), side * cf(s * 0.099, 0, 0), trim)
			shell(
				"Jaw",
				v(0.21, 0.31, 0.39),
				helmet * cf(s * 0.298, -0.273, -0.345) * rot(-0.22, -s * 0.55, s * 0.32),
				jacket
			)
			shell(
				"Vent",
				v(0.124, 0.08, 0.035),
				helmet * cf(s * 0.205, -0.282, -0.526) * rot(0, -s * 0.55, s * 0.32),
				dark
			)
			shell(
				"Tail",
				v(0.29, 0.052, 0.064),
				helmet * cf(s * 0.132, -0.019, 0.541) * rot(0, s * 0.24, -s * 0.17),
				trim
			)
		end
		bone = "UpperTorso"
		add("RaceCollar", v(1.08, 0.39, 1.04), cf(0, 4.65, 0.026), carbon)
		add("Piping", v(1.075, 0.11, 1.03), cf(0, 4.709, 0.026), trim)
		add("Jacket", v(1.4, 1.49, 1.12), cf(0, 3.958, 0.008), plum)
		shell("Bib", v(0.84, 0.87, 0.18), cf(0, 4.02, -0.478) * rot(-0.06, 0, 0), carbon)
		shell("Zip", v(0.042, 1.13, 0.05), cf(0, 3.96, -0.588), metal)
		shell("Backplate", v(0.89, 0.88, 0.16), cf(0, 4.01, 0.5), carbon)
		for _, s in { -1, 1 } do
			local lapel = cf(0.432 * s, 4.102, -0.394) * rot(0, -s * 0.32, -s * 0.24)
			shell("Lapel", v(0.335, 0.87, 0.218), lapel, jacket)
			shell("Seam", v(0.07, 0.773, 0.026), lapel * cf(-s * 0.11, 0, -0.123), edge)
			shell("Harness", v(0.175, 0.767, 0.095), lapel * cf(0.034 * s, 0.074, -0.12), dark)
			shell("Clasp", v(0.201, 0.102, 0.115), lapel * cf(0.034 * s, 0.031, -0.126), metal)
			for _, dir in { -1, 1 } do
				local mark = cf(0.145 * s, 4.15, 0.603 * dir) * rot(0, 0, -s * 0.628)
				shell("Circuit", v(0.094, 0.51, 0.045), mark, trim)
			end
			shell("Waist", v(0.326, 0.2, 0.18), cf(s * 0.384, 3.446, -0.346) * rot(0, -s * 0.37, 0), dark)
		end
		for _, s in { -1, 1 } do
			local side = if s < 0 then "Left" else "Right"
			bone = side .. "UpperArm"
			local pad = cf(0.785 * s, 4.11, 0) * rot(0, 0, s * 0.2)
			add("Sleeve", v(0.634, 0.872, 0.642), pad, plum)
			shell("Shoulder", v(0.52, 0.39, 0.64), pad * cf(0, 0.181, 0) * rot(0, 0, -s * 0.39), jacket)
			shell("Cap", v(0.51, 0.09, 0.563), pad * cf(0.042 * s, 0.367, 0) * rot(0, 0, -s * 0.39), edge)
			add("Band", v(0.639, 0.143, 0.653), pad * cf(0, -0.12, 0), trim)
			bone = side .. "LowerArm"
			local wrist = cf(0.931 * s, 3.136, 0) * rot(0, 0, s * 0.19)
			add("Bracer", v(0.56, 0.722, 0.519), wrist, carbon)
			shell("Guard", v(0.172, 0.539, 0.36), wrist * cf(s * 0.208, 0.09, 0), jacket)
			add("Cuff", v(0.526, 0.123, 0.5), wrist * cf(0, -0.236, 0), trim)
			bone = side .. "UpperLeg"
			shell("Pocket", v(0.171, 0.56, 0.45), cf(s * 0.62, 2.35, 0), plum)
			bone = side .. "LowerLeg"
			shell("Knee", v(0.39, 0.4, 0.174), cf(s * 0.397, 1.49, -0.209), carbon)
			bone = side .. "Foot"
			shell("Sole", v(0.44, 0.095, 0.77), cf(0.47 * s, 0.078, -0.133), trim)
		end
		return head
	end
	local head = add("Head", v(0.93, 1.08, 1), cf(0, 5.32, -0.03), skin)
	add("Jaw", v(0.7, 0.58, 0.72), cf(0, 5.08, -0.13), skin)
	add("Crown", v(1, 0.68, 1.07), cf(0, 5.62, 0.013), hair)
	add("Lip", v(0.19, 0.028, 0.035), cf(0, 5.065, -0.49), rgb("42282B"))
	add("Bridge", v(0.116, 0.18, 0.13), cf(0, 5.219, -0.51), skin)
	for _, s in { -1, 1 } do
		local front = cf(s * 0.184, 5.34, -0.486) * rot(0, -s * 0.38, 0)
		add("Eye", v(0.148, 0.06, 0.039), front, dark)
		add("Brow", v(0.206, 0.04, 0.04), front * cf(0, 0.085, 0) * rot(0, 0, s * 0.14), hair)
		add("Comms", v(0.16, 0.32, 0.34), cf(s * 0.46, 5.27, 0.03), dark)
		add("Insert", v(0.06, 0.18, 0.2), cf(s * 0.536, 5.27, 0.03), trim)
	end
	if echo then
		add("Bob", v(1.02, 1.07, 0.72), cf(0, 5.33, 0.215), hair)
		add("Fringe", v(0.34, 1.19, 0.64), cf(-0.405, 5.255, -0.088) * rot(0.16, 0, -0.13), hair)
		add("Sweep", v(0.87, 0.3, 0.49), cf(-0.096, 5.671, -0.316) * rot(-0.18, 0.17, 0.24), rgb("25212A"))
		add("Visor", v(1, 0.215, 1.128), cf(0, 5.346, -0.058), dark)
		add("Lens", v(0.76, 0.164, 0.2), cf(0, 5.344, -0.535), rgb("273C44"))
		add("Filament", v(0.499, 0.025, 0.025), cf(0, 5.385, -0.621), trim, true)
		add("Sensor", v(0.088, 0.12, 0.12), cf(0.354, 5.341, -0.536), trim)
	else
		for i = -2, 2 do
			add("Crop", v(0.23, 0.28, 0.72), cf(i * 0.168, 5.844 - 0.045 * math.abs(i), -0.041), hair)
		end
	end
	bone = "UpperTorso"
	add("Yoke", v(1.46, 0.74, 1.05), cf(0, 4.216, 0.01), jacket)
	add("Chest", v(1.28, 1.38, 0.53), cf(0, 3.905, -0.289), if echo then dark else jacket)
	add("Collar", v(0.98, 0.38, 0.81), cf(0, 4.576, 0), if echo then jacket else dark)
	for i = 0, 2 do
		add("Plating", v(1.024 - i * 0.046, 0.314, 0.24), cf(0, 4.13 - i * 0.284, -0.467), dark)
	end
	if echo then
		add("Lining", v(0.39, 1.36, 0.108), cf(-0.12, 3.937, -0.553) * rot(0, 0, 0.49), rgb("4D4341"))
		add("Lapel", v(0.27, 1.31, 0.106), cf(-0.12, 3.937, -0.578) * rot(0, 0, 0.49), jacket)
		add("Clasp", v(0.16, 0.16, 0.04), cf(-0.2, 4.02, -0.64) * rot(0, 0, 0.78), trim, true)
	else
		local sash = cf(-0.233, 3.934, -0.585) * rot(0, 0, 0.523)
		add("Woven", v(0.337, 1.245, 0.066), sash, trim, true)
		for i = -3, 3 do
			add(
				"Braid",
				v(0.24, 0.054, 0.022),
				sash * cf(0, i * 0.157, -0.04) * rot(0, 0, if i % 2 == 0 then 0.48 else -0.48),
				rgb("9F7440"),
				true
			)
		end
	end
	for _, s in { -1, 1 } do
		local side = if s < 0 then "Left" else "Right"
		bone = side .. "UpperArm"
		local pad = cf(0.775 * s, 4.093, 0) * rot(0, 0, 0.19 * s)
		add("Shoulder", v(0.56, 0.85, 0.742), pad, jacket)
		add("Band", v(0.592, 0.13, 0.688), pad * cf(0, -0.248, 0), trim)
		bone = side .. "LowerArm"
		add("Bracer", v(0.455, 0.645, 0.491), cf(0.934 * s, 3.15, 0) * rot(0, 0, 0.2 * s), jacket)
		add("Cuff", v(0.46, 0.105, 0.48), cf(0.98 * s, 2.88, 0), trim)
		bone = side .. "LowerLeg"
		add("Knee", v(0.441, 0.54, 0.26), cf(0.397 * s, 1.491, -0.239), dark)
	end
	return head
end
return dress
