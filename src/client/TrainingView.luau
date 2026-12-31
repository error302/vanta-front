--!strict
local cfg = require(game:GetService("ReplicatedStorage"):WaitForChild("shared"):WaitForChild("MovementConfig"))
local gait = require(game.ReplicatedStorage.shared.ZeroMotion)
local spring = gait.spring
local EffectLevels = require(game.ReplicatedStorage.shared.EffectLevels)
local CameraPolicy = require(script.Parent.CameraPolicy)
local effects = require(script.Parent.MovementFX)
local drop = require(script.Parent.HarborDrop)
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local lighting = game:GetService("Lighting")
local userInput = game:GetService("UserInputService")
local storage = game:GetService("ReplicatedStorage")
local Inputs = require(script.Parent:WaitForChild("Inputs"))
local desk = require(script.Parent.ControlDesk)
local MouseLook = require(script.Parent.MouseLook)
local Pulse = require(script.Parent:WaitForChild("Pulse"))
local request = storage:WaitForChild("VF_Request") :: RemoteEvent
local response = storage:WaitForChild("VF_Response") :: RemoteEvent
response.OnClientEvent:Connect(Pulse.response)
require(script.Parent.DeathReview).start(storage:WaitForChild("VF_DeathReview") :: RemoteEvent, script)
require(script.Parent:WaitForChild("TrainingPose"))
local harbor = storage:GetAttribute("VFMap") == "DeadHarbor"
if harbor then
	require(script.Parent:WaitForChild("RelayDisplay"))
	task.spawn(function()
		if workspace:WaitForChild("VF_Practice", 30) then
			require(script.Parent:WaitForChild("TrialDisplay"))
		end
	end)
else
	require(script.Parent:WaitForChild("TrialDisplay"))
end
local first = false
task.spawn(function()
	require(script.Parent:WaitForChild(if harbor then "HarborStorm" else "HarborWeather"))()
end)
local side = 1
local body: Humanoid? = nil
local TPS_HIP_SHOULDER = 5.5
local TPS_ADS_SHOULDER = 3.15
local shoulder = TPS_HIP_SHOULDER
local viewTravel = 1
local shoulderBlend = 1
local changingView = false
local closingView = false
local runFov = 0
local sightBlend, verticalRate = 0, 0
local tactical = false
local padRun = false
local aimBlocked = false
local controls = require(script.Parent.ControlMath)
local stickSprintLimits: controls.StickSprintLimits = {
	enter = cfg.StickSprintEnter,
	release = cfg.StickSprintRelease,
	forwardEnter = cfg.StickForwardEnter,
	forwardRelease = cfg.StickForwardRelease,
}
-- Touch uses its measured drag, not the normalized Humanoid.MoveDirection.
-- Half-stick forward travel enters tactical sprint; a lower release gate
-- keeps the run stable as the thumb eases, without losing precise walking.
local touchForwardLimits: controls.StickSprintLimits = {
	enter = 0.50,
	release = 0.35,
	forwardEnter = cfg.StickForwardEnter,
	forwardRelease = cfg.StickForwardRelease,
}
local ticket, deadline = 0, 0
local previewLow: boolean? = nil
local actionPreview: string? = nil
local actionDeadline = 0
local function setActionPreview(nextAction: string?, duration: number?)
	actionPreview = nextAction
	actionDeadline = if nextAction then os.clock() + (duration or 0.28) else 0
end
local function previewMode(h: Humanoid)
	local mode = h:GetAttribute("VFMode") or "Idle"
	if h:GetAttribute("VFBlockedRise") then
		previewLow, actionPreview = nil, nil
		return mode
	end
	local now = os.clock()
	local ack = h:GetAttribute("VFStanceAck") == ticket
	if ack or now >= deadline then
		previewLow = nil
	end
	if actionPreview and (mode == actionPreview or now >= actionDeadline) then
		actionPreview = nil
	end
	local lowMode = controls.preview(mode, previewLow, deadline, now, ack)
	if previewLow ~= nil then
		return lowMode
	end
	local predicted = controls.previewAction(lowMode, actionPreview, actionDeadline, now)
	if predicted == "Slide" and h.FloorMaterial == Enum.Material.Air then
		local state = h:GetState()
		if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
			actionPreview = nil
			return "Airborne"
		end
	end
	-- Native movement starts before velocity and the server stance round-trip.
	-- Only predict ordinary travel, never overwrite an authoritative low pose.
	if predicted == "Idle" or predicted == "Walk" or predicted == "Sprint" or predicted == "Tactical" then
		if h.MoveDirection.Magnitude < 0.1 then
			return "Idle"
		end
		if not Inputs.isHeld("Aim") then
			return if tactical then "Tactical" elseif Inputs.isHeld("Sprint") or padRun then "Sprint" else "Walk"
		end
	end
	return predicted
end
-- Physics contact arrives ahead of replicated VFMode. Limit this correction
-- to presentation, leaving the input preview and server requests unchanged.
local function renderMode(h: Humanoid): string
	local state = h:GetState()
	return gait.presentation(
		previewMode(h),
		h.FloorMaterial ~= Enum.Material.Air,
		state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall,
		h.MoveDirection.Magnitude >= 0.1
	)
end
local lastLiveView: CFrame? = nil
local function apply(transition: boolean?)
	changingView = transition == true
	if not transition then
		closingView = false
		viewTravel = if first then 0 else 1
		shoulderBlend = viewTravel
		runFov = 0
		sightBlend, verticalRate = 0, 0
	end
	if
		transition
		and userInput.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and Inputs.enabled()
		and player:GetAttribute("VFMenuOpen") ~= true
	then
		MouseLook.beforeViewChange()
	end
	-- A requested perspective change must hand the camera back to the
	-- local humanoid if a scripted view survived deployment. Never claim it
	-- from menus, the controls overlay, spectators or respawn.
	local cam = workspace.CurrentCamera
	if cam and cam.CameraType == Enum.CameraType.Scriptable and body and body.Health > 0
		and body:GetAttribute("VFSpawnAt") and Inputs.enabled() and not desk.active()
		and not player:GetAttribute("VFOut") and not player:GetAttribute("VFMenuOpen") then
		cam.CameraSubject = body
		cam.CameraType = Enum.CameraType.Custom
	end
	player.CameraMode = if first then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	if first then
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
	else
		player.CameraMaxZoomDistance = shoulder
		player.CameraMinZoomDistance = shoulder
	end
	if Inputs.touch then
		Inputs.touch.update(first, side)
	end
	effects.reset()
end
player:GetAttributeChangedSignal("VFMenuPerspective"):Connect(function()
	local requested = player:GetAttribute("VFMenuPerspective") == "FPS" or player:GetAttribute("VFMenuPerspective") == "Fists"
	if player:GetAttribute("VFMenuOpen") then
		first = requested
		return
	end
	local transition = Inputs.enabled() and not player:GetAttribute("VFReducedMotion")
	closingView = transition and requested and not first
	first = requested and not closingView
	apply(transition)
end)
local openingView = true
local shownSpawn: number? = nil
player:GetAttributeChangedSignal("VFMenuOpen"):Connect(function()
	if not player:GetAttribute("VFMenuOpen") then
		first = player:GetAttribute("VFMenuPerspective") == "FPS" or player:GetAttribute("VFMenuPerspective") == "Fists"
		apply()
		-- Preserve the saved view until a fresh server spawn is replicated.
		openingView = false
		desk.reset()
	end
end)
local function spawnView(character: Model)
	local h = character:WaitForChild("Humanoid", 10)
	if h and h:IsA("Humanoid") and player.Character == character then
		body = h
		openingView = true
		aimBlocked = false
		first = player:GetAttribute("VFMenuPerspective") == "FPS" or player:GetAttribute("VFMenuPerspective") == "Fists"
		apply()
	end
end
player.CharacterAdded:Connect(spawnView)
player.CharacterRemoving:Connect(function(character)
	if body and body.Parent ~= character then
		return
	end
	previewLow = nil
	actionPreview = nil
	body = nil
	MouseLook.release()
end)
if player.Character then
	task.spawn(spawnView, player.Character)
end
local direction = Vector3.zero
local priorIntent = Vector3.zero
local evadeHeading = Vector3.zero
local latched = false
Inputs.changed:Connect(function(name: string, pressed: boolean)
	if (name == "Evade" or name == "Roll" or name == "Prone" or name == "Reload") and pressed then
		if (name == "Evade" or name == "Roll") and body then
			local desired = body.MoveDirection
			if desired.Magnitude > 0.12 and not latched then
				evadeHeading = desired.Unit
			elseif name == "Roll" and (body:GetAttribute("VFMode") or "Idle") == "Prone" then
				-- A roll from prone launches toward the camera unless a direction is held.
				local cam = workspace.CurrentCamera
				local look = if cam then cam.CFrame.LookVector * Vector3.new(1, 0, 1) else Vector3.zero
				if look.Magnitude > 0.01 then
					evadeHeading = look.Unit
				elseif body.RootPart then
					evadeHeading = body.RootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
				end
			end
		end
		if name == "Prone" and body then
			local mode = previewMode(body)
			setActionPreview(nil)
			ticket = ticket % 2147483647 + 1
			previewLow = nil
			if
				body.FloorMaterial ~= Enum.Material.Air
				and mode ~= "Dive"
				and mode ~= "Slide"
				and mode ~= "Roll"
				and mode ~= "Mantle"
				and mode ~= "Airborne"
			then
				previewLow = mode ~= "Prone"
				deadline = os.clock() + 1.8
			end
			request:FireServer(name, true, ticket)
		else
			if name ~= "Reload" then
				previewLow = nil
				if
					name == "Evade"
					and body
					and body.FloorMaterial ~= Enum.Material.Air
					and body.MoveDirection.Magnitude > 0.1
				then
					setActionPreview("Dive", 0.30)
				elseif name == "Roll" and body and body.FloorMaterial ~= Enum.Material.Air then
					setActionPreview("Roll", 0.28)
				end
			end
			request:FireServer(name, true)
		end
	elseif name == "Stow" and pressed and body then
		request:FireServer("Cycle")
	elseif name == "Swap" and pressed and body then
		request:FireServer("Swap")
	elseif pressed and body and (name == "EquipGun" or name == "EquipSecondary" or name == "EquipMelee") then
		request:FireServer("Equip", name:sub(6))
	elseif name == "Aim" then
		if pressed and actionPreview ~= "Slide" and actionPreview ~= "Crouch" then
			setActionPreview(nil)
		end
		if not pressed or not aimBlocked then
			request:FireServer(name, pressed)
		end
	elseif name == "SlideTap" then
		-- If position replication is late, keep the existing local pose
		-- through this tap only. Release and the server still own the exit.
		if actionPreview == "Slide" and body and body:GetAttribute("VFMode") == "Idle" then
			actionDeadline += cfg.SlideTime - 0.30
		end
		request:FireServer(name, true)
	elseif name == "Sprint" or name == "Crouch" then
		if pressed then
			previewLow = nil
			if name == "Crouch" and body and body.FloorMaterial ~= Enum.Material.Air then
				local live = body:GetAttribute("VFMode") or "Idle"
				if
					(live == "Sprint" or live == "Tactical" or tactical or actionPreview == "Sprint" or actionPreview == "Tactical")
					and body.MoveDirection.Magnitude > 0.1
					and not Inputs.isHeld("Aim")
					and live ~= "Prone" and live ~= "Dive" and live ~= "Roll" and live ~= "Mantle"
				then
					setActionPreview("Slide", 0.30)
				else
					setActionPreview("Crouch", 0.25)
				end
			elseif name == "Sprint" and body and body.MoveDirection.Magnitude > 0.1 and not Inputs.isHeld("Aim") then
				setActionPreview("Sprint", 0.20)
			end
		elseif
			(name == "Crouch" and (actionPreview == "Slide" or actionPreview == "Crouch"))
			or (name == "Sprint" and (actionPreview == "Sprint" or actionPreview == "Tactical"))
		then
			setActionPreview(nil)
		end
		request:FireServer(name, pressed)
	elseif pressed and name == "Pulse" and body then
		if body:GetAttribute("VFStowed") then
			request:FireServer("Gear", "Strike", workspace.CurrentCamera.CFrame.LookVector)
		elseif not openingView and shownSpawn == body:GetAttribute("VFSpawnAt") then
			Pulse.pulse(request)
		end
	elseif pressed and name == "View" then
		player:SetAttribute("VFMenuPerspective", if first or closingView then "TPS" else "FPS")
	elseif pressed and name == "Shoulder" and not first then
		side = -side
		apply(true)
	end
end)
-- Native controls supply a normalized direction, with brief momentum only while sliding.
local ledge = require(storage.shared:WaitForChild("MantleProbe"))
local paramsMantle = RaycastParams.new()
paramsMantle.RespectCanCollide = true
local runTime = 0
local probe, jumpUntil, blockJumpUntil = 0, 0, 0
local jumpHeld = false
-- Native jump stays mapped by Roblox on keyboard, controller and touch.
-- Only consume it when a nearby, climbable face is actually under the probe.
userInput.JumpRequest:Connect(function()
	if Inputs.enabled() and not desk.active() and not jumpHeld then
		jumpUntil = os.clock() + 0.12
	end
end)
local function setTac(on: boolean)
	if on ~= tactical then
		tactical = on
		if on and body and body.FloorMaterial ~= Enum.Material.Air and not Inputs.isHeld("Aim") then
			setActionPreview("Tactical", 0.22)
		elseif not on and actionPreview == "Tactical" then
			setActionPreview(nil)
		end
		request:FireServer("Tactical", on)
	end
end
local grace = 0
local activeBody: Humanoid? = nil
local finger: InputObject? = nil
local origin = Vector2.zero
local function clearStick()
	finger = nil
end
if Inputs.touch then
	userInput.TouchStarted:Connect(function(i)
		if finger or not Inputs.enabled() or desk.active() then
			return
		end
		local gui = player:FindFirstChildOfClass("PlayerGui")
		local touchGui = gui and gui:FindFirstChild("TouchGui")
		local frame = touchGui and touchGui:FindFirstChild("DynamicThumbstickFrame", true)
		if not gui or not frame or not frame:IsA("GuiObject") or not frame.Visible then
			return
		end
		local point = Vector2.new(i.Position.X, i.Position.Y)
		local offset = point - frame.AbsolutePosition
		if offset.X < 0 or offset.Y < 0 or offset.X > frame.AbsoluteSize.X or offset.Y > frame.AbsoluteSize.Y then
			return
		end
		for _, item in gui:GetGuiObjectsAtPosition(point.X, point.Y) do
			if not item:IsDescendantOf(frame) and (item:IsA("GuiButton") or item:IsA("TextBox")) then
				return
			end
		end
		finger = i
		origin = point
	end)
	userInput.TouchEnded:Connect(function(i)
		if i == finger then
			clearStick()
		end
	end)
	userInput.WindowFocusReleased:Connect(clearStick)
end
run:BindToRenderStep("VF_SlideSteer", Enum.RenderPriority.Input.Value + 1, function(dt)
	local h = body
	if h and desk.active() then
		h:Move(Vector3.zero, false)
		h.Jump = false
	end
	if activeBody ~= h or not h or desk.active() or not Inputs.enabled() or h.Health <= 0 then
		if activeBody ~= h then
			paramsMantle.FilterDescendantsInstances = if h and h.Parent then { h.Parent } else {}
		end
		activeBody = h
		probe, jumpUntil, blockJumpUntil = 0, 0, 0
		jumpHeld = false
		clearStick()
		grace = 0
		latched = false
		evadeHeading = Vector3.zero
		direction = Vector3.zero
		priorIntent = Vector3.zero
		runTime = 0
		padRun = false
		setTac(false)
		return
	end
	local desired = h.MoveDirection
	local touchStick = userInput.PreferredInput == Enum.PreferredInput.Touch
	local cam = workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector * Vector3.new(1, 0, 1) else Vector3.zero
	local stick = finger
	if touchStick and stick and cam and look.Magnitude > 0.01 then
		local delta = Vector2.new(stick.Position.X, stick.Position.Y) - origin
		local radius = math.clamp(cam.ViewportSize.Y * 0.145, 46, 76)
		if delta.Magnitude > radius then
			origin += delta.Unit * (delta.Magnitude - radius)
		end
		local forward = look.Unit
		local axis = forward:Cross(Vector3.yAxis) * delta.X - forward * delta.Y
		desired = if delta.Magnitude > 5 then axis.Unit * controls.travel(delta.Magnitude, radius) else Vector3.zero
	end
	local upright = h:GetAttribute("VFMode") ~= "Prone"
	-- Omnimovement: allow tactical sprint and slide chaining in any 360-degree heading
	-- (forward, lateral strafe, or backpedal). Auto-mantle still requires forward intent.
	local forwardInput = look.Magnitude > 0.01 and desired.Magnitude > 0.01 and desired.Unit:Dot(look.Unit) or 0
	local gamepadStick = userInput.PreferredInput == Enum.PreferredInput.Gamepad
	local stickForward = if gamepadStick and forwardInput > 0 then forwardInput else 0
	padRun = if gamepadStick
		then controls.stickSprint(padRun, desired.Magnitude, stickForward, stickSprintLimits)
		else false
	local strength = if tactical
		then (if gamepadStick and padRun then cfg.StickSprintRelease else 0.58)
		elseif padRun then cfg.StickSprintRelease
		elseif touchStick then 0.82
		else 0.72
	local touchForwardRun = touchStick and stick ~= nil
		and controls.stickSprint(tactical, desired.Magnitude, forwardInput, touchForwardLimits)
	if touchForwardRun then
		strength = touchForwardLimits.release
	end
	-- Manual sprint also works with a partially extended mobile stick.
	if Inputs.isHeld("Sprint") then
		strength = math.min(strength, 0.32)
	end
	local strong = upright
		and desired.Magnitude >= strength
		and not Inputs.isHeld("Aim")
		and (tactical or not Inputs.isHeld("Crouch"))
		and not h:GetAttribute("VFRefill")
	local wantsRun = controls.wantsRun(Inputs.isHeld("Sprint"), touchStick, padRun)
	if strong and wantsRun then
		grace = 0.14
	else
		grace = math.max(0, grace - dt)
	end
	local keep = upright
		and tactical
		and wantsRun
		and grace > 0
		and (desired.Magnitude > 0.12 or userInput.PreferredInput == Enum.PreferredInput.KeyboardAndMouse)
		and not Inputs.isHeld("Aim")
		and not h:GetAttribute("VFRefill")
	runTime = if strong and wantsRun then runTime + dt elseif keep then runTime else 0
	setTac(runTime >= cfg.TacticalDelay)

	local now = os.clock()
	local jumpDown = h.Jump
	local wantsClimb = (jumpDown and not jumpHeld) or now < jumpUntil
	jumpHeld = jumpDown
	-- A normal walk into a ledge can climb too. Do not require full stick deflection.
	local auto = upright and desired.Magnitude >= 0.45 and forwardInput > 0.64
	local state = h:GetAttribute("VFMode")
	local base = h.RootPart
	if
		(wantsClimb or (auto and now >= probe))
		and now >= blockJumpUntil
		and base
		and not base.Anchored
		and upright
		and state ~= "Dive" and state ~= "Roll" and state ~= "Slide"
		and not Inputs.isHeld("Crouch") and not Inputs.isHeld("Aim")
		and not h:GetAttribute("VFRefill") and not h:GetAttribute("VFMantle")
		and h.FloorMaterial ~= Enum.Material.Air
		and look.Magnitude > 0.01
	then
		probe = now + (if tactical then 0.04 else 0.075)
		local dir = if wantsClimb then look.Unit else desired.Unit
		local feet = base.Position - Vector3.yAxis * (h.HipHeight + base.Size.Y / 2)
		if ledge.find(workspace, feet, dir, paramsMantle) then
			jumpUntil = 0
			blockJumpUntil = now + 0.24
			request:FireServer("Mantle", dir)
		end
	end
	if now < blockJumpUntil or h:GetAttribute("VFMantle") then
		h.Jump = false
	end
	local oldIntent = priorIntent
	priorIntent = desired
	if state == "Dive" or state == "Roll" then
		if not latched and evadeHeading.Magnitude > 0.1 then
			direction = evadeHeading
		end
		latched = true
		if direction.Magnitude > 0.05 then
			local duration = if state == "Dive" then cfg.DiveTime else cfg.RollTime
			local elapsed = workspace:GetServerTimeNow() - (h:GetAttribute("VFEvade") or 0)
			local u = math.clamp((elapsed - duration + cfg.Recovery) / cfg.Recovery, 0, 1)
			h:Move(direction.Unit:Lerp(desired, u * u * (3 - 2 * u)), false)
		end
		return
	end
	if latched then
		latched = false
		direction = desired
		evadeHeading = Vector3.zero
	end
	-- One braking impulse on a hard change of input, never a velocity write.
	-- Leave upward motion, normal cornering and slide steering to the controller.
	local root = h.RootPart
	if root and strong and oldIntent.Magnitude > 0.65 and oldIntent:Dot(desired) < -0.4
		and h.FloorMaterial ~= Enum.Material.Air and h:GetState() == Enum.HumanoidStateType.Running
		and not h.Jump and not h:GetAttribute("VFMantle") and not Inputs.isHeld("Crouch")
		and actionPreview ~= "Slide" and not root.Anchored and root.AssemblyMass < math.huge
	then
		local heading = (desired * Vector3.new(1, 0, 1)).Unit
		local travel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local amount = controls.reverseBrake(
			state, oldIntent.Unit:Dot(heading), -travel:Dot(heading), travel.Magnitude, math.min(h.WalkSpeed, cfg.Tactical)
		)
		if amount > 0 then
			root:ApplyImpulse(heading * (amount * root.AssemblyMass))
		end
	end
	if
		previewMode(h) == "Slide"
		and Inputs.isHeld("Crouch")
		and direction.Magnitude > 0.01
		and not h.Jump
	then
		-- Rotate a bounded angle instead of normalizing through a reversal.
		if desired.Magnitude > 0.1 then
			local turn = math.atan2(direction:Cross(desired).Y, direction:Dot(desired))
			local limit = cfg.SlideTurn * math.min(dt, 0.1)
			direction = CFrame.Angles(0, math.clamp(turn, -limit, limit), 0):VectorToWorldSpace(direction.Unit)
		end
		h:Move(direction, false)
	elseif touchStick and state ~= "Airborne" and state ~= "Mantle" then
		-- Use full travel for the latched forward sprint, but keep the raw drag
		-- above for release/aim/stance decisions. Earlier partial travel is walk.
		local intent = desired
		if touchForwardRun and tactical and desired.Magnitude > 0.01
			and (state == "Idle" or state == "Walk" or state == "Sprint" or state == "Tactical")
			and not Inputs.isHeld("Crouch") and not Inputs.isHeld("Aim")
		then
			intent = desired.Unit
		end
		local x, z = controls.stick(direction.X, direction.Z, intent.X, intent.Z, dt)
		direction = Vector3.new(x, 0, z)
		h:Move(direction, false)
	elseif state == "Airborne" or (
		userInput.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse
		and (state == "Tactical" or state == "Sprint" or state == "Walk" or state == "Crouch")
	) then
		local rate = if state == "Airborne" then cfg.AirSteer elseif desired.Magnitude < 0.1 then cfg.Brake else cfg.Turn
		direction = direction:Lerp(desired, 1 - math.exp(-dt * rate))
		if direction.Magnitude < 0.015 then
			direction = Vector3.zero
		end
		h:Move(direction, false)
	elseif userInput.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and (state == "Walk" or state == "Idle" or state == "Sprint" or state == "Tactical"
			or state == "Focus" or state == "Crouch" or state == "Prone")
		and not h.Jump and not h:GetAttribute("VFMantle") and h.FloorMaterial ~= Enum.Material.Air
	then
		local x, z = controls.keyboardTurn(direction.X, direction.Z, desired.X, desired.Z, dt)
		direction = Vector3.new(x, 0, z)
		if (direction - desired).Magnitude > 0.001 then
			h:Move(direction, false)
		end
	else
		direction = desired
	end
end)
local feet = require(script.Parent.Footwork).localFeet
require(script.Parent.ZeroObservers)
local adsDof = lighting:FindFirstChild("VF_AdsDepthOfField") :: DepthOfFieldEffect?
if not adsDof or not adsDof:IsA("DepthOfFieldEffect") then
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "VF_AdsDepthOfField"
	dof.Enabled = false
	dof.FocusDistance = 28
	dof.InFocusRadius = 22
	dof.NearIntensity = 0
	dof.FarIntensity = 0
	dof.Parent = lighting
	adsDof = dof
end
local cameraDepth, entryDepth = 3.22, 0
local lastRoot = CFrame.identity
local lastFirst: boolean? = nil
local params = RaycastParams.new()
params.RespectCanCollide = true
local previousDrop = 0
local stanceOwner: Humanoid? = nil
local hidden = false
local function focusActive(h: Humanoid, mode: string): boolean
	return Inputs.isHeld("Aim")
		and controls.canFocus(
			mode,
			h:GetAttribute("VFStowed") == true,
			h:GetAttribute("VFRefill") ~= nil,
			h:GetAttribute("VFMantle") ~= nil
		)
end
run:BindToRenderStep("VF_TrainingView", Enum.RenderPriority.Camera.Value - 1, function(dt)
	local cam = workspace.CurrentCamera
	drop.restore(cam)
	local h = body
	local visible = h ~= nil and h.Health > 0 and h.RootPart ~= nil
		and h:GetAttribute("VFSpawnAt") ~= nil and not player:GetAttribute("VFMenuOpen")
	Pulse.gui.Enabled = visible
	if Inputs.touch then
		Inputs.touch.screen.Enabled = visible
			and (desk.editing() or (userInput.PreferredInput == Enum.PreferredInput.Touch and not desk.active()))
	end
	if not visible then
		if hidden then
			return
		end
		hidden = true
		if stanceOwner then
			Pulse.clearShot()
			params.FilterDescendantsInstances = {}
			stanceOwner.CameraOffset = Vector3.zero
			stanceOwner = nil
			previewLow, actionPreview = nil, nil
			verticalRate, previousDrop, entryDepth = 0, 0, 0
			lastFirst = nil
		end
		feet.resetBody()
		Pulse.hideHands()
		Pulse.suit.Parent = nil
		Pulse.model.Parent = nil
		if adsDof then
			adsDof.FarIntensity = 0
			adsDof.Enabled = false
		end
		return
	end
	hidden = false
	if not cam or not h then
		return
	end
	-- Deployment can leave a Scriptable camera behind after the original
	-- perspective callback. Reclaim it before native camera update, but
	-- never while an overlay or spectating owns the camera.
	if cam.CameraType == Enum.CameraType.Scriptable and Inputs.enabled() and not desk.active()
		and not player:GetAttribute("VFOut") and not player:GetAttribute("VFMenuOpen") then
		cam.CameraSubject = h
		cam.CameraType = Enum.CameraType.Custom
	end
	-- Keep the native camera's collision and rotation controls throughout a
	-- short shoulder transition. Keep the close end clear of the helmet.
	if not first then
		viewTravel = CameraPolicy.ViewStep(viewTravel, closingView, dt)
		shoulderBlend = CameraPolicy.Shoulder(viewTravel, shoulder, shoulder)
		if closingView and viewTravel == 0 then
			closingView = false
			first = true
			apply(true)
		end
	end
	if stanceOwner ~= h then
		feet.resetBody()
		stanceOwner = h
		-- Floor and shoulder casts share this character filter until respawn.
		params.FilterDescendantsInstances = if h.Parent then { h.Parent } else {}
		verticalRate, previousDrop, entryDepth = 0, 0, 0
		lastFirst = nil
	end
	local mode = renderMode(h)
	effects.before(cam)
	desk.start(cam, focusActive(h, mode))
	local diveTime = if mode == "Dive" and h:GetAttribute("VFMode") == "Dive"
		then (workspace:GetServerTimeNow() - (h:GetAttribute("VFEvade") or 0)) / cfg.DiveTime
		else nil
	local depth, impact = feet.advance(
		mode,
		dt,
		if h.RootPart then h.RootPart.AssemblyLinearVelocity.Y else 0,
		diveTime,
		h:GetAttribute("VFStayLow") == true
	)
	local low = if mode == "Slide" then 1.35 - shoulderBlend * 0.39 elseif mode == "Crouch" then 1 else 0
	if mode == "Roll" then
		local t = math.clamp((workspace:GetServerTimeNow() - (h:GetAttribute("VFEvade") or 0)) / cfg.RollTime, 0, 1)
		local amp = if player:GetAttribute("VFReducedMotion") then 0 else 0.72
		low = math.sin(math.pi * t) ^ 2 * amp * (if first then 0.65 else 1)
	end
	if mode == "Slide" or mode == "Crouch" then
		entryDepth = low
	elseif mode ~= "Prone" or depth >= 1 then
		entryDepth = 0
	end
	if mode == "Prone" then
		low = entryDepth
	end
	if mode == "Dive" or mode == "Prone" or depth == 0 then
		cameraDepth = if mode == "Dive" and not h:GetAttribute("VFStayLow")
			then (if player:GetAttribute("VFReducedMotion") then 0 elseif first then 1.05 else 1.65)
			else 3.22
	end
	low += (cameraDepth - low) * depth * depth * (3 - 2 * depth)
	local stowed = h:GetAttribute("VFStowed") == true
	local blocked = stowed or mode == "Mantle" or h:GetAttribute("VFMantle") ~= nil
	if controls.resumeAim(aimBlocked, blocked, Inputs.isHeld("Aim")) then
		request:FireServer("Aim", true)
	end
	aimBlocked = blocked
	if Inputs.touch and Inputs.touch.screen.Enabled then
		Inputs.touch.Pulse.Visible = not stowed or h:GetAttribute("VFFrag") ~= nil
		Inputs.touch.LeftFire.Visible = false
		Inputs.touch.Aim.Visible = not stowed
		Inputs.touch.motion(mode, tactical, Inputs.isHeld("Sprint"), h:GetAttribute("VFStayLow") == true,
			h.MoveDirection.Magnitude > 0.12, Inputs.isHeld("Aim"), desk.editing(),
			h:GetAttribute("VFRefill") == nil and (h:GetAttribute("VFCharge") or 0) < (h:GetAttribute("VFCapacity") or 24))
	end
	local focus = focusActive(h, mode)
	local reduced = player:GetAttribute("VFReducedMotion") == true or game.GuiService.ReducedMotionEnabled
	if not reduced then
		local gain = math.clamp((player:GetAttribute("VFCameraMotion") or 100) / 100, 0, 1)
		low += impact * (if first then 0.46 else 0.34) * gain
			* EffectLevels.Shake(player:GetAttribute("VFReduceShake")) * (1 - 0.8 * sightBlend)
	end
	local restingFov = player:GetAttribute("VFFieldView") or cfg.FirstFov
	local framing = CameraPolicy.HipDistance(restingFov - 4, cam.ViewportSize.X, cam.ViewportSize.Y)
	local aim = Pulse.aimBlend(focus, dt)
	sightBlend = aim
	if not first then
		-- Distance, lens and prop settle together, including a quick release.
		shoulder = framing + (TPS_ADS_SHOULDER - framing) * aim
		if math.abs(shoulder - player.CameraMaxZoomDistance) > 0.001 then
			player.CameraMaxZoomDistance = shoulder
			player.CameraMinZoomDistance = shoulder
		end
	else
		shoulder = framing
	end
	local base = restingFov - 4 * shoulderBlend
	local boost = if reduced then 0
		elseif mode == "Tactical" then cfg.TacticalFov
		elseif mode == "Slide" or mode == "Dive" then cfg.SprintFov + 3
		elseif mode == "Sprint" then cfg.SprintFov
		else 0
	local fovBlend = 1 - math.exp(-dt * 18)
	runFov += (boost - runFov) * fovBlend
	local desiredFov = base + runFov * 0.48 * (1 - aim) - (22 - 8 * shoulderBlend) * aim
	cam.FieldOfView = CameraPolicy.Lens(desiredFov, cam.ViewportSize.X, cam.ViewportSize.Y)
	if adsDof then
		-- DepthOfField is expensive on mobile TBDR GPUs and blurs distant targets.
		local allowDof = aim > 0
			and not reduced
			and not userInput.TouchEnabled
			and player:GetAttribute("VFGraphicsPreset") == "High"
		local intensity = if allowDof then 0.24 * aim else 0
		if adsDof.FarIntensity ~= intensity then
			adsDof.FarIntensity = intensity
		end
		adsDof.Enabled = intensity >= 0.005
	end
	local offset = Vector3.new(side * (1.72 - 0.47 * aim) * shoulderBlend, -(0.1 + 0.22 * (1 - aim) * (1 - depth)) * shoulderBlend - low, 0)
	-- Third-person offset stays on the chosen screen side even when running in reverse.
	local root = h.RootPart
	-- Project the camera's right vector instead of its look vector. The look
	-- projection collapses when aiming near straight up or down and makes the
	-- shoulder offset swing between frames.
	local right = cam.CFrame.RightVector * Vector3.new(1, 0, 1)
	if root and not first and right.Magnitude > 0.01 then
		right = right.Unit
		offset = root.CFrame:VectorToObjectSpace(right * offset.X + Vector3.yAxis * offset.Y)
	end
	-- Smooth in standing space. A replicated hip change already moves the
	-- physical root, so apply its compensation outside the camera spring.
	local standHip = h:GetAttribute("VFStandHip")
	local dropY = if standHip then standHip - h.HipHeight else 0
	if standHip and root and h.Parent and h.FloorMaterial ~= Enum.Material.Air then
		local floor = workspace:Raycast(root.Position, -Vector3.yAxis * (h.HipHeight + root.Size.Y/2 + 0.7), params)
		if floor and floor.Normal.Y > 0.95 then
			dropY = standHip + root.Size.Y / 2 - floor.Distance
		end
	end
	local previous = if root
		then root.CFrame:VectorToObjectSpace(lastRoot:VectorToWorldSpace(h.CameraOffset))
		else h.CameraOffset
	if root then
		lastRoot = root.CFrame.Rotation
	end
	local cameraRate = if mode == "Slide" or mode == "Crouch"
		then 15
		elseif mode == "Dive" or mode == "Roll" then 26
		else 17
	-- The shoulder already follows the zoom curve during a view change.
	-- Keep vertical velocity when standing up mid-slide or changing direction.
	local nextOffset = if changingView or (lastFirst ~= nil and lastFirst ~= first)
		then offset
		else previous:Lerp(offset, if reduced then 1 else 1 - math.exp(-cameraRate * dt))
	if reduced or lastFirst == nil then
		verticalRate = 0
	else
		local rate = if mode == "Slide" then 34 elseif mode == "Dive" or mode == "Roll" then 44 else 30
		local y, dy = spring(previous.Y - previousDrop, verticalRate, offset.Y, dt, rate)
		verticalRate = dy
		nextOffset = Vector3.new(nextOffset.X, y, nextOffset.Z)
	end
	lastFirst = first
	previousDrop = dropY
	nextOffset += Vector3.yAxis * dropY
	-- Only the shoulder offset needs wall clearance. Casting the full offset
	-- let the vertical stance drop hit the floor and shortened it, so crouch
	-- and prone never reached their camera depth and popped near walls.
	local horizontal = if first then Vector3.zero else nextOffset * Vector3.new(1, 0, 1)
	if root and h.Parent and horizontal.Magnitude > 0.05 then
		local world = root.CFrame:VectorToWorldSpace(horizontal)
		local wall = workspace:Raycast(root.Position + Vector3.yAxis * (1.5 + nextOffset.Y), world, params)
		if wall then
			local x, y, z = controls.clearance(horizontal.X, horizontal.Z, nextOffset.Y, wall.Distance)
			nextOffset = Vector3.new(x, y, z)
		end
	end
	h.CameraOffset = nextOffset
end)
run:BindToRenderStep("VF_TrainingPulse", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	local h = body
	if player:GetAttribute("VFMenuOpen") then
		MouseLook.release()
		return
	end
	if cam and player:GetAttribute("VFOut") then
		MouseLook.release()
		openingView = true
		Pulse.model.Parent = nil
		for _, ally in game.Players:GetPlayers() do
			if
				ally ~= player
				and ally:GetAttribute("VFTeam") == player:GetAttribute("VFTeam")
				and not ally:GetAttribute("VFOut")
			then
				local live = ally.Character and ally.Character:FindFirstChildOfClass("Humanoid")
				if live and live.Health > 0 then
					cam.CameraSubject = live
					cam.CameraType = Enum.CameraType.Custom
					return
				end
			end
		end
		if lastLiveView then
			cam.CFrame = lastLiveView
		end
		return
	end
	-- CharacterAdded precedes server placement. Keep the previous view through
	-- that gap instead of showing the underside of the temporary spawn point.
	if cam and h and h.Health > 0 and h.RootPart and h:GetAttribute("VFSpawnAt") ~= nil then
		-- The lobby may have taken the camera before a native subject existed.
		local stamp = h:GetAttribute("VFSpawnAt")
		local newSpawn = stamp ~= nil and shownSpawn ~= stamp
		if (openingView or newSpawn) and h.RootPart then
			shownSpawn = stamp
			openingView = false
			desk.reset()
			effects.reset()
			local root = h.RootPart
			local look = (h:GetAttribute("VFSpawnLook") or root.CFrame.LookVector) * Vector3.new(1, 0, 1)
			if look.Magnitude < 0.01 then
				look = Vector3.new(0, 0, -1)
			end
			look = look.Unit
			local head = root.Position + Vector3.yAxis * 1.5
			local target = head + (if first then Vector3.zero else look:Cross(Vector3.yAxis) * (side * 1.65))
			cam.CameraSubject = h
			cam.Focus = CFrame.new(head)
			cam.CFrame = if first
				then CFrame.lookAt(head, head + look)
				else CFrame.lookAt(target - look * shoulder + Vector3.yAxis * 0.18, target)
			cam.CameraType = Enum.CameraType.Custom
		end
		local mode = renderMode(h)
		local focus = focusActive(h, mode)
		-- Only scale input from this native camera update.
		desk.finish(cam, focus)
		local livePlay = CameraPolicy.CanLockDesktop(
			Inputs.enabled(),
			desk.active(),
			userInput.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		)
		MouseLook.update(cam, h, not first and livePlay, Inputs.enabled() and not desk.active(), first)
		-- Native occlusion can push a shoulder camera into the helmet and
		-- ignore CameraOffset. Keep the close view until it clears again.
		local compressed = not first and not changingView and h.RootPart
			and (cam.CFrame.Position - (h.RootPart.Position + Vector3.yAxis * 1.5)).Magnitude < 0.9
		local showHands = first or compressed == true
		if compressed and cam.CameraType == Enum.CameraType.Custom then
			cam.CFrame += Vector3.yAxis * math.min(0, h.CameraOffset.Y + 0.1)
		end
		if changingView and cam.CameraType == Enum.CameraType.Custom then
			local arm = cam.CFrame.Position - cam.Focus.Position
			local _, distance = CameraPolicy.Shoulder(viewTravel, shoulder, arm.Magnitude)
			if arm.Magnitude > distance then
				cam.CFrame += arm.Unit * (distance - arm.Magnitude)
			end
			-- Keep the close view until the helmet clears the camera.
			showHands = first or distance < 2.55
			changingView = not first and (closingView or viewTravel < 1)
		end
		if livePlay then
			userInput.MouseBehavior = Enum.MouseBehavior.LockCenter
			userInput.MouseIconEnabled = false
		end
		local blocked = h:GetAttribute("VFStowed") == true or mode == "Mantle" or h:GetAttribute("VFMantle") ~= nil
		Pulse.camera(cam, dt, blocked)
		local quiet = desk.active() or player:GetAttribute("VFReducedMotion") == true or game.GuiService.ReducedMotionEnabled
		effects.after(cam, h, first, dt, quiet, mode, sightBlend)
		if cam.CameraType == Enum.CameraType.Custom then
			lastLiveView = cam.CFrame
		end
		if Inputs.isHeld("Pulse") and not h:GetAttribute("VFStowed") then
			Pulse.pulse(request)
		end
		Pulse.render(cam, h, showHands, side, mode, focus, dt)
		if harbor and drop.step(cam, h, newSpawn, focus or Inputs.isHeld("Pulse") or desk.active()) and showHands then
			Pulse.hideHands()
			Pulse.model.Parent = nil
		end
	else
		MouseLook.release()
		if cam and lastLiveView and cam.CameraType == Enum.CameraType.Custom then
			-- Hold the last live view while the native character is being replaced.
			cam.CFrame = lastLiveView
		end
	end
end)
return true
