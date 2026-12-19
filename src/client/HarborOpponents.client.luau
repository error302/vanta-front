--!strict
-- DEV_ONLY. Original roster studies on the shared field skeleton and ARC-7.
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
if not run:IsStudio() or storage:GetAttribute("VFMap") ~= "DeadHarbor" then
	return
end
local root = workspace:WaitForChild("VF_Opponents")
local rig = require(script.Parent.CyberRig)
local cyber = require(script.Parent.CyberView)
local roster = require(storage.shared.MenuData)
local body = storage:WaitForChild("VF_Cyber"):WaitForChild("CyberZero")
local pelvis = body:FindFirstChild("LowerTorso", true) :: BasePart
local cf, rot = CFrame.new, CFrame.Angles
local function swing(from: Vector3, to: Vector3): CFrame
	local axis = from:Cross(to)
	return if axis.Magnitude < 0.000001 then CFrame.identity else CFrame.fromAxisAngle(axis.Unit, from:Angle(to))
end
local function attach(proxy: Instance)
	if not proxy:IsA("Model") then
		return
	end
	local torso = proxy:WaitForChild("Torso") :: BasePart
	local data = assert(roster.Operator(proxy:GetAttribute("VFOperator")))
	local accent = Color3.fromHex(data.accent)
	local model = Instance.new("Model")
	model.Name = data.name .. "_Rig"
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local bones: { string } = {}
	local frames: { [string]: CFrame } = {}
	local poses: { CFrame } = {}
	local function piece(source: MeshPart, bone: string, offset: CFrame)
		local p = source:Clone()
		cyber.tone(p)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = model
		table.insert(parts, p)
		table.insert(offsets, offset)
		table.insert(bones, bone)
	end
	for _, link in rig.links do
		if link.name == "Head" then
			continue
		end
		local mesh = body:FindFirstChild(link.name, true) :: MeshPart
		local delta = cyber.flip:VectorToWorldSpace(mesh.Position - pelvis.Position)
		piece(mesh, mesh.Name, cf(Vector3.new(0, 2.927, -0.0169) + delta) * cyber.flip)
	end
	if cyber.arc then
		piece(cyber.arc, "ARC7", cf(0, -0.02, -0.1627) * cyber.flip)
	end
	local head = require(script.Parent.HarborKit)(data.id, model, parts, offsets, bones)
	local plate = Instance.new("BillboardGui")
	plate.Size = UDim2.fromOffset(106, 20)
	plate.StudsOffsetWorldSpace = Vector3.new(0, 1.32, 0)
	plate.MaxDistance = 82
	plate.Parent = head
	local name = Instance.new("TextLabel")
	name.Font = Enum.Font.GothamBold
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.3
	name.BackgroundTransparency = 0.4
	name.BackgroundColor3 = Color3.fromHex("142029")
	name.Size = UDim2.fromScale(1, 1)
	name.TextSize = 11
	name.Text = data.name
	name.Parent = plate
	local fill = Instance.new("Frame")
	fill.Position = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = accent
	fill.BorderSizePixel = 0
	fill.Parent = name
	local stride, speed, priorHP, flinch = 0, 0, 100, 0
	local floor = torso.CFrame * torso.PivotOffset
	local travel = Vector3.xAxis
	local connection = run.RenderStepped:Connect(function(dt)
		local hp = proxy:GetAttribute("VFBotHealth") or 0
		local cam = workspace.CurrentCamera
		local target = torso.CFrame * torso.PivotOffset
		if hp <= 0 or not cam or not select(2, cam:WorldToViewportPoint(torso.Position)) then
			model.Parent = nil
			floor = target
			speed = 0
			priorHP = hp
			return
		end
		fill.Size = UDim2.new(hp / 100, 0, 0, 2)
		local previous = floor.Position
		floor = floor:Lerp(target, 1 - math.exp(-26 * dt))
		local step = floor.Position - previous
		local distance = math.min(step.Magnitude, 0.5)
		if distance > 0.001 then
			travel = step.Unit
		end
		speed += (math.clamp(distance / math.max(0.001, dt * 3), 0, 1) - speed) * (1 - math.exp(-15 * dt))
		local heading = floor:VectorToObjectSpace(travel)
		-- A shorter side step keeps both feet on their own side of the pelvis.
		local cycle = 3.44 / (1 + 1.75 * math.abs(heading.X))
		stride = (stride + distance / cycle) % 1
		if hp < priorHP then
			flinch = 1
		end
		priorHP = hp
		flinch *= math.exp(-12 * dt)
		local time = workspace:GetServerTimeNow()
		local recoil = math.clamp(1 - (time - (proxy:GetAttribute("VFFired") or 0)) * 6, 0, 1) ^ 2
		local sway = math.sin(stride * 2 * math.pi) * speed
		local bodyFrame = floor * cf(0.046 * sway, -0.14 - 0.054 * math.cos(4 * math.pi * stride) * speed, 0)
		local function around(pivot: Vector3, turn: CFrame)
			return cf(pivot) * turn * cf(-pivot)
		end
		frames.LowerTorso = bodyFrame
		frames.UpperTorso = bodyFrame
			* around(
				Vector3.new(0, 3.09, 0),
				rot(-0.108 + 0.1 * flinch + 0.04 * recoil, -0.22 + 0.057 * sway, 0.028 + 0.04 * flinch)
			)
		frames.Head = frames.UpperTorso
			* around(Vector3.new(0, 4.81, 0), rot(0.085 - 0.06 * flinch, 0.22 - 0.057 * sway, -0.028))
		for _, sign in { -1, 1 } do
			local side = if sign < 0 then "Left" else "Right"
			local phase = (stride + (if sign < 0 then 0 else 0.5)) % 1
			local u = math.max(0, 2 * phase - 1)
			local reach = cycle * (if phase < 0.5 then 0.25 - phase else -0.25 + 0.5 * u * u * (3 - 2 * u))
			local a, b, c =
				Vector3.new(0.293 * sign, 2.764, 0),
				Vector3.new(0.392 * sign, 1.56, -0.01),
				Vector3.new(0.47 * sign, 0.448, 0)
			local aim = heading * reach * speed
			local ankle = c + aim + Vector3.new(0, 0.27 * math.sin(math.pi * u) * speed, 0.09 * sign)
			local hip = floor:PointToObjectSpace(bodyFrame * a)
			local delta = ankle - hip
			local d = math.clamp(delta.Magnitude, 0.5, (b - a).Magnitude + (c - b).Magnitude - 0.001)
			local axis = delta.Unit
			local pole = Vector3.new(0.12 * sign, 0, -1)
			local along = ((b - a).Magnitude ^ 2 - (c - b).Magnitude ^ 2 + d * d) / (2 * d)
			local knee = hip
				+ axis * along
				+ (pole - axis * axis:Dot(pole)).Unit * math.sqrt(math.max(0, (b - a).Magnitude ^ 2 - along ^ 2))
			frames[side .. "UpperLeg"] = floor * cf(hip) * swing(b - a, knee - hip) * cf(-a)
			frames[side .. "LowerLeg"] = floor * cf(knee) * swing(c - b, hip + axis * d - knee) * cf(-b)
			frames[side .. "Foot"] = floor
				* cf(hip + axis * d)
				* rot(-0.19 * math.sin(math.pi * u) * speed, -0.08 * sign, 0)
				* cf(-c)
			for _, segment in { "UpperArm", "LowerArm", "Hand" } do
				frames[side .. segment] = frames.UpperTorso
			end
		end
		frames.ARC7 = rig.carry(
			frames,
			1,
			0,
			true,
			cf(0.32, 4.275 + 0.014 * math.sin(time * 2.1) - 0.052 * speed, -1.04 + 0.144 * recoil)
				* rot(0.075 + 0.096 * recoil - 0.119 * flinch, 0.22 - 0.057 * sway, -0.045 * sway)
		)
		for i, bone in bones do
			poses[i] = frames[bone] * offsets[i]
		end
		if not model.Parent then
			model.Parent = workspace
		end
		workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	proxy.Destroying:Connect(function()
		connection:Disconnect()
		model:Destroy()
	end)
end
root.ChildAdded:Connect(attach)
for _, proxy in root:GetChildren() do
	task.spawn(attach, proxy)
end
