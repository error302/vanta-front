--!strict
-- ZERO local presentation. Solve in world space, keeping the stance shoe fixed.
local v = Vector3.new
local up = Vector3.yAxis
local flat = v(1, 0, 1)
local params = RaycastParams.new()
params.RespectCanCollide = true
local phase, weight = 0, 0
local depth = 0
local crouch, fall, elapsed, landing = 0, 0, 1, 0
local mathControl = require(script.Parent.ControlMath)
local function advance(mode: string, dt: number, vertical: number?): (number, number)
	depth = math.clamp(depth + (if mode == "Prone" then dt / 0.41 else -dt / 0.34), 0, 1)
	crouch += ((if mode == "Crouch" then 1 else 0) - crouch) * (1 - math.exp(-14 * dt))
	if mode == "Airborne" then
		fall = math.max(fall, -(vertical or 0))
		elapsed = 0
	else
		elapsed += dt
		if elapsed >= 0.34 then
			fall = 0
		end
	end
	landing = mathControl.impact(fall, elapsed)
	return depth, landing
end
local velocity = Vector3.zero
local plants: { [string]: Vector3 } = {}
local owner: Humanoid? = nil
local function smooth(x: number)
	return x * x * (3 - 2 * x)
end
local function align(a: Vector3, b: Vector3): CFrame
	local n = a:Cross(b)
	if n.Magnitude < 0.00001 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(n.Unit, a:Angle(b))
end
local function reset()
	owner = nil
	table.clear(plants)
	velocity = Vector3.zero
	phase, weight = 0, 0
end
local function pose(
	f: { [string]: CFrame },
	h: Humanoid,
	root: BasePart,
	view: Vector3,
	mode: string,
	dt: number
): number
	if owner ~= h then
		reset()
		owner = h
		if depth > 0 then
			weight = 1
		end
		params.FilterDescendantsInstances = { h.Parent :: Instance }
	end
	if
		mode == "Dive"
		or mode == "Roll"
		or mode == "Mantle"
		or mode == "Slide"
		or mode == "Airborne"
		or view.Magnitude < 0.01
	then
		-- Release contact without restarting the stride on every airborne frame.
		table.clear(plants)
		weight = 0
		velocity = root.AssemblyLinearVelocity * flat
		local speed = math.min(velocity.Magnitude, 26)
		phase = (phase + dt * speed / math.clamp(2.5 + speed * 0.21, 2.5, 7.8)) % 1
		return 0
	end
	weight = math.min(1, weight + dt * 9)

	local low = smooth(depth)
	local facing = CFrame.lookAt(Vector3.zero, view)
	local floor = root.Position - up * (h.HipHeight + root.Size.Y / 2)
	local planar = root.AssemblyLinearVelocity * flat
	velocity = velocity:Lerp(planar, 1 - math.exp(-22 * dt))
	local speed = math.min(26, velocity.Magnitude)
	local travel = if speed > 0.25 then velocity.Unit else Vector3.zero
	local amount = math.min(1, speed / 5)
	local stride = math.clamp(2.5 + speed * 0.21, 2.5, 7.8)
	phase = (phase + dt * speed / stride) % 1
	local beat = phase * 2 * math.pi
	local sway = math.sin(beat) * amount
	local localDir = facing:VectorToObjectSpace(velocity) / 26
	local sink = (0.1 + 0.27 * amount) * (1 - crouch) + 0.78 * crouch + landing
	local lateral = math.abs(travel:Dot(facing.RightVector)) * amount
	local height = 2.93 - sink + 0.052 * amount * math.cos(2 * beat)
	local hip = v(0, 2.93, 0)
	local pivot = floor + up * (height + (0.62 - height) * low) + facing.RightVector * 0.058 * sway
	local spine = CFrame.new(pivot)
		* facing
		* CFrame.Angles(-1.39 * low + 0.15 * localDir.Z, 0.065 * sway, -0.13 * localDir.X)
		* CFrame.new(-hip)
	local prior = f.LowerTorso
	local base = prior:Lerp(spine, weight)
	local delta = base * prior:Inverse()
	for name, cf in f do
		f[name] = delta * cf
	end
	local chest = f.UpperTorso:Lerp(base, low)
	local neck = v(0, 4.81, 0)
	f.Head = chest
		* CFrame.new(neck)
		* CFrame.Angles(1.14 * low, 0, 0)
		* CFrame.new(-neck)
		* f.UpperTorso:Inverse()
		* f.Head
	f.UpperTorso = chest
	for _, side in { "Left", "Right" } do
		local s = if side == "Left" then -1 else 1
		local a, b, c = v(0.293 * s, 2.764, 0), v(0.392 * s, 1.56, -0.01), v(0.47 * s, 0.448, 0)
		if low > 0 then
			local shoulder = v(0.687 * s, 4.31, 0)
			local elbow = v(0.84 * s, 3.54, 0)
			local wrist = v(s, 2.72, -0.035)
			local upper = side .. "UpperArm"
			local lower = side .. "LowerArm"
			local hand = side .. "Hand"
			local function arm(key: string, parent: CFrame, joint: Vector3, angle: number)
				local rotation = f[key].Rotation:Lerp(parent.Rotation * CFrame.Angles(angle, 0, 0), low)
				f[key] = CFrame.new(parent * joint) * rotation * CFrame.new(-joint)
			end
			arm(upper, chest, shoulder, 2.04 + 0.17 * sway * s)
			arm(lower, f[upper], elbow, 1.37)
			arm(hand, f[lower], wrist, -0.15)
		end
		local origin = base * a
		local t = (phase + (if s == 1 then 0.5 else 0)) % 1
		local stance = math.min(0.52, (2.18 - 0.26 * lateral) / stride)
		local u = math.clamp((t - stance) / (1 - stance), 0, 1)
		local lift = math.sin(math.pi * u) * amount
		local reach = stride * stance * 0.5 * amount
		local home = floor + facing.RightVector * (0.43 * s)
		local lane = home + (facing.RightVector * 0.24 + facing.LookVector * 0.34) * s * lateral
		local goal = lane + travel * (reach * (if t < stance then 1 - 2 * t / stance else 2 * smooth(u) - 1))
		-- Separate the passing shoe from the supporting ankle during a side step.
		local across = (goal - floor):Dot(facing.RightVector) * s
		if across < 0.16 then
			goal += facing.RightVector * s * (0.16 - across)
		end
		local lock = plants[side]
		if t >= stance or speed < 0.7 or low > 0.02 then
			plants[side] = nil
		elseif not lock or ((lock - goal) * flat).Magnitude > 0.5 then
			plants[side] = goal
		else
			goal = lock
		end
		local crawl = home
			+ facing.RightVector * s * (0.33 + 0.16 * sway * s)
			- facing.LookVector * (2.24 - 0.22 * sway * s)
		goal = goal:Lerp(crawl, low)
		local hit = workspace:Raycast(goal + up * 1.35, -up * 2.55, params)
		local normal = if hit and hit.Normal.Y > 0.55 then hit.Normal else up
		local target = (if hit then hit.Position else goal) + up * (0.448 + lift * (0.43 - 0.34 * low) + 0.17 * low)
		local axis = target - origin
		local dir = if axis.Magnitude > 0.001 then axis.Unit else -up
		local l1, l2 = (b - a).Magnitude, (c - b).Magnitude
		local length = math.clamp(axis.Magnitude, 0.2, l1 + l2 - 0.001)
		local along = (l1 * l1 - l2 * l2 + length * length) / (2 * length)
		local pole = facing.LookVector * (1 - low) + facing.RightVector * s * (0.19 + 0.95 * low) - up * 0.19 * low
		local bend = pole - dir * pole:Dot(dir)
		if bend.Magnitude < 0.001 then
			bend = facing.RightVector
		end
		local knee = origin + dir * along + bend.Unit * math.sqrt(math.max(0, l1 * l1 - along * along))
		local ankle = origin + dir * length
		local function segment(key: string, joint: Vector3, pos: Vector3, rot: CFrame)
			local name = side .. key
			f[name] = CFrame.new(pos) * f[name].Rotation:Lerp(rot, weight) * CFrame.new(-joint)
		end
		segment("UpperLeg", a, origin, align(facing:VectorToWorldSpace(b - a), knee - origin) * facing)
		segment(
			"LowerLeg",
			b,
			f[side .. "UpperLeg"] * b,
			align(facing:VectorToWorldSpace(c - b), ankle - knee) * facing
		)
		segment(
			"Foot",
			c,
			f[side .. "LowerLeg"] * c,
			align(up, normal) * facing * CFrame.Angles(-0.22 * lift - 1.13 * low, -s * (0.09 + 0.32 * low), 0)
		)
	end
	return low
end
return { pose = pose, reset = reset, advance = advance }
