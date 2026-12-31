--!strict
local rs = game.ReplicatedStorage
local layout = require(rs.shared.ArenaLayout)
local dh = require(rs.shared.DeadHarbor)
local arrivals = require(rs.shared.HarborArrivals)
local arena = {}
local history: { [number]: { Vector3 } } = {}
function arena.forget(uid: number)
	history[uid] = nil
end
local root: Folder? = nil
local origin = Vector3.zero
local depth = 70
local points: { Vector3 } = {}
local spawns: { any } = {}
local function part(name: string, pos: Vector3, size: Vector3, color: string, material: Enum.Material, solid: boolean)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = Color3.fromHex(color)
	p.Material = material
	p.Anchored = true
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.Parent = root
	return p
end
function arena.clear()
	if root then
		root:Destroy()
		root = nil
	end
	table.clear(points)
	table.clear(spawns)
	table.clear(history)
end
function arena.build(id: string, mode: string)
	arena.clear()
	local folder = Instance.new("Folder")
	folder.Name = "VF_Arena"
	root = folder
	local d = layout.get(id)
	local _, halfDepth = layout.dimensions(id)
	depth = halfDepth
	origin = if id == "DeadHarbor" then Vector3.zero else Vector3.new(450, 0, 0)
	folder:SetAttribute("MapId", id)
	folder:SetAttribute("ArenaOrigin", origin)
	if id ~= "DeadHarbor" then
		layout.solids(id, function(name, x, y, z, w, h, l, color, material)
			local p = part(
				name,
				origin + Vector3.new(x, y, z),
				Vector3.new(w, h, l),
				color,
				(Enum.Material :: any)[material],
				true
			)
			if name == "Deck" then
				p.Reflectance = 0.09
			end
		end)
	end
	for i, r in dh.relays do
		local pos = if id == "DeadHarbor"
			then Vector3.new(r.x, 0, r.z)
			else origin + Vector3.zAxis * (2 - i) * (depth - 19)
		points[i] = pos
		if mode == "DOMINATION" or mode == "RELAY" or (mode == "SEARCH & DESTROY" and i ~= 2) then
			local pad = part(
				"Zone" .. i,
				pos + Vector3.yAxis * 0.14,
				Vector3.new(0.15, 16, 16),
				"F9B34C",
				Enum.Material.Neon,
				false
			)
			pad.Shape = Enum.PartType.Cylinder
			pad.Orientation = Vector3.new(0, 0, 90)
			pad.Transparency = 0.73
		end
	end
	if id == "DeadHarbor" then
		for _, entry in arrivals.entries do
			table.insert(spawns, { side = entry.side, pos = Vector3.new(entry.x, 4, entry.z), name = entry.name })
		end
		folder.Parent = workspace
		return
	end
	for _, sign in { 1, -1 } do
		for i = 1, 6 do
			local pos = origin
				+ Vector3.new(if d.compact then (i - 3.5) * 13 else (i - 3.5) * 20, 4, sign * (depth - 6))
			table.insert(spawns, { side = sign, pos = pos })
		end
	end
	folder.Parent = workspace
end
function arena.spawn(
	team: string,
	flip: boolean,
	allowFlip: boolean,
	peers: { any },
	uid: number,
	solo: number?
): (CFrame, string?)
	local side = if (team == "Lumen") ~= flip then 1 else -1
	local recent = history[uid] or {}
	local pool = spawns
	if solo then
		pool = {}
		for _, entry in arrivals.entries do
			table.insert(pool, { side = entry.side, pos = Vector3.new(entry.x, 4, entry.z), name = entry.name })
		end
	end
	local best, highest = pool[1], -math.huge
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local world = workspace:FindFirstChild("VF_Training")
	local filters: { Instance } = {}
	if root then
		table.insert(filters, root)
	end
	if world then
		table.insert(filters, world)
	end
	params.FilterDescendantsInstances = filters
	for index, candidate in pool do
		if solo and #recent == 0 and index == 1 then
			break
		end
		if not allowFlip and side ~= candidate.side then
			continue
		end
		local rank = if side == candidate.side then 30 else 0
		local nearest, exposed = 110, 0
		if solo then
			local goal = dh.relays[solo] or dh.relays[1]
			local distance = (candidate.pos - Vector3.new(goal.x, 4, goal.z)).Magnitude
			-- Spawn outside the capture circle, with room for a short approach.
			rank = -math.abs(distance - 47) * 0.8 - (if distance < 20 then 450 else 0)
		end
		for _, peer in peers do
			local offset = peer.pos - candidate.pos
			if offset.Magnitude < 7 then
				rank -= 4000
			end
			if peer.team ~= team then
				nearest = math.min(nearest, offset.Magnitude)
				if not workspace:Raycast(candidate.pos, offset, params) then
					exposed += 1
				end
			end
		end
		if candidate.name then
			rank += arrivals.score(
				nearest,
				exposed,
				if recent[1] then (recent[1] - candidate.pos).Magnitude else math.huge,
				if recent[2] then (recent[2] - candidate.pos).Magnitude else math.huge
			)
			if #recent > 0 then
				rank += math.random() * 18
			end
		else
			rank += nearest - 150 * exposed - (if nearest < 28 then 800 else 0)
		end
		if rank > highest then
			best, highest = candidate, rank
		end
	end
	if recent[1] then
		recent[2] = recent[1]
	end
	recent[1] = best.pos
	history[uid] = recent
	return CFrame.lookAt(best.pos, best.pos - Vector3.zAxis * best.side), best.name
end
function arena.occupancy(peers: { any }): any
	local o: any = { { team = "" }, { team = "" }, { team = "" } }
	o.alive = { Lumen = 0, Vanta = 0 }
	for _, peer in peers do
		o.alive[peer.team] += 1
		for i, pos in points do
			local delta = peer.pos - pos
			if math.abs(delta.Y - 3) < 4 and delta.X ^ 2 + delta.Z ^ 2 <= 64 then
				local zone = o[i]
				zone.members = zone.members or {}
				zone.members[peer.uid] = true
				if zone.team == "" then
					zone.team = peer.team
					zone.actor = peer.uid
				elseif zone.team ~= peer.team then
					zone.team = "Contested"
					zone.actor = nil
				elseif peer.uid < zone.actor then
					zone.actor = peer.uid
				end
			end
		end
	end
	return o
end
function arena.tag(pos: Vector3, team: string, claim: (Player) -> boolean)
	local tag = part("DogTag", pos, Vector3.new(1.25, 2, 0.5), "E8AA46", Enum.Material.Neon, false)
	tag:SetAttribute("VictimTeam", team)
	tag.CanTouch = true
	local used = false
	tag.Touched:Connect(function(hit)
		if not hit.Parent then
			return
		end
		local p = game.Players:GetPlayerFromCharacter(hit.Parent)
		local h = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if
			used
			or not tag.Parent
			or not p
			or not h
			or not h.RootPart
			or h.Health <= 0
			or (h.RootPart.Position - tag.Position).Magnitude > 5
		then
			return
		end
		if claim(p) then
			used = true
			tag:Destroy()
		end
	end)
	game:GetService("Debris"):AddItem(tag, 30)
end
return arena
