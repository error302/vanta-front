--!strict
-- DEV_ONLY local ZERO study. Joined to the existing suit's single BulkMoveTo.
local v, rgb = Vector3.new, Color3.fromHex
local rubber, tape, canvas = rgb("101921"), rgb("35424C"), rgb("26323F")
local graphite, alloy, orange = rgb("445361"), rgb("839399"), rgb("F3883A")
local fabric, metal = Enum.Material.SmoothPlastic, Enum.Material.Metal
local function fit(suit: Model, parts: { BasePart }, centers: { CFrame }, bones: { string })
	local bone = "UpperTorso"
	local function add(
		name: string,
		size: Vector3,
		center: CFrame,
		color: Color3,
		surface: Enum.Material?,
		round: boolean?
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = surface or fabric
		p.Color = color
		p.Parent = suit
		table.insert(parts, p)
		table.insert(centers, center)
		table.insert(bones, bone)
	end
	local cf, rot = CFrame.new, CFrame.Angles
	-- Tapered commuter pack with a rigid top flap and a separate lower roll.
	add("Liner", v(0.92, 1.22, 0.38), cf(0, 3.89, 0.485), rubber)
	add("Pack", v(1.06, 1.05, 0.38), cf(0, 3.89, 0.54), canvas)
	add("Lid", v(0.85, 0.31, 0.45), cf(0, 4.377, 0.56) * rot(-0.17, 0, 0), graphite)
	add("Fold", v(0.85, 0.062, 0.078), cf(0, 4.235, 0.8), rubber)
	add("Pocket", v(0.86, 0.54, 0.16), cf(0, 3.918, 0.739), tape)
	add("Roll", v(0.94, 0.37, 0.37), cf(0, 3.45, 0.6), canvas, fabric, true)
	add("Collar", v(0.76, 0.16, 0.2), cf(0, 4.707, 0.432) * rot(-0.23, 0, 0), tape)
	for _, s in { -1, 1 } do
		add("Harness", v(0.145, 0.235, 0.73), cf(s * 0.525, 4.45, 0.096) * rot(0.42, 0, -s * 0.3), rubber)
		add("Yoke", v(0.135, 0.56, 0.12), cf(s * 0.52, 4.46, 0.37) * rot(-0.44, 0, s * 0.24), graphite)
		add("Gusset", v(0.22, 0.24, 0.4), cf(s * 0.404, 4.373, 0.548) * rot(0, 0, s * 0.785), canvas)
		add("Webbing", v(0.093, 1.08, 0.051), cf(s * 0.335, 3.932, 0.815), rubber)
		add("Latch", v(0.147, 0.15, 0.05), cf(s * 0.335, 4.178, 0.855), graphite, metal)
		add("Lock", v(0.088, 0.04, 0.028), cf(s * 0.335, 4.178, 0.886), orange)
		add("Belt", v(0.093, 0.388, 0.388), cf(s * 0.335, 3.45, 0.6), rubber, fabric, true)
		add("Chevron", v(0.24, 0.064, 0.025), cf(s * 0.085, 3.935, 0.834) * rot(0, 0, s * 0.73), alloy, metal)
	end
	add("Tag", v(0.09, 0.238, 0.05), cf(-0.502, 3.873, 0.757) * rot(0, 0, -0.2), orange)
	bone = "Head"
	-- Padded ear cups, floating bridge and a rear tensioner sit on the faceted shell.
	add("Bridge", v(0.49, 0.082, 0.179), cf(0, 5.861, 0.032), tape)
	add("Tensioner", v(0.49, 0.129, 0.12), cf(0, 5.355, 0.449), rubber)
	add("Adjuster", v(0.23, 0.167, 0.059), cf(0, 5.355, 0.525), graphite, metal)
	add("Crown", v(0.39, 0.15, 0.46), cf(0, 5.755, 0.17) * rot(0.36, 0, 0), tape, metal)
	add("RearPad", v(0.38, 0.18, 0.12), cf(0, 5.16, 0.424) * rot(-0.31, 0, 0), tape)
	for i = -1, 1 do
		add("Vent", v(0.22, 0.022, 0.027), cf(0, 5.58 + i * 0.052, 0.46 - i * 0.042) * rot(0.68, 0, 0), rubber)
	end
	for _, s in { -1, 1 } do
		add("Headband", v(0.079, 0.406, 0.17), cf(s * 0.352, 5.716, 0.032) * rot(0, 0, s * 0.765), tape)
		add("Support", v(0.091, 0.28, 0.106), cf(s * 0.471, 5.481, 0.032), graphite, metal)
		add("Rim", v(0.088, 0.32, 0.24), cf(s * 0.316, 5.642, 0.203) * rot(0.3, 0, s * 0.76), graphite, metal)
		add("Clip", v(0.072, 0.117, 0.05), cf(s * 0.195, 5.355, 0.522), alloy, metal)
		add("Cushion", v(0.18, 0.414, 0.414), cf(s * 0.439, 5.253, 0.044), rubber, fabric, true)
		add("EarCup", v(0.105, 0.324, 0.324), cf(s * 0.546, 5.253, 0.044), graphite, metal, true)
		add("Insert", v(0.03, 0.225, 0.225), cf(s * 0.602, 5.253, 0.044), rubber, metal, true)
		add("RearBand", v(0.391, 0.106, 0.077), cf(s * 0.344, 5.355, 0.343) * rot(0, s * 0.82, 0), tape)
	end
end
return fit
