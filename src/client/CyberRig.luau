--!strict
-- DEV_ONLY. Retarget local R15 orientations to the Cyber District art skeleton.
-- Distances are in the Blender rest pose, Y up, -Z forward, feet at the origin.
local v = Vector3.new
type Link = { name: string, parent: string, pivot: Vector3 }
local links: { Link } = {
	{ name = "LowerTorso", parent = "", pivot = v(0, 2.93, 0) },
	{ name = "UpperTorso", parent = "LowerTorso", pivot = v(0, 3.09, 0) },
	{ name = "Head", parent = "UpperTorso", pivot = v(0, 4.81, 0) },
}
for _, side in { "Left", "Right" } do
	local s = if side == "Left" then -1 else 1
	for _, chain in
		{
			{ { "UpperArm", 0.687, 4.31, 0 }, { "LowerArm", 0.84, 3.54, 0 }, { "Hand", 1, 2.72, -0.035 } },
			{ { "UpperLeg", 0.293, 2.764, 0 }, { "LowerLeg", 0.392, 1.56, -0.01 }, { "Foot", 0.47, 0.448, 0 } },
		}
	do
		local parent = if chain[1][1] == "UpperArm" then "UpperTorso" else "LowerTorso"
		for _, entry in chain do
			local name = side .. (entry[1] :: string)
			table.insert(links, {
				name = name,
				parent = parent,
				pivot = v((entry[2] :: number) * s, entry[3] :: number, entry[4] :: number),
			})
			parent = name
		end
	end
end
-- Menu-only standing idle. Builds each link from the floor transform with a
-- restrained weight shift and head turn; the field solver below stays untouched.
local idleAngles: { [string]: CFrame } = {
	LeftUpperLeg = CFrame.Angles(0.01, 0, 0.014),
	RightUpperLeg = CFrame.Angles(-0.006, 0, -0.012),
	LeftLowerLeg = CFrame.Angles(-0.016, 0, 0),
	RightLowerLeg = CFrame.Angles(0.01, 0, 0),
	LeftFoot = CFrame.Angles(0.006, 0, -0.014),
	RightFoot = CFrame.Angles(-0.004, 0, 0.012),
}
local function idle(frames: { [string]: CFrame }, floor: CFrame, breath: number, glance: number, inspect: number?)
	local pose: { [string]: CFrame } = {
		LowerTorso = CFrame.Angles(0, 0.012 + 0.006 * glance, 0.01 + 0.004 * breath),
		UpperTorso = CFrame.Angles(-0.055 + 0.014 * breath, -0.22 + 0.025 * glance, 0.03 + 0.006 * breath),
		Head = CFrame.Angles(0.025 - 0.23 * (inspect or 0), 0.24 + 0.11 * glance, -0.03),
	}
	for _, link in links do
		local parent = if link.parent == "" then floor else frames[link.parent]
		local turn = pose[link.name] or idleAngles[link.name] or CFrame.identity
		frames[link.name] = parent * CFrame.new(link.pivot) * turn * CFrame.new(-link.pivot)
	end
	return frames
end
local function solve(frames: { [string]: CFrame }, drivers: { [string]: BasePart }, pelvis: Vector3)
	for _, link in links do
		local position = if link.parent == "" then pelvis else frames[link.parent] * link.pivot
		frames[link.name] = CFrame.new(position) * drivers[link.name].CFrame.Rotation * CFrame.new(-link.pivot)
	end
end
-- Pose in authored space. Follow both hands through the same transition as the prop.
local function swing(axis: Vector3, target: Vector3)
	local n = axis:Cross(target)
	if n.Magnitude < 0.000001 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(n.Unit, axis:Angle(target))
end
local function carry(
	frames: { [string]: CFrame },
	alpha: number,
	prone: number,
	pack: boolean?,
	mount: CFrame?,
	reach: number?,
	freeArm: number?,
	sidearm: boolean?
): CFrame
	local back = frames.UpperTorso
	local shoulder = v(0, 4.31, 0)
	local torso = back * CFrame.new(shoulder) * CFrame.Angles(1.5 * prone, 0, 0) * CFrame.new(-shoulder)
	local holster = CFrame.new(0.03, 3.84, if pack then 1.065 else 0.594)
		* CFrame.Angles(0, 0, -0.81)
		* CFrame.Angles(0, math.pi / 2, 0)
	local equipped = mount or (CFrame.new(0.32, 4.16, -1.04) * CFrame.Angles(-0.16, 0.1, 0))
	if alpha > 0.001 then
		for _, side in { "Left", "Right" } do
			local weight = if side == "Left" then alpha * (1 - (freeArm or 0)) else alpha
			local s = if side == "Left" then -1 else 1
			local a, b, c = v(0.687 * s, 4.31, 0), v(0.84 * s, 3.54, 0), v(s, 2.72, -0.035)
			local exchange = reach or 0
			local target = equipped
				* (
					if sidearm and s == 1 then v(0.065, -0.113, 0.195)
						elseif sidearm then v(-0.143 - 0.06 * exchange, -0.146 - 0.28 * exchange, 0.022 + 0.10 * exchange)
						elseif s == 1
						then v(0.065, -0.266, 0.17)
						else v(-0.085 - 0.11 * exchange, -0.136 - 0.26 * exchange, -0.55 + 0.56 * exchange)
				)
			local wrist = target + equipped:VectorToWorldSpace(v(0.021 * s, -0.052, 0.238))
			local delta = wrist - a
			local dir = delta.Unit
			local len1, len2 = (b - a).Magnitude, (c - b).Magnitude
			local distance = math.clamp(delta.Magnitude, math.abs(len1 - len2) + 0.001, len1 + len2 - 0.001)
			wrist = a + dir * distance
			local along = (len1 ^ 2 - len2 ^ 2 + distance ^ 2) / (2 * distance)
			local pole = v(if s == 1 then 0.68 else -0.24, -1, 0)
			local elbow = a
				+ dir * along
				+ (pole - dir * dir:Dot(pole)).Unit * math.sqrt(math.max(0, len1 ^ 2 - along ^ 2))
			local function bend(segment: string, start: Vector3, origin: Vector3, rot: CFrame)
				local key = side .. segment
				local orientation = frames[key].Rotation:Lerp(torso.Rotation * rot, weight)
				frames[key] = CFrame.new(start) * orientation * CFrame.new(-origin)
			end
			bend("UpperArm", torso * a, a, swing(b - a, elbow - a))
			bend("LowerArm", frames[side .. "UpperArm"] * b, b, swing(c - b, wrist - elbow))
			bend("Hand", frames[side .. "LowerArm"] * c, c, swing(v(0, -0.23, -0.035), target - wrist))
		end
	end
	-- Route around the right shoulder rather than intersecting the jacket.
	local arc = CFrame.new(1.26, 4.15, 0.01) * CFrame.Angles(-0.43, -0.13, 0)
	local t = math.clamp(alpha, 0, 1)
	local mid = holster:Lerp(arc, t):Lerp(arc:Lerp(equipped, t), t)
	return back:Lerp(torso, t) * (mid + v(0.57 * math.sin(math.pi * t), 0, 0))
end
return { links = links, idle = idle, solve = solve, carry = carry }
