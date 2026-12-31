--!strict
-- ZERO local presentation. Solve in world space, keeping the stance shoe fixed.
local v = Vector3.new
local up = Vector3.yAxis
local flat = v(1, 0, 1)
local clips = require(game.ReplicatedStorage.shared.ZeroMotion)
local AudioMixer = require(game.ReplicatedStorage.shared.AudioMixer)
local GameAudio = require(script.Parent.GameAudio)
local blend = require(game.ReplicatedStorage.shared.PresentationMotion)
local motion = require(game.ReplicatedStorage.shared.OperatorMotion)
local function new(emitSteps: boolean?, stepOrigin: (() -> Vector3?)?)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local phase, weight = 0, 0
	local sharedPhase: number? = nil
	local localMode: string? = nil
	local function sync(nextPhase: number, mode: string)
		sharedPhase, localMode = nextPhase, mode
	end

	local depth, extension, flight, slide = 0, 0, 0, 0
	local lead = 1
	local jumpSide, jumpSpeed, takeoffPending = 1, 0, false
	local corner, cornerRate = 0, 0
	local slideSink = 0
	local runBlend = 0
	local ready = 0
	local breath = 0
	local airTime, lastAir = 0, 0
	local crouch, fall, elapsed, landing = 0, 0, 1, 0
	local compression, compressionRate = 0, 0
	local contacts: { [string]: boolean } = {}
	local lastStep = -100

	local function advance(
		mode: string,
		dt: number,
		vertical: number?,
		diveTime: number?,
		hold: boolean?
	): (number, number)
		if mode == "Dive" then
			local stretch, contact, lift = clips.dive(diveTime or 0, hold == true)
			-- Limit corrections when the landing choice changes late or replication skips frames.
			local step = dt * 6
			extension += math.clamp(stretch - extension, -step, step)
			depth += math.clamp(contact - depth, -step, step)
			flight = lift
		else
			flight = 0
			depth = math.clamp(depth + (if mode == "Prone" then dt / 0.41 else -dt / 0.34), 0, 1)
			extension += math.clamp(depth - extension, -dt * 5, dt * 5)
		end
		if mode == "Slide" and slide == 0 then
			lead = if phase < 0.5 then -1 else 1
		end
		slide = math.clamp(
			slide + (if mode == "Slide" then dt / 0.14 else -dt / (if mode == "Prone" then 0.40 else 0.165)),
			0,
			1
		)
		if mode ~= "Prone" or depth == 1 then
			slideSink = slide
		end
		-- Retain the bent knees through the descent. Unfolding them first
		-- would pull the pelvis back up at the start of a crawl.
		if mode ~= "Prone" or depth == 1 then
			crouch += ((if mode == "Crouch" then 1 else 0) - crouch) * (1 - math.exp(-16 * dt))
		end
		if mode == "Airborne" then
			if airTime == 0 then
				fall = 0
				jumpSide = clips.takeoff(sharedPhase or phase)
				takeoffPending = true
			end
			airTime += dt
			fall = math.max(fall, -(vertical or 0))
			elapsed = 0
		else
			if airTime > 0 then
				lastAir, airTime = airTime, 0
			end
			elapsed += dt
			if elapsed >= 0.34 then
				fall = 0
			end
		end
		landing = motion.landing(fall, elapsed, lastAir)
		compression, compressionRate = clips.absorb(compression, compressionRate, landing, dt,
			game.Players.LocalPlayer:GetAttribute("VFReducedMotion") == true or game.GuiService.ReducedMotionEnabled)
		return depth, landing
	end
	local velocity = Vector3.zero
	local momentum = Vector3.zero
	local lastFloor: Vector3? = nil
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
		table.clear(contacts)
		lastStep = -100
		velocity = Vector3.zero
		momentum = Vector3.zero
		lastFloor = nil
		phase, weight = 0, 0
		corner, cornerRate = 0, 0
		runBlend = 0
		ready = 0
	end
	-- Changing perspective hides the suit but must not clear a live jump or
	-- stance. Only a new character resets the camera's contact history too.
	local function resetBody()
		reset()
		compression, compressionRate = 0, 0
		airTime, lastAir, landing, fall, elapsed = 0, 0, 0, 0, 1
		depth, extension, flight, slide, slideSink, crouch = 0, 0, 0, 0, 0, 0
		sharedPhase, localMode = nil, nil
		lead, breath = 1, 0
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
		if mode == "Roll" or mode == "Mantle" or mode == "Airborne" or view.Magnitude < 0.01 then
			if mode == "Airborne" then
				-- Add the tuck around ZERO's actual hips/knees and carry each
				-- child through the same arc, retaining native jump animation.
				local vertical = root.AssemblyLinearVelocity.Y
				local tuck = motion.jump(airTime, vertical)
				local landingPrep = blend.prepare(airTime, vertical)
				if takeoffPending then
					jumpSpeed = (root.AssemblyLinearVelocity * flat).Magnitude
					takeoffPending = false
				end
				local axis = f.LowerTorso.RightVector
				for _, side in { "Left", "Right" } do
					local s = if side == "Left" then -1 else 1
					local leg = side .. "UpperLeg"
					local shin = side .. "LowerLeg"
					local hip = f[leg] * v(s * 0.293, 2.764, 0)
					local knee = f[shin] * v(s * 0.392, 1.56, -0.01)
					local angle, flex, toe = clips.jumpLeg(tuck, s == jumpSide, jumpSpeed)
					-- Unfold the lead leg, flex the trailing knee and level the soles before contact.
					local brace = if s == jumpSide then .08 else .16
					angle += landingPrep * brace
					flex -= landingPrep * (brace + .11)
					toe += landingPrep * .11
					local ankle = f[side .. "Foot"] * v(s * 0.47, 0.448, 0)
					local fold = CFrame.new(hip) * CFrame.fromAxisAngle(axis, angle) * CFrame.new(-hip)
					local bend = fold * CFrame.new(knee) * CFrame.fromAxisAngle(axis, flex) * CFrame.new(-knee)
					f[leg], f[shin] = fold * f[leg], bend * f[shin]
					f[side .. "Foot"] = bend * CFrame.new(ankle) * CFrame.fromAxisAngle(axis, toe)
						* CFrame.new(-ankle) * f[side .. "Foot"]
				end
			end
			-- Release contact without restarting the stride on every airborne frame.
			table.clear(plants)
			weight = 0
			velocity = root.AssemblyLinearVelocity * flat
			momentum = velocity
			lastFloor = nil
			table.clear(contacts)
			return 0
		end
		weight = math.min(1, weight + dt * 11)
		local now = os.clock()

		local low = smooth(extension)
		local skid = motion.slide(slide)
		local ground = smooth(depth)
		local facing = CFrame.lookAt(Vector3.zero, view)
		local floor = root.Position - up * (h.HipHeight + root.Size.Y / 2)
		local planar = root.AssemblyLinearVelocity * flat
		local priorVelocity = velocity
		velocity = velocity:Lerp(planar, 1 - math.exp(-26 * dt))
		local speed = math.min(32, velocity.Magnitude)
		local travel = if speed > 0.25 then velocity.Unit else Vector3.zero
		local turn = 0
		if priorVelocity.Magnitude > 5 and speed > 5 then
			local prev = priorVelocity.Unit
			turn = clips.corner(prev:Cross(travel).Y, prev:Dot(travel), speed, dt)
		end
		corner, cornerRate = clips.spring(corner, cornerRate, turn * (1 - low), dt, 20)
		local amount = math.min(1, speed / 5)
		local stride = clips.stride(speed)
		if sharedPhase then
			phase = sharedPhase
		else
			local distance = if lastFloor then ((floor - lastFloor) * flat).Magnitude else nil
			lastFloor = floor
			if mode ~= "Slide" and mode ~= "Dive" then
				phase = clips.advance(phase, speed, dt, distance)
			end
		end
		local beat = phase * 2 * math.pi
		local sway = math.sin(beat) * amount * (1 - skid) * (1 - flight)
		local pullCycle, hipRise = motion.crawl(phase)
		local crawlDrive = (0.72 * pullCycle * amount + 0.28 * sway) * (1 - flight)
		local localDir = facing:VectorToObjectSpace(velocity) / math.max(26, speed)
		local sink = 0.1 + landing
		local forwardStep, sideStep = travel:Dot(facing.LookVector), travel:Dot(facing.RightVector)
		local lateral = math.abs(sideStep) * amount
		local stance, clearance = clips.support(stride, lateral)
		-- A short weight transfer on push-off and braking. Integrate on the
		-- visual body only, without adding latency to camera look or steering.
		momentum = momentum:Lerp(planar, 1 - math.exp(-8 * dt))
		local transfer = facing:VectorToObjectSpace(velocity - momentum) / 18
		local balance = (1 - low) * (1 - skid) * (1 - crouch)
		local driveZ = math.clamp(transfer.Z, -1, 1) * balance
		local driveX = math.clamp(transfer.X, -1, 1) * balance
		local height = 2.93 - sink - 0.105 * math.min(1, driveX * driveX + driveZ * driveZ)
		runBlend += (clips.sprint(speed) - runBlend) * (1 - math.exp(-16 * dt))
		local run = runBlend * (1 - skid) * (1 - low)
		local bendWeight = if crouch > 0.01 then crouch else 0
		local pelvis, pitch = clips.body(phase, run, bendWeight)
		local gaitWeight = math.max(amount, bendWeight) * (1 - skid) * (1 - low)
		height += (0.10 + pelvis * 3.2) * gaitWeight
		local tilt = (pitch - 0.14) * gaitWeight
		-- Left shoulder leads. Leave the native rig and its movement inputs untouched.
		local armed = not h:GetAttribute("VFStowed") and not h:GetAttribute("VFMantle")
		ready += ((if armed then 1 else 0) - ready) * (1 - math.exp(-14 * dt))
		local brace = ready * (1 - skid) * (1 - low)
		local hold = brace * (1 - run)
		breath = (breath + dt * 2.35) % (2 * math.pi)
		local reduced = game.Players.LocalPlayer:GetAttribute("VFReducedMotion")
		local catch = compression * (1 - low) * (1 - skid) * weight
		local rise = if reduced
			then 0
			else math.sin(breath) * (1 - amount)
		height -= 0.105 * hold * (1 - crouch)
		height += (1.10 - height) * motion.slide(slideSink) + 0.24 * flight
		local hip = v(0, 2.93, 0)
		-- Carry weight on one hip. Keep the lead leg clear of the pack
		-- in the rear camera while the chest stays oriented toward the view.
		local bias = lead * skid * (1 - low)
		local rootShift, reachScale = blend.travel(phase, speed, bendWeight, lateral)
		local pivot = floor + travel * rootShift * (1-skid) * (1-low) + up * (height + (0.62 + 0.105 * hipRise * amount - height) * ground)
			+ facing.RightVector * (0.058 * sway - 0.16 * bias - 0.10 * corner)
		local spine = CFrame.new(pivot)
			* facing
			* CFrame.Angles(
				-1.39 * low + (0.07 * localDir.Z - 0.12 * run) * (1 - low) * (1 - skid) + 0.29 * skid,
				(0.065 * sway + 0.092 * ground * crawlDrive) - bias * 0.46,
				-(0.13 + 0.29 * flight) * localDir.X + 0.19 * bias + 0.16 * corner
			)
			* CFrame.new(-hip)
		local prior = f.LowerTorso
		local base = prior:Lerp(spine, weight)
		local delta = base * prior:Inverse()
		for name, cf in f do
			f[name] = delta * cf
		end
		local waist = v(0, 3.09, 0)
		local drive = base
			* CFrame.new(waist)
			* CFrame.Angles(
				-tilt - 0.32 * landing - 0.056 * catch + 0.1 * run - 0.14 * skid - 0.14 * hold + 0.012 * rise * hold + 0.15 * driveZ,
				-0.21 * run * sway - 0.34 * hold - 0.11 * hold * sway + 0.27 * bias,
				-0.045 * run * sway - 0.052 * hold - 0.04 * corner - 0.12 * driveX
			)
			* CFrame.new(-waist)
		local chest = f.UpperTorso:Lerp(drive, math.max(low, skid, run, brace) * weight)
		local shift = chest * f.UpperTorso:Inverse()
		local neck = v(0, 4.81, 0)
		-- Keep the gaze forward as the shoulders swing and absorb braking.
		local steady = if reduced then 0 else (1 - low) * (1 - skid) * weight
		f.Head = chest
			* CFrame.new(neck)
			* CFrame.Angles(1.14 * low + 0.075 * hold + steady * (0.18 * landing + 0.034 * catch - 0.085 * driveZ),
				0.31 * hold + 0.09 * hold * sway + 0.19 * bias + steady * 0.11 * run * sway,
				-0.05 * hold - 0.13 * bias - 0.09 * corner + steady * (0.07 * driveX + 0.08 * localDir.X))
			* CFrame.new(-neck)
			* f.UpperTorso:Inverse()
			* f.Head
		f.UpperTorso = chest
		for _, side in { "Left", "Right" } do
			local s = if side == "Left" then -1 else 1
			local a, b, c = v(0.293 * s, 2.764, 0), v(0.392 * s, 1.56, -0.01), v(0.47 * s, 0.448, 0)
			if math.max(low, skid, run, brace) > 0 then
				local shoulder = v(0.687 * s, 4.31, 0)
				local elbow = v(0.84 * s, 3.54, 0)
				local wrist = v(s, 2.72, -0.035)
				local upper = side .. "UpperArm"
				local lower = side .. "LowerArm"
				local hand = side .. "Hand"
				local function arm(key: string, parent: CFrame, joint: Vector3, angle: number)
					local rotation = (shift * f[key]).Rotation:Lerp(
						parent.Rotation * CFrame.Angles(angle, 0, 0),
						math.max(low, skid, run)
					)
					f[key] = CFrame.new(parent * joint) * rotation * CFrame.new(-joint)
				end
				arm(upper, chest, shoulder, (2.04 + 0.25 * crawlDrive * s) * low + (1 - low) * (0.28 - 0.84 * s * sway))
				arm(lower, f[upper], elbow, 1.37 - 0.4 * skid - 0.22 * low * crawlDrive * s)
				arm(hand, f[lower], wrist, -0.15)
			end
			local origin = base * a
			local t = (phase + (if s == 1 then 0.5 else 0)) % 1
			local u = math.clamp((t - stance) / (1 - stance), 0, 1)
			local shoeLift, shoePitch = clips.foot(u, run, bendWeight)
			local toe, bank = clips.ankle(u, shoePitch * amount * (1 - skid) * (1 - low), forwardStep, sideStep)
			local lift = shoeLift * amount * 3.2
			local reach = stride * stance * 0.5 * amount * reachScale
			local home = floor + facing.RightVector * (0.43 * s)
			home += (facing.RightVector * 0.105 - facing.LookVector * 0.32) * s * hold * (1 - amount)
			local lane = home + (facing.RightVector * 0.17 + facing.LookVector * 0.36) * s * lateral
			local goal = lane + travel * (reach * (if t < stance then 1 - 2 * t / stance else 2 * smooth(u) - 1))
			-- Separate the passing shoe from the supporting ankle during a side step.
			local across = (goal - floor):Dot(facing.RightVector) * s
			if across < clearance then
				goal += facing.RightVector * s * (clearance - across)
			end
			local lock = plants[side]
			if t >= stance or speed < 0.7 or skid > 0 or low > 0.02 or weight < 1 then
				plants[side] = nil
			elseif not lock or ((lock - goal) * flat).Magnitude > 0.78
				or (lock - floor):Dot(facing.RightVector) * s < clearance - 0.05 then
				plants[side] = goal
			else
				goal = lock
			end
			-- Pull one knee up along the direction of travel while the
			-- opposite leg extends. Remain inside the two-link reach.
			local pull = 0.5 * (amount + crawlDrive * s)
			local crawl = home
				+ facing.RightVector * s * (0.28 + 0.12 * pull)
				- facing.LookVector * (2.18 - 0.32 * amount)
				+ travel * (0.44 * crawlDrive * s)
			local forward = if travel.Magnitude > 0 then travel else facing.LookVector
			local acrossSlide = forward:Cross(up)
			local shoe = home + forward * (if s == lead then 1.72 else 0.60)
				+ acrossSlide * s * (if s == lead then 1.05 else 0.48)
			goal = goal:Lerp(shoe, skid):Lerp(crawl, low)
			local hit = workspace:Raycast(goal + up * 1.35, -up * 2.55, params)
			-- Reject steep surfaces and knee-high props as invalid IK support.
			if hit and (hit.Normal.Y <= .55 or hit.Position.Y - floor.Y > .82) then
				hit = nil
			end
			local normal = if hit then hit.Normal else up
			-- One surface-tagged footstep per plant. Observer solvers and
			-- special stances stay silent; this never touches gameplay state.
			local planted = t < stance and speed > 0.7 and skid < 0.1 and low < 0.5
			if emitSteps and sharedPhase == nil and planted and not contacts[side] and now - lastStep >= AudioMixer.StepInterval(speed) then
				lastStep = now
				local surface = AudioMixer.Surface(if hit then hit.Material.Name else "Default")
				GameAudio.Footstep(surface, speed, crouch > 0.5, if stepOrigin then stepOrigin() else nil)
			end
			contacts[side] = planted
			local target = (if hit then hit.Position else goal)
				+ up
					* (0.448 + flight * (if s == lead then 1.41 else 1.02) + lift * (1 - 0.87 * low) * (1 - skid) + 0.17 * low)
			local axis = target - origin
			local dir = if axis.Magnitude > 0.001 then axis.Unit else -up
			local l1, l2 = (b - a).Magnitude, (c - b).Magnitude
			local length = math.clamp(axis.Magnitude, 0.2, l1 + l2 - 0.001)
			local along = (l1 * l1 - l2 * l2 + length * length) / (2 * length)
			local pole = facing.LookVector * (1 - low) + facing.RightVector * s * (0.19 + 0.95 * low) - up * 0.19 * low
			pole = pole:Lerp(up + acrossSlide * s * (if s == lead then 0.38 else 0.92), skid * (1 - low))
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
				align(up, normal)
					* facing
					* CFrame.Angles(
						0.54 * skid + toe - 1.13 * low,
						-s * (0.09 + 0.32 * low),
						bank
					)
			)
		end
		return low
	end
	return { pose = pose, reset = reset, resetBody = resetBody, advance = advance, sync = sync, absorption = function()
		return compression
	end, mode = function()
		return localMode
	end }
end
-- MovementFX owns local contacts in both perspectives. Observers still
-- emit positional sound from their independent foot plants.
return { new = new, localFeet = new(true) }
