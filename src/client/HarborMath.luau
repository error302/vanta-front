--!strict
-- DEV_ONLY. Pure rig and reflection geometry. No services so offline checks can drive it.
local v, cf = Vector3.new, CFrame.new

-- Rotate one direction onto another. Magnitudes are ignored so callers can pass
-- raw bone segments; zero, parallel and opposite inputs all return finite frames.
local function swing(from: Vector3, to: Vector3): CFrame
	local lengthFrom, lengthTo = from.Magnitude, to.Magnitude
	if lengthFrom < 0.000001 or lengthTo < 0.000001 then
		return CFrame.identity
	end
	local unitFrom, unitTo = from / lengthFrom, to / lengthTo
	local axis = unitFrom:Cross(unitTo)
	if axis.Magnitude < 0.000001 then
		if unitFrom:Dot(unitTo) > 0 then
			return CFrame.identity
		end
		axis = unitFrom:Cross(v(1, 0, 0))
		if axis.Magnitude < 0.000001 then
			axis = unitFrom:Cross(v(0, 0, 1))
		end
		return CFrame.fromAxisAngle(axis.Unit, math.pi)
	end
	local angle = math.acos(math.clamp(unitFrom:Dot(unitTo), -1, 1))
	return CFrame.fromAxisAngle(axis.Unit, angle)
end

-- Two-bone solve in floor space. A zero-length target or a pole parallel to the
-- leg falls back to a fixed perpendicular so no branch can return NaN.
local function leg(
	floor: CFrame,
	hip: Vector3,
	ankle: Vector3,
	pole: Vector3,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	turn: CFrame
): (CFrame, CFrame, CFrame, Vector3, Vector3)
	local delta = ankle - hip
	local upper, lower = (b - a).Magnitude, (c - b).Magnitude
	local distance = delta.Magnitude
	local d = math.clamp(distance, 0.5, upper + lower - 0.001)
	local axis = if distance > 0.000001 then delta / distance else v(0, -1, 0)
	local along = (upper * upper - lower * lower + d * d) / (2 * d)
	local bend = pole - axis * axis:Dot(pole)
	if bend.Magnitude < 0.000001 then
		bend = axis:Cross(v(1, 0, 0))
		if bend.Magnitude < 0.000001 then
			bend = axis:Cross(v(0, 0, 1))
		end
	end
	local knee = hip + axis * along + bend.Unit * math.sqrt(math.max(0, upper * upper - along * along))
	local reach = hip + axis * d
	return floor * cf(hip) * swing(b - a, knee - hip) * cf(-a),
		floor * cf(knee) * swing(c - b, reach - knee) * cf(-b),
		floor * cf(reach) * turn * cf(-c),
		knee,
		reach
end

-- Mirror a lamp in the wet plane y = 0. Returns the surface point, the unit
-- horizontal direction from the eye toward the lamp and that horizontal length.
local function mirror(eye: Vector3, lamp: Vector3): (Vector3, Vector3, number)
	local flat = v(1, 0, 1)
	local delta = (lamp - eye) * flat
	local length = delta.Magnitude
	local axis = if length > 0.000001 then delta / length else v(0, 0, 0)
	local vertical = eye.Y + lamp.Y
	local t = if vertical > 0.000001 then math.clamp(eye.Y / vertical, 0, 1) else 0
	local center = eye * flat + delta * t
	return center, axis, length
end

return { swing = swing, leg = leg, mirror = mirror }
