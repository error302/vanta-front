--!strict
-- Server-side movement reconciliation: bounded correction of client pose
-- reports against the server-authoritative pose. Pure math only; no Roblox
-- API. A client report is corrected when it deviates from the authoritative
-- pose by more than the tolerance; latency jitter inside the tolerance is
-- tolerated and never triggers a correction.
local MovementReconcile = {}

-- Tolerances. PositionTolerance is in studs, AimTolerance is in radians.
MovementReconcile.PositionTolerance = 4
MovementReconcile.AimTolerance = math.rad(12)
-- Pose reports older than this are stale and are never corrected to.
MovementReconcile.LatencyTolerance = 0.25
-- Extra movement budget above the speed cap (studs/sec) before a horizontal
-- correction triggers. Covers acceleration spikes, slide/dive burst and
-- network jitter without permitting teleport-speed travel.
MovementReconcile.SpeedMargin = 6

-- Fail closed on anything that is not a vector of finite numbers.
local function isVector(value: any): boolean
	if type(value) ~= "table" and type(value) ~= "userdata" then
		return false
	end
	local x, y, z = value.X, value.Y, value.Z
	return type(x) == "number" and type(y) == "number" and type(z) == "number"
end

local function hasNaN(value: any): boolean
	if not isVector(value) then
		return true
	end
	return value.X ~= value.X or value.Y ~= value.Y or value.Z ~= value.Z
end

local function vectorLength(value: any): number
	local x, y, z = value.X, value.Y, value.Z
	return math.sqrt(x * x + y * y + z * z)
end

-- Distance between two positions in studs. Returns nil for missing values
-- and for NaN components so callers fail closed.
function MovementReconcile.Distance(a: Vector3?, b: Vector3?): number?
	if not isVector(a) or not isVector(b) or hasNaN(a) or hasNaN(b) then
		return nil
	end
	local dx = a.X - b.X
	local dy = a.Y - b.Y
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Horizontal distance on the XZ plane (studs). Ignores vertical fall so
-- normal gravity does not trigger position correction. Returns nil for
-- missing values and for NaN components so callers fail closed.
function MovementReconcile.HorizontalDistance(a: Vector3?, b: Vector3?): number?
	if not isVector(a) or not isVector(b) or hasNaN(a) or hasNaN(b) then
		return nil
	end
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Maximum horizontal displacement allowed over dt seconds at speedCap
-- studs/sec, with a one-time position tolerance and a latency budget.
-- Returns nil for invalid inputs so callers fail closed (no correction).
function MovementReconcile.MaxHorizontalDisplacement(speedCap: number?, dt: number?): number?
	if type(speedCap) ~= "number" or type(dt) ~= "number" then
		return nil
	end
	if speedCap ~= speedCap or dt ~= dt or dt < 0 or speedCap < 0 then
		return nil
	end
	local rate = speedCap + MovementReconcile.SpeedMargin
	return rate * dt + MovementReconcile.PositionTolerance + rate * MovementReconcile.LatencyTolerance
end

-- Angle between two direction vectors in radians, in [0, pi]. Returns nil
-- for missing values, NaN components, or zero-length vectors.
function MovementReconcile.Angle(a: Vector3?, b: Vector3?): number?
	if not isVector(a) or not isVector(b) or hasNaN(a) or hasNaN(b) then
		return nil
	end
	local aLength = vectorLength(a)
	local bLength = vectorLength(b)
	if not (aLength > 0) or not (bLength > 0) then
		return nil
	end
	local dot = a.X * b.X + a.Y * b.Y + a.Z * b.Z
	local cosine = dot / (aLength * bLength)
	if cosine ~= cosine then
		return nil
	end
	return math.acos(math.clamp(cosine, -1, 1))
end

-- Shortest angular difference between two heading values (radians), in
-- [0, pi]. Returns nil for missing or NaN values.
function MovementReconcile.YawAngle(a: number?, b: number?): number?
	if type(a) ~= "number" or type(b) ~= "number" then
		return nil
	end
	if a ~= a or b ~= b then
		return nil
	end
	local delta = (b - a) % (math.pi * 2)
	if delta > math.pi then
		delta = delta - math.pi * 2
	end
	return math.abs(delta)
end

-- True only when the measured deviation exceeds the tolerance. nil, NaN
-- and negative tolerances fail closed to false.
function MovementReconcile.ShouldCorrect(deviation: number?, tolerance: number?): boolean
	if type(deviation) ~= "number" or type(tolerance) ~= "number" then
		return false
	end
	if deviation ~= deviation or tolerance ~= tolerance then
		return false
	end
	if tolerance < 0 then
		return false
	end
	return deviation > tolerance
end

return MovementReconcile
