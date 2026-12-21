-- Authored route geometry: legacy sine lanes remain clear AND every authored
-- route edge, fallback link and pad clearance is verified.
local patrol = require("../src/shared/HarborPatrol")
local map = require("../src/shared/DeadHarbor")
local roster = require("../src/shared/MenuData")
local seen = {}
for i, lane in patrol.lanes do
	assert(not seen[lane.id] and roster.Operator(lane.id), "Lane id must be unique and in the roster")
	seen[lane.id] = true
	for frame = 0, 900 do
		local x, z = patrol.position(i, frame / 10)
		for _, box in map.cargo do
			assert(math.abs(x - box[1]) > box[3] / 2 + 1.1 or math.abs(z - box[2]) > box[4] / 2 + 1.1, lane.id)
		end
		for _, box in map.crates do
			assert(math.abs(x - box[1]) > 3.6 or math.abs(z - box[2]) > 3.35, lane.id)
		end
	end
	assert(lane.encounter ~= nil, "Lane needs an encounter flag")
	assert(#lane.route >= 4, lane.id .. " needs an authored route")
	assert(lane.fallback and lane.center, lane.id .. " needs a fallback and pad center")
	for _, point in lane.route do
		for _, box in map.cargo do
			assert(
				math.abs(point.x - box[1]) > box[3] / 2 + 1.1 or math.abs(point.z - box[2]) > box[4] / 2 + 1.1,
				lane.id .. " waypoint inside cargo"
			)
		end
		for _, box in map.crates do
			assert(
				math.abs(point.x - box[1]) > 3.6 or math.abs(point.z - box[2]) > 3.35,
				lane.id .. " waypoint near crate"
			)
		end
	end
	local ok, blocker = patrol.routeClear(lane, map, 1.1)
	assert(ok, blocker or (lane.id .. " route blocked"))
	-- Sweep the full authored loop and its fallback link against all boxes.
	local n = #lane.route
	for i = 1, n do
		local a = lane.route[i]
		local b = lane.route[i % n + 1]
		for step = 0, 20 do
			local u = step / 20
			local x, z = a.x + (b.x - a.x) * u, a.z + (b.z - a.z) * u
			local clear, hit = patrol.segmentClear(x, z, x, z, map, 1.1)
			assert(clear, lane.id .. " route sample hit " .. tostring(hit))
			-- Stay out of the capture radius so bots never stand on the active pad.
			local padDist = math.sqrt((x - lane.center.x) ^ 2 + (z - lane.center.z) ^ 2)
			assert(padDist >= map.radius + 1, lane.id .. " route enters capture radius")
		end
	end
	for frame = 0, 600 do
		local x, z = patrol.routePosition(i, frame / 10)
		local clear, hit = patrol.segmentClear(x, z, x, z, map, 1.1)
		assert(clear, lane.id .. " routePosition sample hit " .. tostring(hit))
	end
end
assert(patrol.lanes[1].id == "op_nova" and patrol.lanes[1].encounter == true, "Quay encounter must be enabled")
assert(#patrol.lanes == 3, "Expected three patrol lanes")

-- Optional packaged-geometry sweep: pass a BuildHarbor tag to also check the
-- authored routes and fallback links against every baked collision solid.
local tag = require("@lune/process").args[1]
if tag then
	assert(tag:match("^[%w_-]+$"), "Invalid local build tag")
	local fs = require("@lune/fs")
	local rb = require("@lune/roblox")
	local game = rb.deserializePlace(fs.readFile("places/DeadHarbor-" .. tag .. ".rbxl"))
	local baked = {}
	for _, p in game.Workspace.VF_Training:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.CFrame.Y + p.Size.Y / 2 > 0 and p.CFrame.Y - p.Size.Y / 2 < 6 then
			assert(p.CFrame.Rotation == rb.CFrame.identity, "Sweep requires axis-aligned geometry")
			table.insert(baked, { name = p.Name, x = p.CFrame.X, z = p.CFrame.Z, hx = p.Size.X / 2, hz = p.Size.Z / 2 })
		end
	end
	assert(#baked >= #map.cargo, "Missing packaged obstacles")
	local MARGIN = 1.0
	local function hits(ax, az, bx, bz, box)
		local t0, t1 = 0, 1
		local dx, dz = bx - ax, bz - az
		for axis = 1, 2 do
			local a, delta, c, h
			if axis == 1 then
				a, delta, c, h = ax, dx, box.x, box.hx + MARGIN
			else
				a, delta, c, h = az, dz, box.z, box.hz + MARGIN
			end
			if math.abs(delta) < 1e-9 then
				if a < c - h or a > c + h then
					return false
				end
			else
				local u0, u1 = (c - h - a) / delta, (c + h - a) / delta
				if u0 > u1 then
					u0, u1 = u1, u0
				end
				t0, t1 = math.max(t0, u0), math.min(t1, u1)
				if t0 > t1 then
					return false
				end
			end
		end
		return true
	end
	local function clear(ax, az, bx, bz)
		for _, box in baked do
			if hits(ax, az, bx, bz, box) then
				return false, box.name
			end
		end
		return true, nil
	end
	for _, lane in patrol.lanes do
		local n = #lane.route
		for i = 1, n do
			local a, b = lane.route[i], lane.route[i % n + 1]
			local ok, hit = clear(a.x, a.z, b.x, b.z)
			assert(ok, string.format("%s edge %d->%d blocked by baked %s", lane.id, i, i % n + 1, tostring(hit)))
		end
		local nearest, best = lane.route[1], math.huge
		for _, point in lane.route do
			local d = (point.x - lane.fallback.x) ^ 2 + (point.z - lane.fallback.z) ^ 2
			if d < best then
				nearest, best = point, d
			end
		end
		local ok, hit = clear(lane.fallback.x, lane.fallback.z, nearest.x, nearest.z)
		assert(ok, string.format("%s fallback link blocked by baked %s", lane.id, tostring(hit)))
	end
	print(tag, #baked, "baked solids checked against 3 authored loops and fallback links")
end
print("Harbor roster, 3 x 901 legacy patrol samples and 3 authored routes clear of cargo, crates and columns")
