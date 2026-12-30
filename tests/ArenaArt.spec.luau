local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local args = require("@lune/process").args
local layout = require("../src/shared/ArenaLayout")
local dh = require("../src/shared/DeadHarbor")
local maps = require("../src/shared/MapRotationConfig")
local build = require("@lune/luau").load(fs.readFile("src/shared/ArenaScenery.luau"), { environment = rb })()
local landmarks = require("@lune/luau").load(fs.readFile("src/shared/ArenaLandmarks.luau"), { environment = rb })()
local v = rb.Vector3.new
local export = args[2] == "export"
if export and not fs.isDir("places/map-art-work") then
	fs.writeDir("places/map-art-work")
end
local function pack(root, parts)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local size = p.Size
			local cf = p.CFrame
			table.insert(parts, {
				p.Name,
				{ size.X, size.Y, size.Z },
				{ cf:GetComponents() },
				p.Color:ToHex(),
				p.Material.Name,
				if p:IsA("Part") then p.Shape.Name else p.ClassName,
				p:GetAttribute("Inscription") or "",
				p:GetAttribute("Ink") or "",
				p.Transparency,
			})
		end
	end
end
-- Flood a one-stud grid with four-stud-wide clearance around solid cover.
-- Every team arrival and objective must be reachable without jumping.
local function checkRoutes(id)
	local half, depth = layout.dimensions(id)
	local function key(x, z)
		return (x + half) + (2 * half + 1) * (z + depth)
	end
	local blocked = {}
	local covers = 0
	layout.solids(id, function(name, x, _, z, w, _, d)
		if name ~= "Cover" and name ~= "Partition" then
			return
		end
		if name == "Cover" then
			covers += 1
		end
		for i = math.floor(x - w / 2 - 2) + 1, math.ceil(x + w / 2 + 2) - 1 do
			for j = math.floor(z - d / 2 - 2) + 1, math.ceil(z + d / 2 + 2) - 1 do
				blocked[key(i, j)] = true
			end
		end
	end)
	assert(covers == 2 * #layout.get(id).blocks, id .. " cover count")
	local queue, visited = {}, {}
	local function visit(x, z)
		if math.abs(x) > half - 3 or math.abs(z) > depth - 3 then
			return
		end
		local k = key(x, z)
		if visited[k] or blocked[k] then
			return
		end
		visited[k] = true
		table.insert(queue, { x, z })
	end
	visit(0, 0)
	local n = 1
	while n <= #queue do
		local x, z = table.unpack(queue[n])
		visit(x + 1, z)
		visit(x - 1, z)
		visit(x, z - 1)
		visit(x, z + 1)
		n += 1
	end
	for _, side in { -1, 1 } do
		if id == "BlackoutPier" then
			local count = 0
			layout.dockRooms(function(x, z)
				assert(not visited[key(x, z)], id .. " route crosses a solid")
			end, function(x, z, along)
				count += 1
				for offset = -4, 4 do
					assert(
						visited[key(x + (if along then offset else 0), z + (if along then 0 else offset))],
						"blocked door approach"
					)
				end
			end)
			assert(count == 10, "warehouse should have ten through doors")
			for _, t in { -1, 1 } do
				assert(visited[key(side * 34, t * 18)], "unreachable workshop")
			end
		end
		local routes = {
			Gridshift = { { 22, 25 }, { 22, -23 }, { 40, 5 }, { 59, 29 }, { 0, 16 } },
			TheGrid = { { 0, 0 }, { 10, 0 }, { 30, 0 }, { 50, 27 }, { -16, 28 } },
			SectorZero = { { 40, 0 }, { 32, 15 }, { 48, -15 }, { 26, 10 }, { 54, -10 } },
		}
		for _, point in routes[id] or {} do
			local x, z = point[1] * side, point[2] * side
			assert(visited[key(x, z)], string.format("%s route blocked at %d,%d", id, x, z))
		end
		assert(visited[key(0, side * (depth - 19))], id .. " isolated objective")
		for i = 1, 6 do
			local x = (i - 3.5) * (if layout.get(id).compact then 13 else 20)
			assert(visited[key(math.round(x), side * (depth - 6))], id .. " unreachable spawn " .. x)
		end
	end
end
for _, m in maps.List() do
	local id = m.id
	if id ~= "DeadHarbor" then
		checkRoutes(id)
	end
	local counts = {}
	local folder = rb.Instance.new("Folder")
	for tier = 0, 3 do
		folder:ClearAllChildren()
		build(id, layout, dh, tier, folder, v(0, 0, 0), landmarks)
		local hero = ({
			DeadHarbor = "QuayLift",
			Gridshift = "OpticalSwitch",
			SectorZero = "WindMast",
			TheGrid = "Metro",
			BlackoutPier = "Bathyscaphe",
		})[id]
		assert(folder:FindFirstChild(hero), id .. " missing landmark at tier " .. tier)
		if id == "DeadHarbor" and tier > 0 then
			assert(folder:FindFirstChild("LiftCab") and folder:FindFirstChild("SafetyBand"), "low needs route cues")
			assert((folder:FindFirstChild("ScuffRail") ~= nil) == (tier >= 2), "skip small trim on Low")
		end
		if id == "BlackoutPier" then
			assert(
				folder:FindFirstChild("Bathyscaphe") and folder:FindFirstChild("Impeller"),
				"missing dock silhouette"
			)
			if tier > 0 then
				assert(folder:FindFirstChild("Intake") and not folder:FindFirstChild("Corrugation"), id .. " pier level of detail")
			end
		end
		local lights, count = 0, 0
		local half, depth = layout.dimensions(id)
		local exterior = { Tower = true, Cape = true, Lookout = true, WindMast = true, Exchange = true }
		for _, p in folder:GetDescendants() do
			if p:IsA("BasePart") then
				assert(p.Anchored and not p.CanQuery and not p.CanTouch and not p.CanCollide, p.Name)
				assert(p.Size.X > 0 and p.Size.Y > 0 and p.Size.Z > 0, p.Name .. " degenerate geometry")
				if exterior[p.Name] then
					-- Include the tilted tower and rotated shoreline pieces in the bounds.
					local frame, size = p.CFrame, p.Size
					local function radius(axis)
						return (math.abs(frame.RightVector:Dot(axis)) * size.X
							+ math.abs(frame.UpVector:Dot(axis)) * size.Y
							+ math.abs(frame.LookVector:Dot(axis)) * size.Z) / 2
					end
					assert(math.abs(frame.Position.X) - radius(v(1, 0, 0)) > half
						or math.abs(frame.Position.Z) - radius(v(0, 0, 1)) > depth,
						id .. " " .. p.Name .. " intrudes into expanded play area")
				elseif p.Name == "Viaduct" and id == "TheGrid" then
					assert(p.Size.X >= 2 * half, "Metro track must reach both walls")
				elseif p.Name == "Bridge" and id == "Gridshift" then
					assert(p.Size.X >= 2 * half - 2, "Suspension rail ends midair")
				end
				count += 1
			elseif p:IsA("PointLight") then
				lights += 1
			end
		end
		print(id, tier, count, lights)
		assert(count <= ({ 90, 650, 1500, 2200 })[tier + 1], "Exceeded local part budget: " .. id)
		assert(lights < 25 and (tier >= 2 or lights == 0), id .. " light budget")
		table.insert(counts, count)
	end
	assert(counts[2] < counts[3] and counts[3] <= counts[4], id .. " detail tier ordering")
	if export then
		local parts = {}
		pack(folder, parts)
		if id == "DeadHarbor" then
			local world = rb.deserializePlace(fs.readFile("places/DeadHarbor-" .. args[1] .. ".rbxl")).Workspace
			pack(world.VF_Training, parts)
			pack(world.DH_Static, parts)
			for _, spec in dh.floodlights do
				local x, z, h = table.unpack(spec)
				table.insert(parts, {
					"Mast",
					{ 0.24, h, 0.24 },
					{ rb.CFrame.new(x, h / 2, z):GetComponents() },
					"374652",
					"Metal",
					"Block",
					"",
					"",
					0,
				})
				table.insert(parts, {
					"Crossarm",
					{ 3.4, 0.16, 0.2 },
					{ rb.CFrame.new(x, h, z):GetComponents() },
					"374652",
					"Metal",
					"Block",
					"",
					"",
					0,
				})
				for _, side in { -1, 1 } do
					table.insert(parts, {
						"Hood",
						{ 1.4, 0.32, 1.18 },
						{ rb.CFrame.new(x + side * 1.5, h, z):GetComponents() },
						"374652",
						"Metal",
						"Block",
						"",
						"",
						0,
					})
					table.insert(parts, {
						"Flood",
						{ 1.28, 0.12, 1.08 },
						{ rb.CFrame.new(x + side * 1.5, h - 0.195, z):GetComponents() },
						if x < 0 then "BBDDF9" else "FFCE94",
						"Neon",
						"Block",
						"",
						"",
						0,
					})
				end
			end
		else
			layout.solids(id, function(name, x, y, z, w, h, d, c, mat)
				if name ~= "Cover" then
					table.insert(
						parts,
						{ name, { w, h, d }, { rb.CFrame.new(x, y, z):GetComponents() }, c, mat, "Block", "", "", 0 }
					)
				end
			end)
		end
		fs.writeFile("places/map-art-work/" .. id .. ".json", require("@lune/serde").encode("json", parts))
	end
	folder:Destroy()
end
