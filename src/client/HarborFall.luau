--!strict
-- Short local, position-based ragdoll for a visible solo guard on a clear, flat deck.
-- Uses the existing cosmetic rig. The server proxy and every physical part remain untouched.
local v = Vector3.new
local cf = CFrame.new
local up = Vector3.yAxis
local function create(
	frames: { [string]: CFrame },
	floor: CFrame,
	links: any,
	swing: (Vector3, Vector3) -> CFrame,
	params: RaycastParams
)
	local origin = floor.Position
	local back = -floor.LookVector
	-- Abort near a wall, stair or drop rather than push a silhouette through it.
	for _, dx in { -1.15, 0, 1.15 } do
		local lane = origin + floor.RightVector * dx
		for _, distance in { -1.6, 0, 3.65 } do
			local hit = workspace:Raycast(lane + up + back * distance, -up * 2, params)
			if not hit or math.abs(hit.Position.Y - origin.Y) > 0.18 or hit.Normal.Y < 0.96 then
				return nil
			end
		end
		if
			workspace:Raycast(lane + up * 0.65 - back * 1.95, back * 6.2, params)
			or workspace:Raycast(lane + up * 2.4 - back, back * 4.9, params)
		then
			return nil
		end
	end
	local positions: { [string]: Vector3 } = {}
	local previous: { [string]: Vector3 } = {}
	local original = table.clone(frames)
	local pivots: { [string]: Vector3 } = {}
	local segments = {}
	local constraints = {}
	local radius: { [string]: number } = {}
	local function joint(id: string, position: Vector3, r: number)
		positions[id] = position
		previous[id] = position - back * math.max(0, position.Y - origin.Y - 1) * 0.017
		radius[id] = r
	end
	local function bind(a: string, b: string)
		table.insert(constraints, { a = a, b = b, length = (positions[a] - positions[b]).Magnitude })
	end
	for _, link in links do
		local id = link.name
		pivots[id] = link.pivot
		joint(
			id,
			frames[id] * link.pivot,
			if id == "Head" then 0.62 elseif id:find("Torso") then 0.54 elseif id:find("Foot") then 0.41 else 0.26
		)
		if link.parent ~= "" then
			bind(link.parent, id)
		end
	end
	joint("Crown", frames.Head * v(0, 5.61, 0), 0.58)
	bind("Head", "Crown")
	bind("LowerTorso", "Head")
	for _, side in { "Left", "Right" } do
		bind("Head", side .. "UpperArm")
		bind("UpperTorso", side .. "UpperLeg")
		bind("LowerTorso", side .. "UpperArm")
		-- Soft elbow and knee limits. Prevent inversion into the torso.
		for _, pair in { { "UpperArm", "Hand" }, { "UpperLeg", "Foot" } } do
			local a, b = side .. pair[1], side .. pair[2]
			table.insert(
				constraints,
				{ a = a, b = b, length = (positions[a] - positions[b]).Magnitude * 0.65, limit = true }
			)
		end
	end
	bind("LeftUpperArm", "RightUpperArm")
	bind("LeftUpperLeg", "RightUpperLeg")
	local function bone(a: string, b: string)
		table.insert(segments, { a = a, b = b, dir = positions[b] - positions[a] })
	end
	bone("LowerTorso", "Head")
	bone("UpperTorso", "Head")
	bone("Head", "Crown")
	for _, side in { "Left", "Right" } do
		bone(side .. "UpperArm", side .. "LowerArm")
		bone(side .. "LowerArm", side .. "Hand")
		bone(side .. "UpperLeg", side .. "LowerLeg")
		bone(side .. "LowerLeg", side .. "Foot")
	end
	local function integrate()
		for id, p in positions do
			local drag = if p.Y <= origin.Y + radius[id] + 0.005 then 0.52 else 0.985
			positions[id] = p + (p - previous[id]) * drag - up * (47 / 3600)
			previous[id] = p
		end
		for _ = 1, 5 do
			for _, link in constraints do
				local diff = positions[link.b] - positions[link.a]
				local length = diff.Magnitude
				if length > 0.0001 and (not link.limit or length < link.length) then
					local correction = diff * (0.5 - 0.5 * link.length / length)
					positions[link.a] += correction
					positions[link.b] -= correction
				end
			end
			for id, p in positions do
				local surface = origin.Y + radius[id]
				if p.Y < surface then
					positions[id] = v(p.X, surface, p.Z)
				end
			end
		end
	end
	local remainder = 0
	return function(dt: number)
		remainder += math.min(dt, 0.067)
		while remainder >= 1 / 60 do
			integrate()
			remainder -= 1 / 60
		end
		for _, seg in segments do
			local a = seg.a
			frames[a] = cf(positions[a])
				* swing(seg.dir, positions[seg.b] - positions[a])
				* original[a].Rotation
				* cf(-pivots[a])
		end
		for _, side in { "Left", "Right" } do
			for _, endId in { "Hand", "Foot" } do
				local id = side .. endId
				local parent = side .. (if endId == "Foot" then "LowerLeg" else "LowerArm")
				local delta = frames[parent].Rotation * original[parent].Rotation:Inverse()
				frames[id] = cf(positions[id]) * delta * original[id].Rotation * cf(-pivots[id])
			end
		end
		frames.ARC7 = frames.UpperTorso * original.UpperTorso:Inverse() * original.ARC7
	end
end
return create
