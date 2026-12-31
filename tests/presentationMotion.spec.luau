local rb = require("@lune/roblox")
local load = require("@lune/luau").load
local fs = require("@lune/fs")
local m = require("../src/shared/PresentationMotion")
local v, cf = rb.Vector3, rb.CFrame
local blocked = false
local world = {}
function world:Raycast(o, dir)
	if dir.Y == 0 then
		return if blocked then {} else nil
	end
	return { Position = v.new(o.X, 0, o.Z), Normal = v.yAxis }
end
local function unit(name)
	return load(
		fs.readFile("src/client/" .. name .. ".luau"),
		{ injectGlobals = true, environment = { Vector3 = v, CFrame = cf, workspace = world } }
	)()
end
local begin = unit("HarborFall")
local rig = unit("CyberRig")
local swing = unit("HarborMath").swing
local count = 0
for _, fps in { 20, 30, 60, 90, 120, 144 } do
	local last = 0
	local value = 0
	local frames = { ARC7 = cf.identity }
	rig.idle(frames, cf.identity, 0, 0)
	blocked = true
	assert(begin(frames, cf.identity, rig.links, swing, {}) == nil, "blocked lane")
	blocked = false
	local simulate = assert(begin(frames, cf.identity, rig.links, swing, {}))
	for i = 0, fps do
		local t = i / fps
		local current = m.replay(t)
		assert(current >= last and current <= 1.0001, "monotonic replay")
		last = current
		value = m.adapt(value, 0.16, 1 / fps)
		assert(value > 0 and value <= 0.16, "bounded exposure")
		local x, r = m.travel(t, 14, 0.5, 0.9)
		assert(math.abs(x) < 0.034 and r >= 0.65 and r <= 1, "bounded stride")
		assert(m.prepare(t, 12) == 0 and m.prepare(t, -34) >= 0 and m.prepare(t, -34) <= 1, "jump timing")
		simulate(1 / fps)
		for _, link in rig.links do
			local joint = frames[link.name] * link.pivot
			assert(joint.Y > 0.14 and joint.Magnitude < 7, link.name .. tostring(joint))
			count += 1
		end
	end
	local endPoint = frames.Head * v.new(0, 4.81, 0)
	print(fps, endPoint)
	assert(endPoint.Y < 1.55 and last > 0.999, "settle on floor")
end
assert(m.replay(1) - m.replay(0.9) < 0.05 and m.replay(0) == 0, "slow exit")
print(count, "flat ground joint samples passed")
