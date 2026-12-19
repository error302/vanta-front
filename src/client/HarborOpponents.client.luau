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
local function attach(proxy: Instance)
	if not proxy:IsA("Model") then
		return
	end
	local torso = proxy:WaitForChild("Torso") :: BasePart
	local data = assert(roster.Operator(proxy:GetAttribute("VFOperator")))
	local accent = Color3.fromHex(data.accent)
	local trim = if data.id == "op_nova"
		then Color3.fromHex("43D5C1")
		elseif data.id == "op_kifaru" then Color3.fromHex("805530")
		else Color3.fromHex("9B866A")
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
	local head = require(script.Parent.ZeroShell)(parts, offsets, bones)
	head.Parent = model
	require(script.Parent.ZeroGear)(model, parts, offsets, bones)
	for _, p in parts do
		if p.Name == "Crimson" or p.Name == "ArmBand" or p.Name == "Chevron" then
			p.Color = trim
		elseif p.Name == "Mantle" or p.Name == "Guard" or p.Name == "Lamella" or p.Name == "Channel" then
			p.Color = accent
		end
	end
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
	local old = torso.Position
	local stride = 0
	local connection = run.RenderStepped:Connect(function()
		local hp = proxy:GetAttribute("VFBotHealth") or 0
		local cam = workspace.CurrentCamera
		if hp <= 0 or not cam or not select(2, cam:WorldToViewportPoint(torso.Position)) then
			model.Parent = nil
			return
		end
		fill.Size = UDim2.new(hp / 100, 0, 0, 2)
		local floor = torso.CFrame * torso.PivotOffset
		stride += math.min((torso.Position - old).Magnitude, 0.5) * 1.55
		old = torso.Position
		local recoil = math.clamp(1 - (workspace:GetServerTimeNow() - (proxy:GetAttribute("VFFired") or 0)) * 6, 0, 1)
		for _, link in rig.links do
			local parent = if link.parent == "" then floor else frames[link.parent]
			local bend = CFrame.identity
			if link.name == "UpperTorso" then
				bend = rot(-0.1, -0.22, 0.03)
			elseif link.name == "Head" then
				bend = rot(0.09, 0.22, -0.03)
			elseif link.name == "LeftUpperLeg" or link.name == "RightUpperLeg" then
				local swing = math.sin(stride) * (if link.name == "LeftUpperLeg" then 1 else -1)
				bend = rot(0.16 * swing, 0, 0.22 * swing)
			end
			frames[link.name] = parent * cf(link.pivot) * bend * cf(-link.pivot)
		end
		frames.ARC7 =
			rig.carry(frames, 1, 0, true, cf(0.32, 4.23, -1.04 + 0.16 * recoil) * rot(0.07 + 0.1 * recoil, 0.22, 0))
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
