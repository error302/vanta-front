--!strict
-- DEV_ONLY client presentation. The native character remains the sole physics rig.
local feet = require(script.Parent.Footwork)
local cfg = require(game:GetService("ReplicatedStorage"):WaitForChild("shared"):WaitForChild("MovementConfig"))
local rig = require(script.Parent.CyberRig)
local folder = game.ReplicatedStorage:WaitForChild("VF_Cyber", 3)
local flip = CFrame.Angles(0, math.pi, 0)
local v = Vector3.new
local frames: { [string]: CFrame } = {}
local drivers: { [string]: BasePart } = {}
local skins: { [string]: MeshPart } = {}
local centers: { [string]: CFrame } = {}
local hidden: { BasePart } = {}
local last: Model? = nil
local suit = Instance.new("Model")
suit.Name = "VF_CyberZero"
local body = folder and folder:FindFirstChild("CyberZero")
local art = folder and folder:FindFirstChild("CyberArc")
local arc = art and art:FindFirstChild("ARC7", true)
local pelvis = body and body:FindFirstChild("LowerTorso", true)
if body and pelvis and pelvis:IsA("BasePart") then
	for _, p in body:GetDescendants() do
		if p:IsA("MeshPart") then
			local copy = p:Clone()
			copy.Parent = suit
			skins[p.Name] = copy
			centers[p.Name] = CFrame.new(v(0, 2.927, -0.0169) + flip:VectorToWorldSpace(p.Position - pelvis.Position))
				* flip
		end
	end
end
local function bind(c: Model)
	table.clear(hidden)
	for _, l in rig.links do
		local p = c:FindFirstChild(l.name)
		if not p or not p:IsA("BasePart") or not skins[l.name] then
			return false
		end
		drivers[l.name] = p
	end
	for _, p in c:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(hidden, p)
		end
	end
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
	if prior ~= "" and group ~= prior and group ~= "Prone" and prior ~= "Prone" then
		source = table.clone(history)
		startOffset = offset
		age = 0
		duration = if group == "Roll" or group == "Dive" then 0.105 elseif group == "Slide" then 0.145 else 0.18
	elseif group ~= prior then
		duration = 0
	end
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
			frames[link.name] = CFrame.new(joint) * source[link.name]:Lerp(target.Rotation, a) * CFrame.new(-link.pivot)
		end
		age += dt
	end
	offset = frames.LowerTorso * pivot - root.Position
	for name, cf in frames do
		history[name] = cf.Rotation
	end
end
local function draw(h: Humanoid, first: boolean, stowed: boolean, dt: number): CFrame?
	local c = h.Parent
	local root = h.RootPart
	if not c or not c:IsA("Model") or not root or not c:FindFirstChild("ZERO") or (last ~= c and not bind(c)) then
		suit.Parent = nil
		return nil
	end
	for _, p in hidden do
		p.LocalTransparencyModifier = 1
	end
	blend = math.clamp(blend + (if stowed or h:GetAttribute("VFMantle") then -1 else 1) * dt * 4.6, 0, 1)
	if first then
		prior = ""
		feet.reset()
		suit.Parent = nil
		return nil
	end
	if h:GetAttribute("VFMode") == nil then
		prior = ""
	end
	local hip = drivers.LowerTorso
	local drop = math.clamp((hip.Position - root.Position).Y + 0.88, -1.1, 0.32)
	rig.solve(frames, drivers, root.Position + v(0, 2.93 - h.HipHeight - root.Size.Y / 2 + drop, 0))
	local mode = h:GetAttribute("VFMode")
	-- Preserve the stride in world space while the upper body follows the camera.
	local cam = workspace.CurrentCamera
	local view = if cam then cam.CFrame.LookVector * v(1, 0, 1) else Vector3.zero
	local forward = root.CFrame.LookVector * v(1, 0, 1)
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
	local evading = mode == "Dive" or mode == "Roll"
	if evading then
		local t = math.clamp(
			(workspace:GetServerTimeNow() - (h:GetAttribute("VFEvade") or 0))
				/ (if mode == "Dive" then cfg.DiveTime else cfg.RollTime),
			0,
			1
		)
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
		local turn = CFrame.new(pivot - v(0, wave * (if mode == "Dive" then 1.52 else 0.72), 0))
			* CFrame.fromAxisAngle(axis, if mode == "Dive" then -1.48 * wave else -math.pi * 2 * t * t * (3 - 2 * t))
			* CFrame.new(-pivot)
		for name, cf in frames do
			frames[name] = turn * cf
		end
		if mode == "Roll" then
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
			frames.Head = CFrame.new(neck) * CFrame.fromAxisAngle(axis, -0.55 * wave) * CFrame.new(-neck) * frames.Head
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
	local prop = rig.carry(frames, blend * blend * (3 - 2 * blend), prone)
	for name, p in skins do
		p.CFrame = frames[name] * centers[name]
	end
	suit.Parent = workspace
	return prop
end
return { draw = draw, suit = suit, arc = if arc and arc:IsA("MeshPart") then arc else nil, flip = flip }
