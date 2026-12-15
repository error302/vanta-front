-- DEV_ONLY Edit inspection, loaded manually. Contains no Play hook.
local folder = script.Parent
local rig = require(folder.CyberRig)
local origins = require(folder.Origins)
local function inspect(mode)
	assert(game.PlaceId == 85291622942077 and game.GameId == 10787650062, "Wrong place")
	assert(not game:GetService("RunService"):IsRunning(), "Edit mode only")
	local cam = workspace.CurrentCamera
	local m = workspace:FindFirstChild("VF_CyberReview")
	if m then
		assert(m:GetAttribute("Review") == "vf302", "Unrelated model")
	end
	if mode == "clear" then
		if m then
			cam.Focus = m:GetAttribute("PrevFocus")
			cam.CFrame = m:GetAttribute("PreviousCamera")
			cam.FieldOfView = m:GetAttribute("PreviousFov")
			m:Destroy()
			game:GetService("ChangeHistoryService"):SetWaypoint("Clear Cyber preview")
		end
		return
	end
	assert(mode == "carry" or mode == "run" or mode == "check", "Unknown mode")
	if not m then
		m = require(folder.Inspect)(origins, CFrame.new(0, 0.25, -30) * CFrame.Angles(0, math.pi, 0))
		m:SetAttribute("Review", "vf302")
		m:SetAttribute("PrevFocus", cam.Focus)
		m:SetAttribute("PreviousCamera", cam.CFrame)
		m:SetAttribute("PreviousFov", cam.FieldOfView)
		m.Parent = workspace
	end
	local v = Vector3.new

	local C = CFrame.new
	local rot = CFrame.Angles
	local f, d = {}, {}
	local at = C(0, 0.25, -30) * rot(0, math.pi, 0)
	local function calculate(stowed, alpha)
		for _, l in rig.links do
			d[l.name] = { CFrame = at }
		end
		if not stowed then
			d.RightUpperArm.CFrame = at * rot(0.82, 0, 0)
			d.RightLowerArm.CFrame = at * rot(1.5, 0, 0)
			d.RightHand.CFrame = at * rot(1.57, 0, 0)
		else
			d.LeftUpperLeg.CFrame = at * rot(0.6, 0, 0)
			d.LeftLowerLeg.CFrame = at * rot(0.21, 0, 0)
			d.LeftFoot.CFrame = at * rot(0.13, 0, 0)
			d.RightUpperLeg.CFrame = at * rot(-0.49, 0, 0)
			d.RightLowerLeg.CFrame = at * rot(-1.33, 0, 0)
			d.RightFoot.CFrame = at * rot(-1.18, 0, 0)
			d.UpperTorso.CFrame = at * rot(-0.17, 0, 0)
			for _, side in { "Right", "Left" } do
				local a = side == "Right" and 0.55 or -0.71
				d[side .. "UpperArm"].CFrame = at * rot(a, 0, 0)
				d[side .. "LowerArm"].CFrame = at * rot(a + 0.76, 0, 0)
				d[side .. "Hand"].CFrame = at * rot(a + 0.76, 0, 0)
			end
		end
		rig.solve(f, d, at * v(0, 2.93, 0))
		local prop = rig.carry(f, alpha)
		for _, l in rig.links do
			if l.parent ~= "" then
				assert(((f[l.name] * l.pivot) - (f[l.parent] * l.pivot)).Magnitude < 0.0001, l.name)
			end
		end

		for _, p in m:GetChildren() do
			local name = p.Name:match("^(%w+)_")
			if name == "ARC7" then
				p.CFrame = prop
			elseif name then
				p.CFrame = f[name] * C(origins[name])
			end
		end
	end

	if mode == "check" then
		for k = 0, 20 do
			calculate(true, k / 20)
			calculate(false, k / 20)
		end
	end
	local running = mode == "run"
	calculate(running, if running then 0 else 1)
	cam.FieldOfView = 36
	cam.Focus = CFrame.new(0, 3.1, -30)
	cam.CFrame = CFrame.lookAt(running and v(-6, 4.55, -39.6) or v(6, 4.55, -20.5), cam.Focus.Position)
	if not m:FindFirstChild("Fill") then
		local p = Instance.new("Part")
		p.Name = "Fill"
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CFrame = C(-2, 6, -26)
		p.Parent = m
		local l = Instance.new("PointLight")
		l.Parent = p
		l.Brightness = 1.65
		l.Range = 10
	end
	game:GetService("ChangeHistoryService"):SetWaypoint("VF DEV_ONLY art pose")

	return #rig.links
end
return inspect
