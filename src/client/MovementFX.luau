--!strict
-- Remove only our own last local transform before native camera input runs.
local clips = require(game.ReplicatedStorage.shared.ZeroMotion)
local EffectLevels = require(game.ReplicatedStorage.shared.EffectLevels)
local audio = require(script.Parent.GameAudio)
local mixer = require(game.ReplicatedStorage.shared.AudioMixer)
local feet = require(script.Parent.Footwork).localFeet
local input = game:GetService("UserInputService")
local player = game.Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "VF_StudioMotion"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.Visible = false
label.Position = UDim2.fromOffset(8, 8)
label.Size = UDim2.fromOffset(207, 60)
label.Font = Enum.Font.Code
label.BackgroundColor3 = Color3.fromHex("101827")
label.BackgroundTransparency = 0.16
label.TextColor3 = Color3.fromHex("FFE09B")
label.TextSize = 12
label.TextXAlignment = Enum.TextXAlignment.Left
label.BorderSizePixel = 0
label.Parent = gui
input.InputBegan:Connect(function(i, used)
	if not used and i.KeyCode == Enum.KeyCode.F6 then
		label.Visible = not label.Visible
	end
end)
local phase, bank, bob, bankV, bobV = 0, 0, 0, 0, 0
local offset = CFrame.identity
local applied = false
local presented: CFrame? = nil
-- Undo only our own last local transform. Small native changes (mouse look,
-- camera bob, shoulder drift) still sit inside the undo tolerance, so the
-- offset cannot accumulate into permanent roll or a lower eye line. A large
-- jump (spawn, view change, respawn placement) skips the undo for that frame
-- and starts clean on the next one.
local function before(cam: Camera)
	if applied and presented then
		local current = cam.CFrame
		local moved = (current.Position - presented.Position).Magnitude
		local turned = math.max(
			(current.LookVector - presented.LookVector).Magnitude,
			(current.UpVector - presented.UpVector).Magnitude
		)
		if moved < 0.6 and turned < 0.45 then
			cam.CFrame = current * offset:Inverse()
		end
	end
	applied = false
	presented = nil
end
local spring = clips.spring
local elapsed = 0
local old = Vector3.zero
local floorY: number? = nil
local stepOffset = 0
local airTime, fallSpeed = 0, 0
local punch, punchV = 0, 0
local previousBody: Humanoid? = nil
local nextContact = 0
local shift, shiftRate = 0, 0
local carriedVelocity = Vector3.zero
local surge = 0
local previousMode, nextGear = "", 0
local lastTravel = Vector3.zero
local lastPosition: Vector3? = nil
local function reset()
	carriedVelocity, surge = Vector3.zero, 0
	lastPosition = nil
	applied = false
	presented = nil
	offset = CFrame.identity
	phase, bank, bob, bankV, bobV = 0, 0, 0, 0, 0
	airTime, fallSpeed = 0, 0
	punch, punchV = 0, 0
	shift, shiftRate = 0, 0
	floorY = nil
	stepOffset = 0
	previousMode, nextGear = "", 0
	lastTravel = Vector3.zero
end
local function after(cam: Camera, h: Humanoid, first: boolean, dt: number, quiet: boolean, mode: string, aim: number)
	if previousBody ~= h then
		carriedVelocity, surge = Vector3.zero, 0
		lastPosition = nil
		previousBody = h
		lastTravel = Vector3.zero
		phase, nextContact, stepOffset = 0, 0, 0
		shift, shiftRate = 0, 0
		airTime, fallSpeed = 0, 0
		punch, punchV = 0, 0
		bank, bankV, bob, bobV = 0, 0, 0, 0
		floorY = nil
		applied = false
		presented = nil
		offset = CFrame.identity
	end
	local root = h.RootPart
	if not root then
		return
	end
	if mode ~= previousMode then
		previousMode = mode
		if mode == "Slide" then
			audio.Play("SlideStart")
		elseif mode == "Sprint" then
			-- FEEL-PASS-34: one short push-in cue when a sprint starts.
			audio.Play("SprintStart")
		elseif mode == "Tactical" and os.clock() >= nextGear then
			nextGear = os.clock() + 0.65
			audio.Play("GearLift")
		end
	end
	local vel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local speed = vel.Magnitude
	local walking = mode == "Walk" or mode == "Tactical" or mode == "Sprint" or mode == "Crouch" or mode == "Focus"
	local ground = h.FloorMaterial ~= Enum.Material.Air
	-- Mirror the body's transfer of weight in the hands. Use world velocity so
	-- a mouse turn at constant speed cannot create a false braking impulse.
	if quiet or not ground or dt > 0.12 or (not walking and mode ~= "Idle") then
		carriedVelocity, surge = vel, 0
	else
		carriedVelocity = carriedVelocity:Lerp(vel, 1 - math.exp(-10 * dt))
		local change = (vel - carriedVelocity):Dot(cam.CFrame.LookVector)
		surge += (math.clamp(change / 20, -1, 1) - surge) * (1 - math.exp(-24 * dt))
	end
	-- Landing weight: only a real fall counts, so stair steps and floor flicker stay quiet.
	if ground then
		if airTime > 0.08 and fallSpeed < -10 then
			-- Footwork drives the camera and body from a single contact.
			-- FEEL-PASS-34: landing cue, louder for a faster fall.
			audio.Play("LandThud", { volume = math.clamp((-fallSpeed - 6) / 22, 0.35, 1) })
		end
		airTime, fallSpeed = 0, 0
	else
		if airTime == 0 and root.AssemblyLinearVelocity.Y > 12 then
			-- FEEL-PASS-34: takeoff cue only for a real jump, not a small ledge drop.
			audio.Play("JumpTakeoff")
		end
		airTime += dt
		fallSpeed = math.min(fallSpeed, root.AssemblyLinearVelocity.Y)
	end
	local step = if walking and ground then math.min(speed / 26, 1) else 0
	-- Crawling still drives the alternating knees and shoulders. It must
	-- never generate upright footstep sounds, camera bob or a running bank.
	-- A key-up predicts Idle a frame before the root can finish braking.
	-- Finish that last part of the stride silently instead of dragging the shoe.
	local braking = mode == "Idle" and lastPosition ~= nil and speed >= 0.7
	-- Keep stepping during an unconfirmed evade. The camera and hands can
	-- anticipate the input, but the legs still support a moving body.
	local support = mode
	if mode == "Dive" or mode == "Roll" then
		local live = h:GetAttribute("VFMode")
		if live and live ~= mode then
			support = live
		end
	end
	local stride = (walking or mode == "Prone" or braking or support ~= mode) and ground
	local position = root.Position * Vector3.new(1, 0, 1)
	local distance = if lastPosition then (position - lastPosition).Magnitude else nil
	lastPosition = if stride then position else nil
	local nextPhase, contact = clips.advance(phase, if stride then speed else 0, dt, distance)
	phase = nextPhase
	feet.sync(phase, support)
	if walking and contact and os.clock() >= nextContact then
		-- Subtract half a frame of quantization from the next deadline so
		-- near-180 ms alternating contacts don't routinely lose one foot.
		nextContact = os.clock() + mixer.StepInterval(speed) - math.min(dt / 2, 0.025)
		audio.Footstep(mixer.Surface(h.FloorMaterial.Name), speed, mode == "Crouch")
	end
	local bobTarget = 0
	if first and step > 0 and not quiet then
		local running = clips.sprint(speed)
		local crouched = mode == "Crouch"
		local pelvis = clips.body(phase, running, if crouched then 1 else 0)
		bobTarget = pelvis + (if crouched then 0.268 else 0.072 + 0.068 * running)
	end
	local lateral = math.clamp(vel:Dot(cam.CFrame.RightVector) / 28, -1, 1)
	local travel = if ground and speed > 5 and (walking or mode == "Slide") then vel.Unit else Vector3.zero
	local turn = clips.corner(lastTravel:Cross(travel).Y, lastTravel:Dot(travel), speed, dt)
	lastTravel = travel
	local lean = if mode == "Dive"
		then 0.14
		elseif mode == "Slide" then 0.115
		elseif mode == "Tactical" then 0.048
		elseif walking then 0.032
		else 0
	local amount = (player:GetAttribute("VFCameraMotion") or 100) / 100
	-- FEEL-PASS-33: Reduce camera shake scales only the landing weight and the
	-- short fire punch. Head bob and lean stay under Camera motion.
	local shake = EffectLevels.Shake(player:GetAttribute("VFReduceShake"))
	local groundY = root.Position.Y - h.HipHeight
	local rise = if floorY then groundY - floorY else 0
	floorY = if ground and walking then groundY else nil
	if floorY and math.abs(rise) < 1.1 then
		stepOffset = math.clamp(stepOffset - rise, -0.65, 0.65) * math.exp(-dt * 13)
	else
		stepOffset = 0
	end
	if quiet or amount == 0 then
		bank, bob, bankV, bobV = 0, 0, 0, 0
		shift, shiftRate = 0, 0
		punch, punchV = 0, 0
	else
		-- Follow actual side travel. Keep the spring on the visible arms,
		-- never on keyboard input, the camera heading or the character root.
		local goal = if ground and walking then lateral * amount else 0
		shift, shiftRate = spring(shift, shiftRate, goal, dt, 23)
		bank, bankV = spring(bank, bankV, (0.024 * turn - lean * lateral) * amount, dt, 24)
		bob, bobV = spring(bob, bobV, if first then 1.35 * amount * bobTarget * step else 0, dt, 26)
		-- The fire punch is a tiny pitch and roll that returns to zero in about
		-- a tenth of a second. before() undoes it each frame, so aim never drifts.
		punch, punchV = spring(punch, punchV, 0, dt, 30)
		-- Keep the spring running beneath ADS so releasing aim doesn't
		-- restart the stride or snap a sideways bank back to level.
		local free = 1 - aim
		local punchScale = punch * shake * (1 - aim * 0.65)
		offset = CFrame.new(0, bob * free, 0)
			* CFrame.Angles(punchScale, 0, bank * free + punchScale * 0.35)
		if first then
			offset += cam.CFrame:VectorToObjectSpace(Vector3.yAxis * stepOffset * amount * free)
		end
		cam.CFrame = cam.CFrame * offset
		applied = true
		presented = cam.CFrame
	end
	elapsed += dt
	if elapsed >= 0.1 then
		if label.Visible then
			label.Text = string.format(
				"  %s  /  %s\n  %4.1f studs/s   a %4.1f\n  cap %4.1f   bank %+.1f deg",
				mode,
				if ground then "GROUND" else "AIR",
				speed,
				(vel - old).Magnitude / elapsed,
				h.WalkSpeed,
				math.deg(bank)
			)
		end
		old = vel
		elapsed = 0
	end
end
return {
	-- Adds recoil velocity in radians per second. MovementFX applies the level.
	punch = function(strength: number)
		punchV += 1.25 * strength
	end,
	weightShift = function()
		return shift, math.min(math.abs(shiftRate) / 16, 1), feet.absorption(), surge
	end,
	phase = function()
		return phase * 2 * math.pi
	end,
	before = before,
	after = after,
	reset = reset,
}
