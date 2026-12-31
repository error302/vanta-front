--!strict
-- Lobby only. Share the field skeleton, equipment and arm solver.
type Draw = (visible: boolean, time: number, animate: boolean, yaw: number?) -> ()
local client = script.Parent.Parent
local performance = require(script.Parent.LobbyPerformance)
local cf, rot = CFrame.new, CFrame.Angles

return function(folder: Folder, base: CFrame, operatorId: string, portrait: boolean?, localHero: boolean?): Draw?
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
	model.Name = operatorId
	model:SetAttribute("VFOperator", operatorId)
	local primary: Model? = nil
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
	if portrait then
		piece(source, "ARC7", cf(0, -0.02, -0.1627) * cyber.flip)
	end
	if operatorId == "op_zero" then
		local head = require(client.ZeroShell)(parts, offsets, bones, body)
		head.Parent = model
		require(client.ZeroGear)(model, parts, offsets, bones)
	else
		require(client.HarborKit)(operatorId, model, parts, offsets, bones)
	end
	-- Lobby-only neon damp: keep the silhouette readable without hot emissive
	-- edges competing with the harbor backdrop. Field visuals stay untouched.
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Material == Enum.Material.Neon and item.Name ~= "Signal" then
			item.Material = Enum.Material.SmoothPlastic
			item.Color = item.Color:Lerp(Color3.fromRGB(26, 32, 40), 0.3)
		end
	end
	-- One owner for the preview lifetime: the folder removes every cloned part.
	folder.Destroying:Connect(function()
		model:Destroy()
	end)

	-- The field faces -Z. Turn toward the lobby camera and keep both boots planted.
	local floor = base * rot(0, math.pi + 0.21, 0)
	local static = false
	local previousYaw = 0
	local previousId, previousBuild = "", 0
	local lastDraw, lastBreath, lastGlance, lastInspect = -math.huge, 0, 0, 0
	return function(visible: boolean, time: number, animate: boolean, yaw: number?)
		if not visible then
			if model.Parent then
				model.Parent = nil
			end
			lastDraw = -math.huge
			static = false
			return
		end
		-- Low graphics and reduced motion can keep this pose static while a
		-- selection is acknowledged. Refresh the prop on that frame alone.
		local id, code = "", 0
		if localHero then
			local player = game.Players.LocalPlayer
			id = player:GetAttribute("VFTrialPrimary") or "ar_01"
			code = if id == "ar_01" then player:GetAttribute("VFArcBuild") or 0 else 0
		end
		local changed = localHero and (not primary or id ~= previousId or code ~= previousBuild)
		if static and not animate and previousYaw == (yaw or 0) and not changed then
			return
		end
		local breath, glance, inspect = performance.sample(time, operatorId == "op_nova", animate)
		if
			animate
			and not static
			and not changed
			and previousYaw == (yaw or 0)
			and performance.reusePose(time - lastDraw, breath - lastBreath, glance - lastGlance, inspect - lastInspect)
		then
			return
		end
		static = not animate
		lastDraw, lastBreath, lastGlance, lastInspect = time, breath, glance, inspect
		debug.profilebegin("VF_LobbyPose")
		previousYaw = yaw or 0
		rig.idle(frames, floor * rot(0, previousYaw, 0), breath, glance, inspect)
		-- The prop follows the same breath so hands and weapon never separate.
		local mount = cf(0, 4.31, 0)
			* rot(
				-0.36 + 0.018 * breath + 0.14 * inspect,
				(if operatorId == "op_zero" then 1.26 else 0.64) + 0.02 * glance + 0.22 * inspect,
				-0.12 + 0.008 * breath
			)
			* cf(0.36, -0.23 + 0.008 * breath + 0.10 * inspect, -0.89)
		frames.ARC7 = rig.carry(frames, 1, 0, true, mount)
		if localHero then
			if changed then
				if primary then
					primary:Destroy()
				end
				local prop = require(script.Parent.WeaponPreview).primary(model, id, code)
				-- Undo the inspection zoom so both hand sockets sit on the same datum as the field rig.
				local imported = id == "ar_01" and prop:FindFirstChild("ARC7")
				prop:ScaleTo(if imported then 1 / 1.32 else math.min(0.88, 3.65 / prop:GetExtentsSize().Z))
				primary = prop
				previousId, previousBuild = id, code
			end
			(primary :: Model):PivotTo(frames.ARC7)
		end
		for index, bone in bones do
			poses[index] = frames[bone] * offsets[index]
		end
		if not model.Parent then
			model.Parent = folder
		end
		if portrait then
			for i, p in parts do
				p.CFrame = poses[i]
			end
		else
			workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
		end
		debug.profileend()
	end
end
