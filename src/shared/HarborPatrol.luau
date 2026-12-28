--!strict
-- DEV_ONLY. Authored patrol routes for the three solo opponents.
-- `route` and `fallback` are fixed walkable points checked against cargo,
-- crates and bay columns. Every lane uses the authored route with the
-- encounter brain; the legacy sine position is removed.
local patrol = {}

patrol.lanes = {
	{
		id = "op_nova",
		x = 55,
		z = 22,
		span = 8,
		speed = 0.64,
		encounter = true,
		center = { x = 55, z = 17 },
		patrolSpeed = 8.0,
		repositionSpeed = 13.0,
		noticeRange = 52,
		-- Use Encounter.Tuning burstShots/damage so the first Quay burst is readable.
		advanceCover = true,
		route = {
			{ x = 55, z = 25.2 },
			{ x = 60.8, z = 22.8 },
			{ x = 63.2, z = 17 },
			{ x = 60.8, z = 11.2 },
			{ x = 55, z = 8.8 },
			{ x = 49.2, z = 11.2 },
			{ x = 46.8, z = 17 },
			{ x = 49.2, z = 22.8 },
		},
		fallback = { x = 55, z = 4 },
	},
	{
		id = "op_kifaru",
		x = 10,
		z = 3,
		span = 7,
		speed = 0.76,
		encounter = true,
		center = { x = 0, z = 0 },
		patrolSpeed = 8.8,
		repositionSpeed = 14.0,
		noticeRange = 50,
		-- Break aim for a short lateral move on entry, then contest the link.
		commitTime = 1.05,
		commitRadius = 16,
		route = {
			{ x = 8, z = 5 },
			{ x = 9, z = -5 },
			{ x = 0, z = -11 },
			{ x = -9, z = -5 },
			{ x = -8, z = 4 },
			{ x = 0, z = 8 },
		},
		fallback = { x = 12, z = -16 },
	},
	{
		id = "op_echo",
		x = 0,
		z = -61,
		span = 10,
		speed = 0.53,
		encounter = true,
		center = { x = 0, z = -55 },
		patrolSpeed = 7.4,
		repositionSpeed = 12.2,
		noticeRange = 50,
		-- North Shed recovery window: after a reposition the bot holds an
		-- extra pause before its next telegraph.
		recoveryWindow = 1.6,
		route = {
			{ x = 10, z = -60 },
			{ x = 0, z = -67 },
			{ x = -10, z = -61 },
			{ x = -9, z = -51 },
			{ x = 0, z = -45 },
			{ x = 9, z = -50 },
		},
		fallback = { x = 4, z = -70 },
	},
}

function patrol.routeLength(lane: any): number
	local total = 0
	for i, point in lane.route do
		local nextPoint = lane.route[i % #lane.route + 1]
		total += math.sqrt((nextPoint.x - point.x) ^ 2 + (nextPoint.z - point.z) ^ 2)
	end
	return total
end

-- Deterministic point along the closed authored route at time t.
function patrol.routePosition(i: number, t: number): (number, number)
	local lane = patrol.lanes[i]
	local total = patrol.routeLength(lane)
	local distance = (t * lane.patrolSpeed) % total
	for j, point in lane.route do
		local nextPoint = lane.route[j % #lane.route + 1]
		local length = math.sqrt((nextPoint.x - point.x) ^ 2 + (nextPoint.z - point.z) ^ 2)
		if distance <= length then
			local u = if length > 0 then distance / length else 0
			return point.x + (nextPoint.x - point.x) * u, point.z + (nextPoint.z - point.z) * u
		end
		distance -= length
	end
	return lane.route[1].x, lane.route[1].z
end

local function boxes(map: any, margin: number): { any }
	local list = {}
	for _, a in map.cargo do
		table.insert(list, { name = "Cargo", x = a[1], z = a[2], hx = a[3] / 2 + margin, hz = a[4] / 2 + margin })
	end
	for _, a in map.crates do
		table.insert(list, { name = "Crate", x = a[1], z = a[2], hx = 2.5 + margin, hz = 2.25 + margin })
	end
	for _, bay in map.bays do
		local x, z, w, d = bay[1], bay[2], bay[3], bay[4]
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				table.insert(list, {
					name = "Column",
					x = x + sx * (w / 2 - 1),
					z = z + sz * (d / 2 - 1),
					hx = 0.5 + margin,
					hz = 0.5 + margin,
				})
			end
		end
	end
	return list
end

function patrol.obstacles(map: any, margin: number): { any }
	return boxes(map, margin)
end

local function segmentHitsBox(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	cx: number,
	cz: number,
	hx: number,
	hz: number
): boolean
	local dx, dz = bx - ax, bz - az
	local t0, t1 = 0, 1
	if math.abs(dx) < 1e-9 then
		if ax < cx - hx or ax > cx + hx then
			return false
		end
	else
		local u0, u1 = (cx - hx - ax) / dx, (cx + hx - ax) / dx
		if u0 > u1 then
			u0, u1 = u1, u0
		end
		t0, t1 = math.max(t0, u0), math.min(t1, u1)
		if t0 > t1 then
			return false
		end
	end
	if math.abs(dz) < 1e-9 then
		if az < cz - hz or az > cz + hz then
			return false
		end
	else
		local u0, u1 = (cz - hz - az) / dz, (cz + hz - az) / dz
		if u0 > u1 then
			u0, u1 = u1, u0
		end
		t0, t1 = math.max(t0, u0), math.min(t1, u1)
		if t0 > t1 then
			return false
		end
	end
	return true
end

-- Pure segment-vs-inflated-box test shared by tests and route authoring.
function patrol.segmentClear(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	map: any,
	margin: number?
): (boolean, string?)
	local reach = margin or 1.1
	for _, box in boxes(map, reach) do
		if segmentHitsBox(ax, az, bx, bz, box.x, box.z, box.hx, box.hz) then
			return false, box.name
		end
	end
	return true, nil
end

-- Validates every route edge, every fallback link and the loop closure.
function patrol.routeClear(lane: any, map: any, margin: number?): (boolean, string?)
	local route = lane.route
	for i, point in route do
		local nextPoint = route[i % #route + 1]
		local ok, blocker = patrol.segmentClear(point.x, point.z, nextPoint.x, nextPoint.z, map, margin)
		if not ok then
			return false, string.format("%s edge %d->%d hit %s", lane.id, i, i % #route + 1, blocker)
		end
	end
	local nearest, best = route[1], math.huge
	for _, point in route do
		local d = (point.x - lane.fallback.x) ^ 2 + (point.z - lane.fallback.z) ^ 2
		if d < best then
			nearest, best = point, d
		end
	end
	local ok, blocker = patrol.segmentClear(lane.fallback.x, lane.fallback.z, nearest.x, nearest.z, map, margin)
	if not ok then
		return false, string.format("%s fallback link hit %s", lane.id, blocker)
	end
	return true, nil
end

return patrol
