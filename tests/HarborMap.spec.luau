-- Offline geometry check. Pass a build tag to include all packaged blockers.
local dh = require("../src/shared/DeadHarbor")
local tag = require("@lune/process").args[1]
local halfX, halfZ = dh.width / 2, dh.depth / 2
local radius, height = 2, 6
local stride = dh.width + 1
local function cell(x, z)
	return (z + halfZ) * stride + x + halfX
end

-- Inflate each solid by half of a four-stud square. Cardinal steps never
-- slip diagonally through touching corners. No jumps or mantles assumed.
local blocked = {}
local function block(x, z, w, d)
	local dx, dz = w / 2 + radius, d / 2 + radius
	for i = math.max(-halfX, math.ceil(x - dx)), math.min(halfX, math.floor(x + dx)) do
		for j = math.max(-halfZ, math.ceil(z - dz)), math.min(halfZ, math.floor(z + dz)) do
			blocked[cell(i, j)] = true
		end
	end
end
for _, side in { -1, 1 } do
	block(side * halfX, 0, 1, dh.depth)
	block(0, side * halfZ, dh.width, 1)
end
for i, a in dh.cargo do
	assert(a[3] > 0 and a[4] > 0 and a[5] > 0, "Invalid size at cargo " .. i)
	assert(math.abs(a[1]) + a[3] / 2 < halfX and math.abs(a[2]) + a[4] / 2 < halfZ, "Cargo out of bounds " .. i)
	block(a[1], a[2], a[3], a[4])
end
for _, a in dh.crates do
	block(a[1], a[2], 5, 4.5)
end
assert(
	#dh.relays == 3 and dh.hold > 0 and dh.seconds > #dh.relays * dh.hold and dh.radius > radius,
	"Invalid relay rules"
)

if tag then
	assert(tag:match("^[%w_-]+$"), "Invalid local build tag")
	local fs = require("@lune/fs")
	local rb = require("@lune/roblox")
	local game = rb.deserializePlace(fs.readFile("places/DeadHarbor-" .. tag .. ".rbxl"))
	local world = game.Workspace
	local map = world.VF_Training
	assert(game.ReplicatedStorage:GetAttribute("VFMap") == "DeadHarbor", "Missing harbor opt-in")
	assert(map:GetAttribute("MapId") == "DeadHarbor" and map:GetAttribute("DEV_ONLY"), "Unexpected map root")
	local function at(p, x, y, z)
		assert((p.CFrame.Position - rb.Vector3.new(x, y, z)).Magnitude < 0.001, "Moved " .. p.Name)
	end
	local pad = world.SpawnLocation
	assert(pad.Anchored and pad.Neutral and pad.Enabled, "Invalid spawn")
	at(pad, dh.spawn[1], -0.1, dh.spawn[2])
	at(map.Deck, 0, -1.5, 0)
	assert(map.Deck.Size == rb.Vector3.new(dh.width, 3, dh.depth), "Deck dimensions changed")
	for i, relay in dh.relays do
		local marker = map["Relay" .. i]
		assert(not marker.CanCollide and not marker.CanQuery and marker.Anchored, "Invalid relay flags")
		assert(marker:GetAttribute("Label") == relay.name, "Relay must publish its name for signage")
		at(marker, relay.x, 0.012, relay.z)
	end
	local static = world:FindFirstChild("DH_Static")
	assert(static and static:FindFirstChild("SpawnDressing"), "Missing baked harbor dressing")
	local crates, seen = {}, {}
	for _, a in dh.crates do
		crates[cell(a[1], a[2])] = true
	end
	local counts = {}
	for _, p in map:GetDescendants() do
		if not p:IsA("BasePart") or p.Name:match("^Relay%d+$") then
			continue
		end
		local c, s = p.CFrame, p.Size
		assert(p.Anchored and p.CanCollide and p.CanQuery, "Invalid collision flags on " .. p.Name)
		assert(c.Rotation == rb.CFrame.identity, "Audit requires axis-aligned parts")
		counts[p.Name] = (counts[p.Name] or 0) + 1
		if p.Name == "Cargo" then
			local id = p:GetAttribute("Serial")
			local a = assert(dh.cargo[id], "Missing cargo serial")
			assert(not seen[id] and s == rb.Vector3.new(a[3], 11 * a[5], a[4]), "Wrong cargo " .. id)
			seen[id] = true
			at(p, a[1], s.Y / 2, a[2])
		elseif p.Name == "Landing" then
			local key = cell(c.X, c.Z)
			assert(crates[key] and s == rb.Vector3.new(5, 3.5, 4.5) and c.Y == 1.75, "Unexpected crate")
			crates[key] = nil
		end
		if c.Y - s.Y / 2 < height and c.Y + s.Y / 2 > 0 then
			block(c.X, c.Z, s.X, s.Z)
		end
	end
	assert(counts.WestCut == 1, "Missing overhead cargo at West Cut")
	assert(counts.Cargo == #dh.cargo and not next(crates), "Missing cover")
	assert(counts.Column == 16 and counts.Roof == 4 and counts.Fence == 4 and counts.Quay == 4, "Incomplete harbor")
end

local function route(start, goal)
	assert(start % 1 == 0 and goal % 1 == 0, "Route points must be on the one-stud grid")
	assert(not blocked[start] and not blocked[goal], "Spawn or relay lacks clearance")
	local queue = { start }
	local distance = { [start] = 0 }
	local index = 1
	while index <= #queue do
		local here = queue[index]
		if here == goal then
			return distance[here]
		end
		index += 1
		for _, step in { -1, 1, -stride, stride } do
			local to = here + step
			if not blocked[to] and not distance[to] then
				distance[to] = distance[here] + 1
				table.insert(queue, to)
			end
		end
	end
	error("Relay unreachable on foot")
end
assert(math.abs(dh.spawn[1]) < halfX and math.abs(dh.spawn[2]) < halfZ, "Spawn out of bounds")
local origin = cell(dh.spawn[1], dh.spawn[2])
local previous = origin
assert(route(cell(-89, 37), cell(-68, 37)) == 21, "West Cut is no longer a straight crossing")
for _, relay in dh.relays do
	assert(math.abs(relay.x) + dh.radius < halfX and math.abs(relay.z) + dh.radius < halfZ, "Relay outside deck")
	local target = cell(relay.x, relay.z)
	print(tag or "source", relay.name, "studs from spawn", route(origin, target), "leg", route(previous, target))
	previous = target
end
