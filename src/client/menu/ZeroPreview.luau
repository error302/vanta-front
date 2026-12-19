--!strict
-- Lobby only. Use the same ZERO source, shell, kit and arm solver as the field rig.
type Draw = (visible: boolean, time: number, animate: boolean) -> ()
local client = script.Parent.Parent
local cf, rot = CFrame.new, CFrame.Angles

return function(folder: Folder, base: CFrame): Draw?
	local art = game:GetService("ReplicatedStorage"):FindFirstChild("VF_Cyber")
	local body = art and art:FindFirstChild("CyberZero")
	local pelvis = body and body:FindFirstChild("LowerTorso", true)
	local weapon = art and art:FindFirstChild("CyberArc")
	local source = weapon and weapon:FindFirstChild("ARC7", true)
	if not body or not pelvis or not pelvis:IsA("BasePart") or not source or not source:IsA("MeshPart") then
		return nil
	end
	local rig = require(client.CyberRig)
	local cyber = require(client.CyberView)
	local sources: { MeshPart } = {}
	for _, link in rig.links do
		if link.name ~= "Head" then
			local mesh = body:FindFirstChild(link.name, true)
			if not mesh or not mesh:IsA("MeshPart") then
				return nil
			end
			table.insert(sources, mesh)
		end
	end

	local model = Instance.new("Model")
	model.Name = "ZERO"
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local bones: { string } = {}
	local poses: { CFrame } = {}
	local frames: { [string]: CFrame } = {}
	local function piece(mesh: MeshPart, bone: string, offset: CFrame)
		local copy = mesh:Clone()
		cyber.tone(copy)
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanTouch = false
		copy.CanQuery = false
		copy.CastShadow = false
		copy.Parent = model
		table.insert(parts, copy)
		table.insert(bones, bone)
		table.insert(offsets, offset)
	end
	for _, mesh in sources do
		local delta = cyber.flip:VectorToWorldSpace(mesh.Position - pelvis.Position)
		piece(mesh, mesh.Name, cf(Vector3.new(0, 2.927, -0.0169) + delta) * cyber.flip)
	end
	piece(source, "ARC7", cf(0, -0.02, -0.1627) * cyber.flip)
	local head = require(client.ZeroShell)(parts, offsets, bones)
	head.Parent = model
	require(client.ZeroGear)(model, parts, offsets, bones)
	folder.Destroying:Connect(function()
		model:Destroy()
	end)

	-- The field faces -Z. Turn toward the lobby camera and keep both boots planted.
	local floor = base * rot(0, math.pi + 0.21, 0)
	local static = false
	return function(visible: boolean, time: number, animate: boolean)
		if not visible then
			model.Parent = nil
			static = false
			return
		end
		if static and not animate then
			return
		end
		static = not animate
		local t = if animate then time else 0
		local breath = math.sin(t * 1.72)
		local glance = math.sin(t * 0.48)
		for _, link in rig.links do
			local parent = if link.parent == "" then floor else frames[link.parent]
			local angle = CFrame.identity
			if link.name == "UpperTorso" then
				angle = rot(-0.055 + 0.014 * breath, -0.22 + 0.025 * glance, 0.03)
			elseif link.name == "Head" then
				angle = rot(0.025, 0.24 + 0.11 * glance, -0.03)
			end
			frames[link.name] = parent * cf(link.pivot) * angle * cf(-link.pivot)
		end
		local mount = cf(0, 4.31, 0) * rot(-0.36 + 0.018 * breath, 0.64, -0.12) * cf(0.36, -0.23, -0.89)
		frames.ARC7 = rig.carry(frames, 1, 0, true, mount)
		for index, bone in bones do
			poses[index] = frames[bone] * offsets[index]
		end
		if not model.Parent then
			model.Parent = folder
		end
		workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
