--!strict
-- Server-owned arena abilities. Only short-lived presentation anchors replicate.
local storage = game:GetService("ReplicatedStorage")
local debris = game:GetService("Debris")
local kit = require(storage.shared.FieldKit)
local guards = require(script.Parent.HarborOpponents)
local inventory = require(script.Parent.TrialInventory)
local function stamp(): number
	return workspace:GetServerTimeNow()
end

local function extend(node: Instance, name: string, untilTime: number)
	if (node:GetAttribute(name) or 0) < untilTime then
		node:SetAttribute(name, untilTime)
	end
end

local function active(p: Player, s: any, round: number): boolean
	return s.inHarbor
		and s.round == round
		and not s.paused
		and not p:GetAttribute("VFOut")
		and p:GetAttribute("VFDeployReady") == "DeadHarbor"
		and s.body.Health > 0
		and s.body.Parent == p.Character
		and s.body.RootPart ~= nil
end

local function marker(id: string, team: string, from: Vector3, to: Vector3, seconds: number, radius: number?)
	local part = Instance.new("Part")
	part.Name = "VF_FieldPulse"
	part.Anchored = true
	part.CanTouch, part.CanQuery, part.CanCollide = false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = from
	part:SetAttribute("Reward", id)
	part:SetAttribute("Side", team)
	part:SetAttribute("Destination", to)
	part:SetAttribute("Radius", radius)
	part:SetAttribute("Ends", stamp() + seconds)
	part.Parent = workspace
	debris:AddItem(part, seconds + 0.35)
	return part
end

local function start(id: string, owner: Player, session: any, sessions: any, match: any, key: string, expiry: number)
	local round = match.Round()
	local pvp = match.IsPvP()
	local team = owner:GetAttribute("VFTeam")
	local h = session.body
	local root = h.RootPart
	local origin = root.Position
	local birth = h:GetAttribute("VFSpawnAt")
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { owner.Character }
	local function valid(): boolean
		return sessions[owner] == session
			and active(owner, session, round)
			and session.body == h
			and h.RootPart == root
			and h:GetAttribute("VFSpawnAt") == birth
			and h:GetAttribute(key) == expiry
			and stamp() < expiry
			and team == owner:GetAttribute("VFTeam")
			and round == match.Round()
			and match.State().Phase == "Active"
			and match.IsPvP() == pvp
			and (pvp or (storage:GetAttribute("RelayIndex") or 0) > 0)
	end
	local function after(t: number, fn: () -> ())
		task.delay(t, function()
			if valid() then
				fn()
			end
		end)
	end
	local function repeatEvery(n: number, interval: number, fn: (number) -> ())
		local function step(i: number)
			if not valid() then
				return
			end
			fn(i)
			if i < n then
				after(interval, function()
					step(i + 1)
				end)
			end
		end
		step(1)
	end
	local function squad(center: Vector3, radius: number, apply: (any) -> ())
		for p, s in sessions do
			if
				active(p, s, round)
				and p:GetAttribute("VFTeam") == team
				and (center - s.body.RootPart.Position).Magnitude <= radius
			then
				apply(s)
			end
		end
	end
	local function contacts(visit: (Model, Vector3, Player?, Humanoid?) -> ())
		if not pvp then
			guards.Contacts(visit)
			return
		end
		for p, s in sessions do
			if
				p ~= owner
				and active(p, s, round)
				and match.CanDamage(owner, p)
				and os.clock() >= s.shieldUntil
				and not p.Character:FindFirstChildOfClass("ForceField")
			then
				visit(s.body.Parent, s.body.RootPart.Position, p, s.body)
			end
		end
	end
	local function visible(a: Vector3, b: Vector3, model: Model): boolean
		if kit.blocked(a, b) then
			return false
		end
		local hit = workspace:Raycast(a, b - a, params)
		return not hit or hit.Instance:IsDescendantOf(model)
	end
	local function advance(from: Vector3, delta: Vector3): Vector3
		local obstruction = workspace:Raycast(from, delta, params)
		if obstruction then
			return obstruction.Position + obstruction.Normal * 0.4
		end
		return from + delta
	end
	local function heading(): Vector3
		local v = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		return if v.Magnitude > 0.01 then v.Unit else Vector3.new(0, 0, -1)
	end
	local forward = heading()
	local function impact(from: Vector3, radius: number, power: number, only: Model?)
		contacts(function(model, pos, p, body)
			if (only and only ~= model) or (pos - from).Magnitude > radius or not visible(from, pos, model) then
				return
			end
			local now = stamp()
			if (model:GetAttribute("VFPulseLock") or 0) > now then
				return
			end
			model:SetAttribute("VFPulseLock", now + 0.32)
			if p and body then
				local shielded = (model:GetAttribute("VFShield") or 0) > now
				local before = body.Health
				body:TakeDamage(power * (if shielded then 0.75 else 1))
				if body.Health < before then
					model:SetAttribute("VFHitFrom", from)
					model:SetAttribute("VFHitAt", now)
					-- Round credit only. Never increment the shooter's personal streak counters.
					if body.Health <= 0 then
						match.Elimination(owner, p, pos)
					end
				end
			else
				guards.Pulse(model, power)
			end
		end)
	end
	local function burst(from: Vector3, to: Vector3, delay: number, radius: number, power: number)
		marker(id, team, from, to, delay, radius)
		after(delay, function()
			impact(to, radius, power, nil)
		end)
	end
	-- Acquire on the server. A moved, hidden, protected or respawned rival can evade at impact.
	local function tag(center: Vector3, reach: number, count: number, power: number, travel: number): boolean
		local targets = {}
		contacts(function(model, pos)
			local distance = (center - pos).Magnitude
			if distance <= reach and visible(center, pos, model) then
				table.insert(targets, { model = model, pos = pos, distance = distance })
			end
		end)
		table.sort(targets, function(a, b)
			return a.distance < b.distance
		end)
		for i = 1, math.min(#targets, count) do
			local item = targets[i]
			marker(id, team, center, item.pos, travel, 9)
			after(travel, function()
				if visible(center, item.pos, item.model) then
					impact(item.pos, 9, power, item.model)
				end
			end)
		end
		return #targets > 0
	end
	local function beacon(point: Vector3)
		local anchor = marker(id, team, point, point, expiry - stamp())
		local function monitor()
			if not anchor.Parent then
				return
			end
			if not valid() then
				anchor:Destroy()
			else
				task.delay(0.5, monitor)
			end
		end
		monitor()
	end
	if id == "static_fin" or id == "null_star" then
		marker(id, team, origin, origin + Vector3.yAxis * 4, 1)
		contacts(function(model, _, _, body)
			extend(body or model, "VFBlackout", expiry)
			if id == "null_star" then
				model:SetAttribute("VFShield", nil)
				if body then
					body:SetAttribute("VFSweep", nil)
				end
			end
		end)
	elseif id == "sky_lens" then
		marker(id, team, origin, origin + Vector3.yAxis * 7, 1.5)
		squad(origin, math.huge, function(s)
			s.body:SetAttribute("VFBlackout", nil)
			extend(s.body, "VFTrueSight", expiry)
		end)
	elseif id == "aegis_wing" or id == "tide_bastion" then
		local station = id == "tide_bastion"
		if station then
			beacon(origin)
		end
		repeatEvery(if station then 7 else 6, 2, function(i)
			local center = if station then origin else root.Position
			if not station then
				marker(id, team, center + Vector3.yAxis * 3, center + Vector3.yAxis * 5, 1.8)
			end
			squad(center, 28, function(s)
				local body = s.body
				body.Health = math.min(body.MaxHealth, body.Health + 12)
				if not station then
					extend(body.Parent, "VFShield", math.min(stamp() + 2.2, expiry))
				elseif i % 3 == 1 then
					inventory.refill(s, true)
				end
			end)
			if station then
				tag(center, 42, 1, 26, 0.55)
			end
		end)
	else
		session.shieldUntil = 0
		if id == "volt_bug" then
			local a = origin - Vector3.yAxis * 1.8
			burst(a, advance(a, forward * 46), 1.15, 17, 95)
		elseif id == "dart_ray" then
			local sent = false
			marker(id, team, origin, origin + Vector3.yAxis * 2, 0.65)
			repeatEvery(3, 0.75, function()
				if not sent then
					sent = tag(origin, 78, 1, 80, 0.55)
				end
			end)
		elseif id == "rift_seed" then
			local dest = advance(origin, forward * 36)
			burst(origin, dest, 1, 13, 68)
			after(1.15, function()
				burst(dest, dest, 0.8, 21, 48)
			end)
		elseif id == "arc_trio" then
			local right = root.CFrame.RightVector
			repeatEvery(3, 0.42, function(i)
				burst(origin, advance(origin, forward * 32 + right * ((i - 2) * 17)), 0.82, 14, 80)
			end)
		elseif id == "flux_drive" then
			repeatEvery(12, 0.55, function()
				local a = root.Position
				burst(a, advance(a, heading() * 27), 0.34, 10, 24)
			end)
		elseif id == "watch_spire" or id == "veil_kite" then
			local cloak = id == "veil_kite"
			if cloak then
				squad(origin, math.huge, function(s)
					extend(s.body, "VFCloak", expiry)
				end)
			end
			local point = if cloak then advance(origin, Vector3.yAxis * 6) else origin
			beacon(point)
			repeatEvery(8, 1.5, function()
				tag(point, if cloak then 74 else 52, 1, 34, 0.5)
			end)
		elseif id == "quake_core" then
			repeatEvery(3, 2, function()
				local a = root.Position
				burst(a, a, 0.65, 24, 56)
			end)
		elseif id == "halo_wisp" then
			extend(h, "VFSweep", expiry)
			repeatEvery(6, 1.65, function(i)
				local a = root.Position
				local point = advance(a, Vector3.new(math.cos(i) * 3, 2, math.sin(i) * 3))
				marker(id, team, a, point, 1.4)
				tag(point, 48, 1, 28, 0.48)
			end)
		elseif id == "forge_tread" then
			local a = origin - Vector3.yAxis * 1.7
			local dest = advance(a, forward * 42)
			marker(id, team, a, dest, 2)
			after(2, function()
				beacon(dest)
				repeatEvery(6, 1.25, function()
					tag(dest, 48, 1, 38, 0.48)
				end)
			end)
		elseif id == "surge_rail" then
			local limit = advance(origin, forward * 72)
			repeatEvery(6, 0.48, function(i)
				if (limit - origin).Magnitude > (i - 1) * 12 then
					burst(origin, advance(origin, forward * (12 * i)), 0.72, 14, 64)
				end
			end)
		elseif id == "nova_prism" then
			repeatEvery(3, 2.8, function()
				local a = root.Position
				burst(a, advance(a, heading() * 54), 1.2, 22, 100)
			end)
		elseif id == "echo_pack" then
			repeatEvery(7, 1.6, function()
				local a = root.Position - Vector3.yAxis * 1.6
				if not tag(a, 66, 2, 40, 0.74) then
					marker(id, team, a, advance(a, heading() * 8), 0.96)
				end
			end)
		elseif id == "glint_cloud" then
			repeatEvery(7, 2, function()
				local a = root.Position
				if not tag(a, 90, 4, 36, 0.65) then
					marker(id, team, a, advance(a, Vector3.yAxis * 6), 1.5)
				end
			end)
		end
	end
end
return table.freeze({ start = start })
