--!strict
local shared = game:GetService("ReplicatedStorage"):WaitForChild("shared")
local cfg = require(shared:WaitForChild("MovementConfig"))
local ledge = require(shared:WaitForChild("MantleProbe"))
local heartbeat = game:GetService("RunService").Heartbeat

local function mantle(h: Humanoid, dir: Vector3, active: () -> boolean): boolean
	local root, c = h.RootPart, h.Parent
	if not root or not c or root.Anchored or h.FloorMaterial == Enum.Material.Air or h.Health <= 0 then
		return false
	end
	local filter = RaycastParams.new()
	filter.FilterDescendantsInstances = { c }
	filter.RespectCanCollide = true
	local up = Vector3.yAxis
	local height = h.HipHeight + root.Size.Y / 2
	local feet = root.Position - up * height
	local top = ledge.find(workspace, feet, dir, filter)
	if not top then
		return false
	end
	local start = root.CFrame
	local target = top + up * (height + 0.06)
	local lift = up * (top.Y - feet.Y + 0.37)
	-- Axis-aligned sweep, independent of yaw. A rotated box used to clip
	-- the corner of the ledge when the player was already against it.
	local size = Vector3.new(1.6, height + 1.85, 1.6)
	local offset = up * (1.02 - height * 0.5)
	local origin = CFrame.new(start.Position + offset)
	local ahead = target - start.Position - lift
	if workspace:Blockcast(origin, size, lift, filter)
		or workspace:Blockcast(origin + lift, size, ahead, filter) then
		return false
	end
	-- A sweep alone cannot see parts that already intersect its starting box.
	local bounds = OverlapParams.new()
	bounds.FilterDescendantsInstances = { c }
	bounds.RespectCanCollide = true
	bounds.MaxParts = 1
	if #workspace:GetPartBoundsInBox(CFrame.new(target + offset), size, bounds) > 0 then
		return false
	end
	root.Anchored = true
	h:SetAttribute("VFMantle", workspace:GetServerTimeNow())
	h:SetAttribute("VFMode", "Mantle")
	task.spawn(function()
		local t = 0
		while t < 1 do
			t = math.min(1, t + heartbeat:Wait() / cfg.MantleTime)
			if not root.Parent or h.Health <= 0 or not active() or (root.Position - start.Position).Magnitude > 12 then
				break
			end
			local x = math.clamp((t - 0.4) / 0.6, 0, 1)
			local y = math.min(t / 0.5, 1)
			local nextFrame = start + lift * (1 - (1 - y) ^ 2) + ahead * (x * x * (3 - 2 * x))
			local step = nextFrame.Position - root.Position
			if step.Magnitude > 0.001 and workspace:Blockcast(CFrame.new(root.Position + offset), size, step, filter) then
				break
			end
			root.CFrame = nextFrame
		end
		if root.Parent and not h:GetAttribute("VFSpectating") then
			root.AssemblyLinearVelocity = Vector3.zero
			root.Anchored = false
		end
		h:SetAttribute("VFMantle", nil)
	end)
	return true
end
return mantle
