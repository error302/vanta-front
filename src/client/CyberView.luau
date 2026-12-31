--!strict
-- DEV_ONLY client presentation. The native character remains the sole physics rig.
local Footwork = require(script.Parent.Footwork)
local weapons = require(game.ReplicatedStorage.shared.TrialArsenal)
local feel = require(game.ReplicatedStorage.shared.WeaponFeel)
local cfg = require(game:GetService("ReplicatedStorage"):WaitForChild("shared"):WaitForChild("MovementConfig"))
local rig = require(script.Parent.CyberRig)
local controls = require(script.Parent.ControlMath)
local shell = require(script.Parent.ZeroShell)
local melee = require(script.Parent.MeleeProp)
local harborKit = require(script.Parent.HarborKit)
local roster = require(game.ReplicatedStorage.shared.MenuData)
local players = game:GetService("Players")
local folder: Instance? = game.ReplicatedStorage:WaitForChild("VF_Cyber", 3)
local function resolve(): Instance?
	if not folder then
		folder = game.ReplicatedStorage:FindFirstChild("VF_Cyber")
	end
	return folder
end
local flip = CFrame.Angles(0, math.pi, 0)
local v = Vector3.new
local surfaceFinish = require(script.Parent.SurfaceFinish)
local function tone(mesh: MeshPart)
	surfaceFinish(mesh, resolve())
end
-- Shoulder loading follows the planted shoe, even on a strafe. Build every
-- rotation around the bind joint so the existing arm solver retains both grips.
local function shoulder(frames: { [string]: CFrame }, load: number, focus: number, kick: number, pitch: number)
	local back = frames.UpperTorso
	local waist, neck = v(0, 3.09, 0), v(0, 4.81, 0)
	local brace = CFrame.Angles(0.041 * kick - 0.046 * focus, 0.019 * kick, 0.048 * load - 0.032 * focus)
	local chest = back * CFrame.new(waist) * brace * CFrame.new(-waist)
	local shift = chest * back:Inverse()
	for _, key in { "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand" } do
		frames[key] = shift * frames[key]
	end
	frames.UpperTorso = chest
	frames.Head = chest
		* CFrame.new(neck)
		* CFrame.Angles(0.58 * pitch - 0.026 * kick, 0, -0.039 * load - 0.12 * focus)
		* CFrame.new(-neck)
		* back:Inverse()
		* frames.Head
end
type HandProp = typeof(melee.create())
local function create(feet: typeof(Footwork.localFeet), observer: boolean)
	local frames: { [string]: CFrame } = {}
	local drivers: { [string]: BasePart } = {}
	local skins: { [string]: BasePart } = {}
	local parts: { BasePart } = {}
	local centers: { CFrame } = {}
	local bones: { string } = {}
	local poses: { CFrame } = {}
	local last: Model? = nil
	local handProp: HandProp? = nil
	local suit = Instance.new("Model")
	suit.Name = "VF_CyberZero"
	local sourceFolder = resolve()
	local body = sourceFolder and sourceFolder:FindFirstChild("CyberZero")
	local art = sourceFolder and sourceFolder:FindFirstChild("CyberArc")
	local arc = art and art:FindFirstChild("ARC7", true)
	local pelvis = body and body:FindFirstChild("LowerTorso", true)
	if body and pelvis and pelvis:IsA("BasePart") then
		for _, p in body:GetDescendants() do
			if p:IsA("MeshPart") and p.Name ~= "Head" then
				local copy = p:Clone()
				tone(copy)
				copy.Anchored = true
				copy.CanCollide = false
				copy.CanTouch = false
				copy.CanQuery = false
				copy.Parent = suit
				skins[p.Name] = copy
				table.insert(parts, copy)
				table.insert(bones, p.Name)
				table.insert(
					centers,
					CFrame.new(v(0, 2.927, -0.0169) + flip:VectorToWorldSpace(p.Position - pelvis.Position)) * flip
				)
			end
		end
	end
	-- Everything after the shared body belongs to the operator. Keep the model
	-- and its external weapon reference stable when changing kits in the lobby.
	local bodyCount = #parts
	local operator = ""
	local lastRequest: string? = nil
	local actor: Player? = nil
	local function dress()
		-- Resolve the replicated selection only on a change. Ownership stays on the server.
		local requested = actor and actor:GetAttribute("VFOperator")
		local key = if type(requested) == "string" then requested else "op_zero"
		if key == lastRequest or bodyCount == 0 then
			return
		end
		lastRequest = key
		local id = if roster.Operator(key) then key else "op_zero"
		if operator == id then
			return
		end
		for i = #parts, bodyCount + 1, -1 do
			parts[i]:Destroy()
			table.remove(parts)
			table.remove(bones)
			table.remove(centers)
		end
		table.clear(poses)
		-- HarborKit tints the shared undersuit for NOVA and ECHO. Reapply the
		-- renderer's base finish before the next outfit reuses those meshes.
		if operator == "op_nova" or operator == "op_echo" then
			for i = 1, bodyCount do
				local piece = parts[i]
				if piece:IsA("MeshPart") then
					tone(piece)
				end
			end
		end
		if id ~= "op_zero" then
			skins.Head = harborKit(id, suit, parts, centers, bones)
		else
			local head = shell(parts, centers, bones, body)
			head.Parent = suit
			skins.Head = head
			if not observer then
				require(script.Parent.ZeroGear)(suit, parts, centers, bones)
			end
		end
		operator = id
		suit:SetAttribute("VFOperator", id)
	end
	local original: { [BasePart]: number } = {}
	local watch: RBXScriptConnection? = nil
	local removing: RBXScriptConnection? = nil
	local function restore()
		if watch then
			watch:Disconnect()
			watch = nil
		end
		if removing then
			removing:Disconnect()
			removing = nil
		end
		for p, value in original do
			if p.Parent then
				p.LocalTransparencyModifier = value
			end
		end
		table.clear(original)
		table.clear(drivers)
		suit.Parent = nil
		last = nil
	end
	local function track(p: Instance)
		if p:IsA("BasePart") and original[p] == nil then
			original[p] = p.LocalTransparencyModifier
			p.LocalTransparencyModifier = 1
		end
	end
	local function bind(c: Model)
		for _, l in rig.links do
			local p = c:FindFirstChild(l.name)
			if not p or not p:IsA("BasePart") or not skins[l.name] then
				return false
			end
			drivers[l.name] = p
		end
		for _, p in c:GetDescendants() do
			track(p)
		end
		watch = c.DescendantAdded:Connect(track)
		removing = c.DescendantRemoving:Connect(function(p)
			if p:IsA("BasePart") and original[p] ~= nil then
				p.LocalTransparencyModifier = original[p]
				original[p] = nil
			end
		end)
		last = c
		return true
	end
	local blend = 1
	local travel = Vector3.zero
	local evadeId = -1
	-- Capture the last rendered pose at a stance boundary. Rebuild each joint
	-- from its parent so blending never stretches limbs or delays root travel.
	local history: { [string]: CFrame } = {}
	local source: { [string]: CFrame } = {}
	local prior = ""
	local age, duration = 0, 0
	local offset = Vector3.zero
	local startOffset = Vector3.zero
	local function transition(mode: string, root: BasePart, dt: number)
		local group = if mode == "Walk"
				or mode == "Tactical"
				or mode == "Sprint"
				or mode == "Focus"
				or mode == "Idle"
			then "Stride"
			else mode
		if prior ~= "" and group ~= prior then
			-- Reuse the transition snapshot, including during rapid stance changes.
			for name, orientation in history do
				source[name] = orientation
			end
			startOffset = offset
			age = 0
			-- Footwork already blends these joints and keeps both feet grounded.
			-- Re-blending their solved rotations here delayed the exit stride.
			duration = if (group == "Slide" and prior == "Stride") or (group == "Stride" and prior == "Slide")
				then 0
				elseif prior == "Airborne" and (group == "Stride" or group == "Crouch") then 0.075
				elseif group == "Airborne" then 0.1
				elseif group == "Prone" and prior == "Dive" then 0.09
				elseif group == "Prone" or prior == "Prone" then 0.14
				elseif group == "Roll" or group == "Dive" then 0.105
				elseif group == "Slide" then 0.145
				else 0.18
		elseif group ~= prior then
			duration = 0
		end
		local limitStep = observer and prior ~= "" and group ~= "Roll" and group ~= "Mantle" and group ~= "Airborne"
		prior = group
		local pivot = v(0, 2.93, 0)
		if age < duration then
			local u = math.min(1, (age + dt * 0.5) / duration)
			local a = u * u * (3 - 2 * u)
			for _, link in rig.links do
				local target = frames[link.name]
				local joint = if link.parent == ""
					then (root.Position + startOffset):Lerp(target * pivot, a)
					else frames[link.parent] * link.pivot
				frames[link.name] = CFrame.new(joint)
					* source[link.name]:Lerp(target.Rotation, a)
					* CFrame.new(-link.pivot)
			end
			age += dt
		end
		-- A slow observer can receive an entire stance change between draws.
		-- Limit the local pose delta only. Follow the replicated root immediately.
		if limitStep then
			local targetOffset = frames.LowerTorso * pivot - root.Position
			local rise = math.abs(targetOffset.Y - offset.Y)
			if rise > 0.68 then
				local alpha = 0.68 / rise
				for _, link in rig.links do
					local target = frames[link.name]
					local joint = if link.parent == ""
						then root.Position + offset:Lerp(targetOffset, alpha)
						else frames[link.parent] * link.pivot
					frames[link.name] = CFrame.new(joint)
						* history[link.name]:Lerp(target.Rotation, alpha)
						* CFrame.new(-link.pivot)
				end
			end
		end
		offset = frames.LowerTorso * pivot - root.Position
		for name, cf in frames do
			history[name] = cf.Rotation
		end
	end
	local facingBlend: CFrame? = nil
	local focus, sprint, pitch, highCarry = 0, 0, 0, 0
	local load = 0
	local function draw(h: Humanoid, first: boolean, stowed: boolean, dt: number, recoil: number?): CFrame?
		local c = h.Parent
		if last and last ~= c then
			restore()
			prior = ""
			focus, sprint, pitch, highCarry = 0, 0, 0, 0
		end
		local root = h.RootPart
		if c and c:IsA("Model") then
			if last ~= c then
				actor = if observer then players:GetPlayerFromCharacter(c) else players.LocalPlayer
			end
			dress()
		end
		if not c or not c:IsA("Model") or not root or not c:FindFirstChild("ZERO") or (last ~= c and not bind(c)) then
			if last then
				restore()
			end
			return nil
		end
		-- The local camera may overwrite the native rig's transparency.
		if not observer then
			for p in original do
				if p.LocalTransparencyModifier ~= 1 then
					p.LocalTransparencyModifier = 1
				end
			end
		end
		blend = math.clamp(blend + (if stowed or h:GetAttribute("VFMantle") then -1 else 1) * dt * 4.6, 0, 1)
		if first then
			load = 0
			highCarry = 0
			prior = ""
			if suit.Parent then
				feet.reset()
				suit.Parent = nil
			end
			return nil
		end
		if h:GetAttribute("VFMode") == nil then
			prior = ""
		end
		local hip = drivers.LowerTorso
		local drop = math.clamp((hip.Position - root.Position).Y + 0.88, -1.1, 0.32)
		rig.solve(frames, drivers, root.Position + v(0, 2.93 - h.HipHeight - root.Size.Y / 2 + drop, 0))
		local mode = feet.mode() or h:GetAttribute("VFMode")
		-- Preserve the stride in world space while the upper body follows the camera.
		local cam = workspace.CurrentCamera
		local view = if cam then cam.CFrame.LookVector * v(1, 0, 1) else Vector3.zero
		local forward = root.CFrame.LookVector * v(1, 0, 1)
		if observer then
			local yaw = h:GetAttribute("VFFacing")
			local target = if typeof(yaw) == "number" then CFrame.Angles(0, yaw, 0) else root.CFrame.Rotation
			local rotation = (facingBlend or target):Lerp(target, 1 - math.exp(-21 * dt))
			facingBlend = rotation
			view = rotation.LookVector * v(1, 0, 1)
		end
		if view.Magnitude > 0.01 and forward.Magnitude > 0.01 and mode ~= "Mantle" then
			local facing = CFrame.lookAt(Vector3.zero, view)
			local yaw = facing * CFrame.lookAt(Vector3.zero, forward):Inverse()
			local center = frames.LowerTorso * v(0, 2.93, 0)
			local swivel = CFrame.new(center) * yaw * CFrame.new(-center)
			local old = frames.LowerTorso
			for _, name in
				{
					"LowerTorso",
					"UpperTorso",
					"Head",
					"LeftUpperArm",
					"LeftLowerArm",
					"LeftHand",
					"RightUpperArm",
					"RightLowerArm",
					"RightHand",
				}
			do
				frames[name] = swivel * frames[name]
			end
			for _, side in { "Left", "Right" } do
				local joint = v(if side == "Left" then -0.293 else 0.293, 2.764, 0)
				local shift = frames.LowerTorso * joint - old * joint
				for _, limb in { "UpperLeg", "LowerLeg", "Foot" } do
					local name = side .. limb
					frames[name] = frames[name] + shift
				end
			end
		end
		local prone = feet.pose(frames, h, root, view, mode or "Idle", dt)
		if mode == "Roll" then
			local t = math.clamp((workspace:GetServerTimeNow() - (h:GetAttribute("VFEvade") or 0)) / cfg.RollTime, 0, 1)
			local wave = math.sin(math.pi * t) ^ 2
			local direction = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
			if direction.Magnitude < 0.1 then
				direction = root.CFrame.LookVector
			end
			local id = h:GetAttribute("VFEvade") or 0
			if id ~= evadeId then
				evadeId = id
				travel = if h.MoveDirection.Magnitude > 0.1 then h.MoveDirection.Unit else direction.Unit
			end
			local axis = travel:Cross(Vector3.yAxis)
			local pivot = frames.LowerTorso * v(0, 2.93, 0)
			local turn = CFrame.new(pivot - v(0, wave * 0.72, 0))
				* CFrame.fromAxisAngle(axis, -math.pi * 2 * t * t * (3 - 2 * t))
				* CFrame.new(-pivot)
			for name, cf in frames do
				frames[name] = turn * cf
			end
			do
				local waist = frames.LowerTorso * v(0, 3.09, 0)
				local curl = CFrame.new(waist) * CFrame.fromAxisAngle(axis, -0.83 * wave) * CFrame.new(-waist)
				for _, name in
					{
						"UpperTorso",
						"Head",
						"LeftUpperArm",
						"RightUpperArm",
						"LeftLowerArm",
						"RightLowerArm",
						"LeftHand",
						"RightHand",
					}
				do
					frames[name] = curl * frames[name]
				end
				local neck = frames.Head * v(0, 4.81, 0)
				frames.Head = CFrame.new(neck)
					* CFrame.fromAxisAngle(axis, -0.55 * wave)
					* CFrame.new(-neck)
					* frames.Head
				for _, side in { "Left", "Right" } do
					local s = if side == "Left" then -1 else 1
					local function bend(key: string, parent: string, joint: Vector3, angle: number)
						local base = frames[parent]
						frames[side .. key] = base
							* CFrame.new(joint)
							* CFrame.Angles(angle * wave, 0, 0)
							* CFrame.new(-joint)
					end
					bend("UpperLeg", "LowerTorso", v(0.293 * s, 2.764, 0), 1.63)
					bend("LowerLeg", side .. "UpperLeg", v(0.392 * s, 1.56, -0.01), -2.14)
					bend("Foot", side .. "LowerLeg", v(0.47 * s, 0.448, 0), 0.4)
				end
			end
		end
		transition(mode or "Idle", root, dt)
		-- Keep both wrists attached to the animated ARC frame, including reload and recoil.
		local ease = 1 - math.exp(-15 * dt)
		local running = mode == "Sprint" or mode == "Tactical"
		focus += ((if mode == "Focus" then 1 else 0) - focus) * ease
		sprint += ((if running then 1 else 0) - sprint) * ease
		local aim = if cam and not observer then math.asin(math.clamp(cam.CFrame.LookVector.Y, -0.7, 0.7)) else 0
		pitch += (aim - pitch) * ease
		local refill = h:GetAttribute("VFRefill")
		local phase = if refill
			then feel.ReloadPhase(refill, workspace:GetServerTimeNow(), weapons.get(h:GetAttribute("VFWeapon")).reload)
			else 0
		local sweep = math.sin(math.pi * phase)
		local kick = recoil or 0
		local ready = (1 - sprint) * (1 - prone)
		local grounded = mode ~= "Mantle"
			and mode ~= "Roll"
			and mode ~= "Slide"
			and mode ~= "Dive"
			and mode ~= "Airborne"
		if grounded and not observer and blend > 0 and not game.Players.LocalPlayer:GetAttribute("VFReducedMotion") then
			local left = frames.LeftFoot * v(-0.47, 0.448, 0)
			local right = frames.RightFoot * v(0.47, 0.448, 0)
			local movement = math.min(1, (root.AssemblyLinearVelocity * v(1, 0, 1)).Magnitude / 6)
			local weight = math.clamp((left.Y - right.Y) / 0.36, -1, 1) * movement
			load += (weight - load) * (1 - math.exp(-20 * dt))
			local raised = ready * blend
			shoulder(
				frames,
				load * (1 - 0.72 * focus) * blend * (1 - prone),
				focus * raised,
				kick * raised,
				pitch * raised
			)
		else
			load = 0
		end
		-- Use the planted feet as the cadence source for local and remote rigs.
		local high = mode == "Tactical" and not refill and not stowed
		highCarry += ((if high then 1 else 0) - highCarry) * (1 - math.exp(-dt * (if high then 12 else 22)))
		local lift = highCarry * highCarry * (3 - 2 * highCarry) * (1 - sweep)
		local step = if game.Players.LocalPlayer:GetAttribute("VFReducedMotion")
			then 0
			else math.clamp(
				((frames.LeftFoot * v(-0.47, 0.448, 0)).Y - (frames.RightFoot * v(0.47, 0.448, 0)).Y) * 1.9,
				-1,
				1
			)
		local pivot = v(0, 4.31, 0)
		local mount = CFrame.new(pivot)
			* CFrame.Angles(0.14 * ready, 0.34 * ready, 0.05 * ready)
			* CFrame.Angles(pitch * ready, 0, 0)
			* CFrame.new(
				0.42 - 0.10 * focus,
				-0.06 + 0.15 * focus - 0.27 * sweep - 0.26 * sprint,
				-0.94 + 0.13 * sweep + 0.12 * kick
			)
			* CFrame.Angles(
				-0.04 + 0.04 * focus + 0.095 * kick + 0.14 * sweep - 0.31 * sprint,
				0.04 + 0.47 * sprint - 0.19 * sweep,
				0.55 * sweep - 0.35 * sprint
			)
		if lift > 0.001 then
			local raised = CFrame.new(0.52 + 0.055 * step, 4.27 + 0.08 * step, -0.83 + 0.075 * step)
				* CFrame.Angles(1.30 + 0.07 * step, -0.16, -0.21 + 0.06 * step)
			mount = mount:Lerp(raised, lift)
		end
		local prop = rig.carry(
			frames,
			blend * blend * (3 - 2 * blend),
			prone,
			not observer,
			mount,
			controls.exchange(phase),
			lift,
			weapons.get(h:GetAttribute("VFWeapon") or "ar_01").kind == "HANDGUN"
		)
		for index, name in bones do
			poses[index] = frames[name] * centers[index]
		end
		if not suit.Parent then
			suit.Parent = workspace
		end
		workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
		local selected = melee.selected(h:GetAttribute("VFSlot"), stowed, mode or "Idle")
		if selected and not handProp then
			handProp = melee.create()
		end
		if handProp then
			-- The rendered glove follows IK, reload and stride. Undo only
			-- the imported mesh orientation, retaining the solved palm center.
			handProp.show(selected, skins.RightHand.CFrame * flip, false, suit)
		end
		return prop
	end
	return {
		destroy = function()
			restore()
			if handProp then
				handProp.model:Destroy()
			end
			suit:Destroy()
		end,
		draw = draw,
		suit = suit,
		head = function(): BasePart?
			return skins.Head
		end,
		ready = body ~= nil,
		arc = if arc and arc:IsA("MeshPart") then arc else nil,
		flip = flip,
	}
end
local own = create(Footwork.localFeet, false)
if not own.ready then
	-- VF_Cyber can replicate after this module loads. Try again when it
	-- appears or the character respawns, and stop as soon as a build succeeds.
	local retry: RBXScriptConnection? = nil
	local storageRetry: RBXScriptConnection? = nil
	local function attempt()
		if own.ready then
			return
		end
		local replacement = create(Footwork.localFeet, false)
		if not replacement.ready then
			replacement.destroy()
			return
		end
		own.destroy()
		own = replacement
		if retry then
			retry:Disconnect()
		end
		if storageRetry then
			storageRetry:Disconnect()
		end
	end
	retry = game.Players.LocalPlayer.CharacterAdded:Connect(attempt)
	storageRetry = game.ReplicatedStorage.ChildAdded:Connect(function(child)
		if child.Name == "VF_Cyber" then
			attempt()
		end
	end)
end
-- Read through `own` so a late build is visible without changing the
-- identity of the table returned to callers.
return setmetatable({ flip = flip, create = create, tone = tone }, {
	__index = function(_, key)
		return (own :: any)[key]
	end,
}) :: any
