--!strict
-- DEV_ONLY. Only authored solid training platforms qualify.
local cfg = require(game:GetService("ReplicatedStorage"):WaitForChild("shared"):WaitForChild("MovementConfig"))
local function mantle(h: Humanoid, dir: Vector3): boolean
	local root = h.RootPart
	local c = h.Parent
	if
		not root
		or not c
		or root.Anchored
		or h.FloorMaterial == Enum.Material.Air
		or not (dir.Magnitude > 0.9 and dir.Magnitude < 1.1 and math.abs(dir.Y) < 0.05)
	then
		return false
	end
	local filter = RaycastParams.new()
	filter.FilterDescendantsInstances = { c }
	filter.RespectCanCollide = true
	local up = Vector3.yAxis
	local height = h.HipHeight + root.Size.Y / 2
	local feet = root.Position - up * height
	local face = workspace:Raycast(feet + up * 1.6, dir * 3.25, filter)
	local arena = workspace:FindFirstChild("VF_Practice")
	local range = arena and arena:FindFirstChild("VF_Training")
	if
		not face
		or (face.Instance.Parent ~= workspace:FindFirstChild("VF_Training") and face.Instance.Parent ~= range)
		or (face.Instance.Name ~= "Launch" and face.Instance.Name ~= "Landing")
		or face.Normal:Dot(dir) > -0.68
	then
		return false
	end
	local ledge = workspace:Raycast(face.Position + up * 4.5 + dir * 2.1, -up * 5, filter)
	if not ledge or ledge.Instance ~= face.Instance or ledge.Normal.Y < 0.95 then
		return false
	end
	local rise = ledge.Position.Y - feet.Y
	if rise < 1.6 or rise > 4.85 then
		return false
	end
	local target = ledge.Position + up * (height + 0.06)
	local start = root.CFrame
	local lift = up * (rise + 0.37)
	local size = Vector3.new(1.9, height + 1.6, 1.9)
	if
		workspace:Blockcast(start, size, lift, filter)
		or workspace:Blockcast(start + lift, size, target - start.Position - lift, filter)
	then
		return false
	end
	root.Anchored = true
	h:SetAttribute("VFMantle", workspace:GetServerTimeNow())
	h:SetAttribute("VFMode", "Mantle")
	task.spawn(function()
		local t = 0
		while t < 1 and root.Parent and h.Health > 0 do
			t = math.min(1, t + game:GetService("RunService").Heartbeat:Wait() / cfg.MantleTime)
			if not root.Parent or (root.Position - start.Position).Magnitude > 14 then
				break
			end
			local x = math.clamp((t - 0.38) / 0.62, 0, 1)
			local y = math.min(t / 0.52, 1)
			local nextFrame = start
				+ lift * (1 - (1 - y) ^ 2)
				+ (target - start.Position - lift) * (x * x * (3 - 2 * x))
			local step = nextFrame.Position - root.Position
			if step.Magnitude > 0.001 and workspace:Blockcast(root.CFrame, size, step, filter) then
				break
			end
			root.CFrame = nextFrame
		end
		if root.Parent then
			root.AssemblyLinearVelocity = Vector3.zero
			root.Anchored = false
		end
		h:SetAttribute("VFMantle", nil)
	end)
	return true
end
return mantle
