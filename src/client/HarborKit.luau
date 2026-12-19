--!strict
-- PROPOSED field interpretations of roster sections 3.2, 3.4 and 3.6.
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromHex
local dark, hair = rgb("181E26"), rgb("14141A")
local function dress(id: string, model: Model, parts: { BasePart }, offsets: { CFrame }, bones: { string }): BasePart
	local nova, echo = id == "op_nova", id == "op_echo"
	local jacket = rgb(if nova then "57428F" elseif echo then "D7D2C4" else "343B42")
	local trim = rgb(if nova then "25AFA9" elseif echo then "A69262" else "287578")
	local skin = rgb(if nova then "AD7459" elseif echo then "BC876D" else "664032")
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
		p.Material = Enum.Material.SmoothPlastic
		if not flat then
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
	if nova then
		for i = 0, 3 do
			add(
				"Sweep",
				v(0.29, 0.35, 0.96),
				cf(-0.3 + i * 0.2, 5.76, 0.02) * rot(-0.12, 0.31, 0.1),
				if i == 1 then trim else hair
			)
		end
	elseif echo then
		add("Bob", v(1.02, 1.07, 0.72), cf(0, 5.33, 0.215), hair)
		add("Fringe", v(0.34, 1.19, 0.64), cf(-0.405, 5.255, -0.088) * rot(0.16, 0, -0.13), hair)
		add("Visor", v(1, 0.185, 1.128), cf(0, 5.346, -0.058), jacket)
		add("Lens", v(0.75, 0.098, 0.2), cf(0, 5.344, -0.535), dark)
	else
		for i = -2, 2 do
			add("Crop", v(0.23, 0.28, 0.72), cf(i * 0.168, 5.844 - 0.045 * math.abs(i), -0.041), hair)
		end
	end
	bone = "UpperTorso"
	add("Yoke", v(1.46, 0.74, 1.05), cf(0, 4.216, 0.01), jacket)
	add("Chest", v(1.28, 1.38, 0.53), cf(0, 3.905, -0.289), if echo then dark else jacket)
	add("Collar", v(0.98, if nova then 0.22 else 0.38, 0.81), cf(0, 4.576, 0), if echo then jacket else dark)
	for i = 0, 2 do
		add("Plating", v(1.024 - i * 0.046, 0.314, 0.24), cf(0, 4.13 - i * 0.284, -0.467), dark)
	end
	if nova then
		add("Circuit", v(1.26, 0.25, 0.18), cf(0, 4.23, 0.477) * rot(0, 0, -0.21), trim)
	elseif echo then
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
		add("Shoulder", v(if nova then 0.675 else 0.56, 0.85, 0.742), pad, jacket)
		add("Band", v(0.592, 0.13, 0.688), pad * cf(0, -0.248, 0), trim)
		bone = side .. "LowerArm"
		add("Bracer", v(0.455, 0.645, 0.491), cf(0.934 * s, 3.15, 0) * rot(0, 0, 0.2 * s), jacket)
		add("Cuff", v(0.46, 0.105, 0.48), cf(0.98 * s, 2.88, 0), trim)
		bone = side .. "LowerLeg"
		add("Knee", v(0.441, 0.54, 0.26), cf(0.397 * s, 1.491, -0.239), dark)
		if nova then
			bone = side .. "Foot"
			add("Sole", v(0.475, 0.095, 0.835), cf(0.47 * s, 0.078, -0.133), trim)
		end
	end
	return head
end
return dress
