-- DEV_ONLY. Offline checks for the pure rig and reflection geometry.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local v = rb.Vector3.new
local cf = rb.CFrame.new
local source = fs.readFile("src/client/HarborMath.luau")
local factory = luau.load("return function(Vector3, CFrame)\n" .. source .. "\nend")()
local math3d = factory(rb.Vector3, rb.CFrame)
local count = 0
local function check(ok, label)
	assert(ok, label)
	count += 1
end
local function finite(x)
	return x == x and x ~= math.huge and x ~= -math.huge
end
local function vfinite(a)
	return finite(a.X) and finite(a.Y) and finite(a.Z)
end
local function cfinite(c)
	return vfinite(c.Position)
		and vfinite(c:VectorToWorldSpace(v(1, 0, 0)))
		and vfinite(c:VectorToWorldSpace(v(0, 1, 0)))
		and vfinite(c:VectorToWorldSpace(v(0, 0, 1)))
end
local function near(a, b, eps)
	return math.abs(a - b) <= (eps or 0.00001)
end
local function vnear(a, b, eps)
	return (a - b).Magnitude <= (eps or 0.00001)
end
local function sameRotation(a, b, eps)
	for _, axis in { v(1, 0, 0), v(0, 1, 0), v(0, 0, 1) } do
		if not vnear(a:VectorToWorldSpace(axis), b:VectorToWorldSpace(axis), eps) then
			return false
		end
	end
	return true
end

-- swing: zero, parallel and opposite inputs stay finite; non-unit inputs rotate directions.
local ident = rb.CFrame.identity
check(sameRotation(math3d.swing(v(0, 0, 0), v(1, 2, 3)), ident), "zero from must be identity")
check(sameRotation(math3d.swing(v(1, 2, 3), v(0, 0, 0)), ident), "zero to must be identity")
check(sameRotation(math3d.swing(v(0, 0, 0), v(0, 0, 0)), ident), "zero pair must be identity")
local bind = v(0.099, -1.204, -0.01)
check(sameRotation(math3d.swing(bind, bind * 0.25), ident), "parallel non-unit swing must be identity")
check(sameRotation(math3d.swing(bind * 4, bind), ident), "parallel scaled swing must be identity")
local flipX = math3d.swing(v(1, 0, 0), v(-2, 0, 0))
check(cfinite(flipX), "opposite x swing must be finite")
check(vnear(flipX:VectorToWorldSpace(v(1, 0, 0)), v(-1, 0, 0), 0.00001), "opposite x swing maps x to -x")
local flipY = math3d.swing(v(0, 2, 0), v(0, -5, 0))
check(cfinite(flipY), "opposite y swing must be finite")
check(vnear(flipY:VectorToWorldSpace(v(0, 1, 0)), v(0, -1, 0), 0.00001), "opposite y swing maps y to -y")
local from, to = v(0.099, -1.204, -0.01), v(-0.3, -1.0, -0.6)
local raw = math3d.swing(from, to)
local unit = math3d.swing(from.Unit * 5, to.Unit * 0.2)
check(cfinite(raw), "raw swing must be finite")
check(vnear(raw:VectorToWorldSpace(from.Unit), to.Unit, 0.00001), "swing must map from direction to to direction")
check(sameRotation(raw, unit, 0.00001), "swing must ignore vector magnitudes")

-- leg: reachable targets preserve both bone lengths and point joints at the solve.
local A, B, C = v(0.293, 2.764, 0), v(0.392, 1.56, -0.01), v(0.47, 0.448, 0)
local upperLen, lowerLen = (B - A).Magnitude, (C - B).Magnitude
local floor = cf(10, 0, -5) * rb.CFrame.Angles(0, 0.7, 0)
local turn = rb.CFrame.Angles(-0.1, -0.08, 0.02)
local hip = v(0.293, 2.63, 0)
local ankle = C + v(-0.2, 0.05, 0)
local upper, lower, foot, knee, reach = math3d.leg(floor, hip, ankle, v(0.12, 0, -1), A, B, C, turn)
check(cfinite(upper) and cfinite(lower) and cfinite(foot), "finite leg frames")
check(vfinite(knee) and vfinite(reach), "finite knee and reach")
check(vnear(upper:PointToWorldSpace(A), floor:PointToWorldSpace(hip)), "upper bind joint lands on hip")
check(vnear(lower:PointToWorldSpace(B), floor:PointToWorldSpace(knee)), "lower bind joint lands on knee")
check(vnear(foot:PointToWorldSpace(C), floor:PointToWorldSpace(reach)), "foot bind joint lands on reach")
check(near((knee - hip).Magnitude, upperLen, 0.00001), "upper leg length preserved")
check(near((reach - knee).Magnitude, lowerLen, 0.00001), "lower leg length preserved")
check(
	vnear(upper:VectorToWorldSpace(B - A), floor:VectorToWorldSpace(knee - hip)),
	"upper mesh must face the solved upper bone"
)
check(
	vnear(lower:VectorToWorldSpace(C - B), floor:VectorToWorldSpace(reach - knee)),
	"lower mesh must face the solved lower bone"
)
check(
	vnear(foot:VectorToWorldSpace(v(1, 0, 0)), floor:VectorToWorldSpace(turn:VectorToWorldSpace(v(1, 0, 0))), 0.00001),
	"foot turn must compose with the floor"
)
local _, _, _, kx, rx = math3d.leg(cf(), A, A + v(0, 0, -1.2), v(0, 0, -1), A, B, C, ident)
check(vnear(rx, A + v(0, 0, -1.2)), "z-degenerate pole keeps the reach")
check(vfinite(kx) and near((kx - A).Magnitude, upperLen, 0.00001), "z-degenerate pole solves a finite knee")
local perpZ = (kx - A) - v(0, 0, -1) * ((kx - A):Dot(v(0, 0, -1)))
check(
	vfinite(perpZ) and perpZ.Magnitude > 0.001 and near(perpZ:Dot(v(0, 0, -1)), 0, 0.00001),
	"pole fallback is perpendicular"
)

local sx, sy, sz = v(0, 0, 0), v(-1, 0, 0), v(-2, 0, 0)
local xup, xlow, xfoot, xknee, xreach = math3d.leg(cf(), sx, v(1.2, 0, 0), v(1, 0, 0), sx, sy, sz, ident)
check(cfinite(xup) and cfinite(xlow) and cfinite(xfoot), "x-degenerate pole frames finite")
check(vfinite(xknee) and vfinite(xreach), "x-degenerate pole solve finite")
check(near((xreach - sx).Magnitude, 1.2, 0.00001), "x-degenerate pole keeps the reach")
check(near((xknee - sx).Magnitude, 1, 0.00001), "x-degenerate pole solves a finite knee")
check(vnear(xup:VectorToWorldSpace(sy - sx), xknee - sx), "x-degenerate upper bone must face the knee")

local zup, zlow, zfoot, zknee, zreach = math3d.leg(cf(), A, A, v(0.12, 0, -1), A, B, C, ident)
check(cfinite(zup) and cfinite(zlow) and cfinite(zfoot), "zero reach frames finite")
check(vfinite(zknee) and vfinite(zreach), "zero reach solve finite")
check(vnear(zreach, A + v(0, -0.5, 0)), "zero reach clamps to the minimum 0.5")
local far = A + v(0, -10, 0)
local fup, flow, ffoot, fknee, freach = math3d.leg(cf(), A, far, v(0.12, 0, -1), A, B, C, ident)
check(cfinite(fup) and cfinite(flow) and cfinite(ffoot), "long reach frames finite")
check(vfinite(fknee) and vfinite(freach), "long reach solve finite")
check(vnear(freach, A + v(0, -1, 0) * (upperLen + lowerLen - 0.001)), "long reach clamps to the leg extent")

-- Sweep the real stride cycle over headings, floor rotations and speeds; no branch may emit NaN.
local samples = 0
for _, heading in { v(0, 0, 1), v(0, 0, -1), v(1, 0, 0), v(-1, 0, 0), v(0.7, 0, 0.7) } do
	local cycle = 3.44 / (1 + 1.75 * math.abs(heading.X))
	for step = 0, 31 do
		local stride = step / 32
		for _, sign in { -1, 1 } do
			local phase = (stride + (if sign < 0 then 0 else 0.5)) % 1
			local u = math.max(0, 2 * phase - 1)
			local reachValue = cycle * (if phase < 0.5 then 0.25 - phase else -0.25 + 0.5 * u * u * (3 - 2 * u))
			local a, b, c = v(0.293 * sign, 2.764, 0), v(0.392 * sign, 1.56, -0.01), v(0.47 * sign, 0.448, 0)
			local sway = math.sin(stride * 2 * math.pi)
			local bodyFrame = floor * cf(0.046 * sway, -0.14 - 0.054 * math.cos(4 * math.pi * stride), 0)
			local sampleAnkle = c + heading * (reachValue * 1.0) + v(0, 0.27 * math.sin(math.pi * u), 0.09 * sign)
			local sampleHip = floor:PointToObjectSpace(bodyFrame:PointToWorldSpace(a))
			local lu, ll, lf, lk = math3d.leg(
				floor,
				sampleHip,
				sampleAnkle,
				v(0.12 * sign, 0, -1),
				a,
				b,
				c,
				rb.CFrame.Angles(-0.19 * math.sin(math.pi * u), -0.08 * sign, 0)
			)
			samples += 1
			check(cfinite(lu) and cfinite(ll) and cfinite(lf) and vfinite(lk), "stride sweep finite " .. samples)
		end
	end
end

-- mirror: surface point lies on the eye-to-reflected-lamp line and never divides by zero.
local center, axis, length = math3d.mirror(v(5, 4, 8), v(10, 6, 2))
local expectedAxis = v(5, 0, -6) / math.sqrt(61)
check(vnear(center, v(7, 0, 5.6)), "mirror intersection point")
check(vnear(axis, expectedAxis), "mirror axis points from eye toward lamp")
check(near(length, math.sqrt(61)), "mirror horizontal length")
check(near(center.Y, 0), "mirror point lies on the wet plane")
local reverseCenter = math3d.mirror(v(10, 6, 2), v(5, 4, 8))
check(vnear(center, reverseCenter), "mirror point is symmetric in eye and lamp")
local c2, a2, l2 = math3d.mirror(v(0, 6, 0), v(3, 1, 4))
check(vnear(c2, v(18 / 7, 0, 24 / 7)), "mirror intersection obeys eye and lamp heights")
check(vnear(a2, v(3, 0, 4) / 5) and near(l2, 5), "mirror direction and length")
local levelCenter, levelAxis, levelLength = math3d.mirror(v(1, 0, 1), v(4, 0, 5))
check(vnear(levelCenter, v(1, 0, 1)), "level eye and lamp fall back to the eye projection")
check(vfinite(levelCenter) and vfinite(levelAxis) and finite(levelLength), "level mirror finite")
local aboveCenter, aboveAxis, aboveLength = math3d.mirror(v(2, 10, 2), v(2, 2, 2))
check(vnear(aboveCenter, v(2, 0, 2)), "vertical mirror keeps the eye projection")
check(vnear(aboveAxis, v(0, 0, 0)) and near(aboveLength, 0), "vertical mirror has no horizontal axis")
local belowCenter, belowAxis = math3d.mirror(v(0, -1, 0), v(2, 5, 0))
check(vnear(belowCenter, v(0, 0, 0)), "below-plane eye clamps to its projection")
check(vfinite(belowCenter) and vfinite(belowAxis), "below-plane mirror finite")

print(string.format("Harbor math: %d checks across swing, two-bone leg, %d stride samples and mirror", count, samples))
