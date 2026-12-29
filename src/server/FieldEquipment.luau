--!strict
-- Server-owned standard kit. The experimental catalog has a separate gate.
local storage = game:GetService("ReplicatedStorage")
local kit = require(storage.shared.FieldKit)
local Rewards = require(storage.shared.RewardSelection)
local feel = require(storage.shared.WeaponFeel)
local debris = game:GetService("Debris")
local run = game:GetService("RunService")
local fieldImpact = require(script.Parent.FieldImpact)
local Utilities = require(storage.shared.UtilityCatalog)
local gear = {}
gear.enabled = kit.available(run:IsStudio(), game.PlaceId, game.GameId)
function gear.spawn(c: Model, h: Humanoid, utility: unknown?, order: string?)
	h:SetAttribute("VFRewardSlots", table.concat(Rewards.Decode(order), ","))
	h:SetAttribute("VFUtility", if gear.enabled then Utilities.Sanitize(utility) else nil)
	h:SetAttribute("VFRepairAt", nil)
	c:SetAttribute("VFFlagCaptures", 0)
	c:SetAttribute("VFShield", nil)
	c:SetAttribute("VFPulseLock", nil)
	h:SetAttribute("VFSweep", nil)
	h:SetAttribute("VFCloak", nil)
	h:SetAttribute("VFTrueSight", nil)
	h:SetAttribute("VFBlackout", nil)
	for i, name in kit.perks do
		h:SetAttribute("VFPerk" .. i, if gear.enabled then name else nil)
		h:SetAttribute("VFTier" .. i, nil)
	end
	h:SetAttribute("VFStrike", nil)
	h:SetAttribute("VFDrone", nil)
	h:SetAttribute("VFDronePosition", nil)
end
function gear.streak(player: Player, s: any, sessions: any, match: any, requested: unknown)
	local team = player:GetAttribute("VFTeam")
	local c = player.Character
	local now = workspace:GetServerTimeNow()
	if
		not gear.enabled
		or not s.inHarbor
		or player:GetAttribute("VFDeployReady") ~= "DeadHarbor"
		or s.paused
		or not team
		or not c
		or c ~= s.body.Parent
		or s.body.Health <= 0
		or player:GetAttribute("VFOut")
		or s.round ~= match.Round()
		or match.State().Phase ~= "Active"
		or now < (s.nextStreak or 0)
	then
		return
	end
	if not match.IsPvP() and (storage:GetAttribute("RelayIndex") or 0) <= 0 then
		return
	end
	if type(requested) ~= "number" or not (requested == 1 or requested == 2 or requested == 3) then
		return
	end
	local key = "VFTier" .. requested
	local slots = Rewards.Indices(s.body:GetAttribute("VFRewardSlots"))
	local reward = slots[requested]
	if Rewards.State(kit.points(c), reward, s.body:GetAttribute(key), now) ~= "READY" then
		return
	end
	local root = s.body.RootPart
	if not root then
		return
	end
	local origin = root.Position
	local expires = now
		+ Rewards.duration[reward]
		+ (if reward == 2 and s.body:GetAttribute("VFPerk2") == "RELAY" then 2 else 0)
	if reward > 3 then
		local effects = require(script.Parent.StreakEffects)
		s.nextStreak = now + 0.7
		s.body:SetAttribute(key, expires)
		s.body:SetAttribute("VFUsed", (s.body:GetAttribute("VFUsed") or 0) + 1)
		effects.start(Rewards.Order[reward], player, s, sessions, match, key, expires)
		return
	end
	local targets = {}
	for peer, target in sessions do
		local body = target.body
		if
			target.inHarbor
			and not target.paused
			and target.round == s.round
			and peer:GetAttribute("VFDeployReady") == "DeadHarbor"
			and body.Health > 0
			and body.RootPart
			and body.Parent == peer.Character
			and peer:GetAttribute("VFTeam") == team
			and not peer:GetAttribute("VFOut")
		then
			local member = body.Parent
			local eligible = if reward == 1
				then (body:GetAttribute("VFSweep") or 0) <= now
				elseif reward == 2 then (body:GetAttribute("VFDrone") or 0) <= now
				else (member:GetAttribute("VFShield") or 0) <= now and (body.RootPart.Position - origin).Magnitude <= 40
			if eligible then
				table.insert(targets, target)
			end
		end
	end
	if #targets == 0 then
		return
	end
	s.nextStreak = now + 0.7
	s.body:SetAttribute(key, expires)
	s.body:SetAttribute("VFUsed", (s.body:GetAttribute("VFUsed") or 0) + 1)
	for _, target in targets do
		local h = target.body
		if reward == 1 then
			h:SetAttribute("VFSweep", expires)
		elseif reward == 2 then
			-- The drone marks the support drop and resupplies the live squad once.
			h:SetAttribute("VFDronePosition", origin)
			h:SetAttribute("VFDrone", expires)
			require(script.Parent.TrialInventory).refill(target, true)
			h:SetAttribute("VFFrag", 1)
			h:SetAttribute("VFSmoke", 1)
		else
			h.Parent:SetAttribute("VFShield", expires)
		end
	end
end
local function orb(name: string, pos: Vector3, size: number, color: string, unparented: boolean?)
	local ball = Instance.new("Part")
	ball.Name = name
	ball.Shape = Enum.PartType.Ball
	ball.Anchored = true
	ball.CanTouch = false
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CastShadow = false
	ball.Size = Vector3.one * size
	ball.Color = Color3.fromHex(color)
	ball.Position = pos
	if not unparented then
		ball.Parent = workspace
	end
	return ball
end
function gear.use(
	player: Player,
	s: any,
	action: unknown,
	look: unknown,
	valid: () -> boolean,
	hit: (RaycastResult, number, boolean?) -> (),
	eligible: (Instance) -> boolean
)
	local now = os.clock()
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if
		not gear.enabled
		or not character
		or not head
		or not head:IsA("BasePart")
		or not valid()
		or typeof(look) ~= "Vector3"
		or not (look.Magnitude > 0.99 and look.Magnitude < 1.01)
		or not feel.AimWithinCone(head.CFrame.LookVector, look, feel.AimCone.View)
		or now < s.nextPulse
		or now < s.state.dodgeEnd
		or s.refill > 0
	then
		return
	end
	local pos = head.Position
	local params = RaycastParams.new()
	-- Match the normal health path. Decorative accessory handles must not
	-- absorb a confirmed contact or block the line to a valid character.
	local skip: { Instance } = { character }
	for _, peer in game:GetService("Players"):GetPlayers() do
		local other = peer.Character
		if other and other ~= character then
			for _, item in other:GetChildren() do
				if item:IsA("Accessory") then
					table.insert(skip, item)
				end
			end
		end
	end
	params.FilterDescendantsInstances = skip
	local slot = s.body:GetAttribute("VFSlot")
	if action == "Strike" and (slot == "Knife" or slot == "Fists" or slot == "Baton") then
		s.nextPulse = now + (if s.weapon.kind == "MELEE" then s.weapon.interval else 0.46)
		s.shieldUntil = 0
		s.body:SetAttribute("VFStrike", workspace:GetServerTimeNow())
		local ray = workspace:Raycast(pos, look.Unit * (if s.weapon.kind == "MELEE" then s.weapon.range else 6), params)
		if ray then
			local damage = if s.weapon.kind == "MELEE" then s.weapon.damage else kit.damage(slot, ray.Distance)
			if damage > 0 then
				hit(ray, damage, true)
			end
		end
		return
	end
	if action ~= "Frag" and action ~= "Smoke" then
		return
	end
	local attr = "VF" .. action
	if s.body:GetAttribute(attr) ~= 1 then
		return
	end
	-- Same utility key and charge; only a server-confirmed lobby choice
	-- changes its effect. Repair is fictional avatar self-support.
	if action == "Smoke" and s.body:GetAttribute("VFUtility") == "RepairPatch" then
		local repaired = Utilities.RepairHealth(s.body.Health, s.body.MaxHealth)
		if not repaired then
			return
		end
		s.body:SetAttribute(attr, 0)
		s.nextPulse = now + 0.65
		s.body.Health = repaired
		s.body:SetAttribute("VFRepairAt", workspace:GetServerTimeNow())
		return
	end
	s.body:SetAttribute(attr, 0)
	s.nextPulse = now + (if s.body:GetAttribute("VFPerk3") == "CAPACITOR" then 0.55 else 0.65)
	s.shieldUntil = 0
	local ball = orb("VF_Throw", pos, 0.65, if action == "Frag" then "FFAC42" else "91C5DB")
	debris:AddItem(ball, 2)
	local velocity = look.Unit * 54 + Vector3.yAxis * 12
	local elapsed = 0
	local conn: RBXScriptConnection
	conn = run.Heartbeat:Connect(function(dt)
		if not ball.Parent or not valid() then
			conn:Disconnect()
			ball:Destroy()
			return
		end
		elapsed += dt
		local step = (velocity - Vector3.yAxis * 32 * dt) * dt
		local collision = workspace:Raycast(pos, step, params)
		velocity -= Vector3.yAxis * 64 * dt
		pos = if collision then collision.Position + collision.Normal * 0.35 else pos + step
		ball.Position = pos
		if not collision and elapsed < 1.4 then
			return
		end
		conn:Disconnect()
		ball:Destroy()
		if action == "Smoke" then
			local cloud = orb("VF_Smoke", pos + Vector3.yAxis * 3, 20, "647585")
			local folder = workspace:FindFirstChild("VF_Clouds") or Instance.new("Folder")
			folder.Name = "VF_Clouds"
			folder.Parent = workspace
			cloud.Parent = folder
			cloud.Transparency = 0.08
			local mist = Instance.new("Smoke")
			mist.Color = cloud.Color
			mist.Opacity = 0.85
			mist.Size = 20
			mist.RiseVelocity = 1
			mist.Parent = cloud
			debris:AddItem(cloud, 7)
			return
		end
		-- Replicated presentation marker, retained long enough for a client to
		-- observe it even if the short fallback glow has already faded.
		local burst = orb("VF_Burst", pos, 3, "FFB755", true)
		burst:SetAttribute("VFImpactAt", workspace:GetServerTimeNow())
		burst.Material = Enum.Material.Neon
		burst.Transparency = 0.42
		burst.Parent = workspace
		game:GetService("TweenService")
			:Create(burst, TweenInfo.new(0.3), { Size = Vector3.one * 22, Transparency = 1 })
			:Play()
		debris:AddItem(burst, 2.4)
		fieldImpact(workspace, pos, collision, params, character, eligible, hit)
	end)
end
return gear
