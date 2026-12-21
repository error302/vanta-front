--!strict
local rs = game.ReplicatedStorage
local layout = require(rs.shared.ArenaLayout)
local dh = require(rs.shared.DeadHarbor)
local arena = {}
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
end
function arena.build(id: string, mode: string)
	arena.clear()
	local folder = Instance.new("Folder")
	folder.Name = "VF_Arena"
	root = folder
	local d = layout.get(id)
	depth = if d.compact then 51 else 72
	origin = if id == "DeadHarbor" then Vector3.zero else Vector3.new(450, 0, 0)
	local width = if d.compact then 44 else 65
	if id ~= "DeadHarbor" then
		local deck = part(
			"Deck",
			origin - Vector3.yAxis,
			Vector3.new(width * 2, 2, depth * 2),
			"303D48",
			if d.roof then Enum.Material.Metal else Enum.Material.Asphalt,
			true
		)
		deck.Reflectance = 0.12
		if d.roof then
			part("Roof", origin + Vector3.yAxis * 19, deck.Size, "172531", Enum.Material.Metal, true)
		end
		for _, sign in { -1, 1 } do
			part(
				"Wall",
				origin + Vector3.new(0, 7, sign * depth),
				Vector3.new(width * 2, 16, 2),
				"273843",
				Enum.Material.Metal,
				true
			)
			part(
				"Wall",
				origin + Vector3.new(width * sign, 7, 0),
				Vector3.new(2, 16, depth * 2),
				"273843",
				Enum.Material.Metal,
				true
			)
			for i = -2, 2 do
				local pos = origin + Vector3.new(sign * (width - 2), 12, i * depth * 0.4)
				local lamp = part("Flood", pos, Vector3.new(1, 1, 9), "FEE1AC", Enum.Material.Neon, false)
				local light = Instance.new("PointLight")
				light.Range = 52
				light.Brightness = 1.4
				light.Color = lamp.Color
				light.Parent = lamp
			end
		end
		layout.each(id, function(x, z, w, l, h)
			local pos = origin + Vector3.new(x, h / 2, z)
			part("Cover", pos, Vector3.new(w, h, l), "394756", Enum.Material.Concrete, true)
			part(
				"Trim",
				pos + Vector3.yAxis * (h * 0.5 - 0.48),
				Vector3.new(w + 0.04, 0.6, l + 0.04),
				d.color,
				Enum.Material.Neon,
				false
			)
			for _, sign in { -1, 1 } do
				part(
					"Rib",
					pos + Vector3.xAxis * sign * (w / 2 - 0.45),
					Vector3.new(0.45, h + 0.05, l + 0.1),
					"1D2630",
					Enum.Material.Metal,
					false
				)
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
	for _, sign in { 1, -1 } do
		for i, x in { -50, -30, -16, 0, 33, 55 } do
			local pos = origin
				+ Vector3.new(
					if id == "DeadHarbor" then x elseif d.compact then (i - 3.5) * 13 else (i - 3.5) * 20,
					4,
					if id == "DeadHarbor" then sign * 76 else sign * (depth - 6)
				)
			table.insert(spawns, { side = sign, pos = pos })
		end
	end
	folder.Parent = workspace
end
function arena.spawn(team: string, flip: boolean, allowFlip: boolean, peers: { any }): CFrame
	local side = if (team == "Lumen") ~= flip then 1 else -1
	local best, highest = spawns[1], -math.huge
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local world = workspace:FindFirstChild("VF_Training")
	params.FilterDescendantsInstances = if world then { root :: Folder, world } else { root :: Folder }
	for _, candidate in spawns do
		if not allowFlip and side ~= candidate.side then
			continue
		end
		local rank = if side == candidate.side then 30 else 0
		local nearest = 110
		for _, peer in peers do
			local offset = peer.pos - candidate.pos
			if offset.Magnitude < 7 then
				rank -= 2000
			end
			if peer.team ~= team then
				nearest = math.min(nearest, offset.Magnitude)
				if not workspace:Raycast(candidate.pos, offset, params) then
					rank -= 150
				end
			end
		end
		rank += nearest
		if nearest < 28 then
			rank -= 800
		end
		if rank > highest then
			best, highest = candidate, rank
		end
	end
	return CFrame.lookAt(best.pos, best.pos - Vector3.zAxis * best.side)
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
