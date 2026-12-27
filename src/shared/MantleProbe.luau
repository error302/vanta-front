--!strict
-- Both ends cast against solid geometry. A request is only a direction.
local ledge = {}
local up = Vector3.yAxis
local reach = 3.45
local maxRise = 6.08

function ledge.approved(world: Workspace, part: BasePart): boolean
	if not part.Anchored or not part.CanCollide or not part.Parent then
		return false
	end
	if part.Name == "Cover" then
		return part.Parent == world:FindFirstChild("VF_Arena") and part.Size.Y <= maxRise
	end
	if part.Name ~= "Launch" and part.Name ~= "Landing" then
		return false
	end
	local range = world:FindFirstChild("VF_Practice")
	return part.Parent == world:FindFirstChild("VF_Training")
		or (range ~= nil and part.Parent == range:FindFirstChild("VF_Training"))
end

function ledge.find(world: Workspace, feet: Vector3, dir: Vector3, filter: RaycastParams): Vector3?
	if not (dir.Magnitude > 0.9 and dir.Magnitude < 1.1 and math.abs(dir.Y) < 0.05) then
		return nil
	end
	local forward = (dir * Vector3.new(1, 0, 1)).Unit
	local hit = world:Raycast(feet + up * 1.45, forward * reach, filter)
	if not hit or not ledge.approved(world, hit.Instance) or hit.Normal:Dot(forward) > -0.5 then
		return nil
	end
	local part = hit.Instance
	-- Move in from the face normal, not along the view ray. Diagonal approaches
	-- should catch the near lip instead of overshooting the side of a crate.
	local half = part.Size / 2
	if half.X < 1.25 or half.Z < 1.25 then
		return nil
	end
	local at = part.CFrame:PointToObjectSpace(hit.Position - hit.Normal * 1.72)
	local x = math.clamp(at.X, 1.2 - half.X, half.X - 1.2)
	local z = math.clamp(at.Z, 1.2 - half.Z, half.Z - 1.2)
	local top = part.CFrame:PointToWorldSpace(Vector3.new(x, half.Y, z))
	local rise = top.Y - feet.Y
	if not (rise >= 1.55 and rise <= maxRise) or ((top - feet) * Vector3.new(1, 0, 1)).Magnitude > reach + 2 then
		return nil
	end
	local support = world:Raycast(top + up * 0.6, -up * 0.9, filter)
	if not support or support.Instance ~= part or support.Normal.Y < 0.98 then
		return nil
	end
	return support.Position
end
return table.freeze(ledge)
