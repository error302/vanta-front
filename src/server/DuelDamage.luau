--!strict
-- Only the server ray's first body part is eligible. No client-selected target.
return function(
	players: Players,
	match: any,
	sessions: { [Player]: any },
	shooter: Player,
	part: Instance,
	now: number,
	damage: number?,
	melee: boolean?
): (boolean, Player?)
	local character = part.Parent
	if not character or not character:IsA("Model") then
		return false
	end
	local victim = players:GetPlayerFromCharacter(character)
	if not victim or not match.CanDamage(shooter, victim) then
		return false
	end
	local target = sessions[victim]
	if not target or target.paused or target.round ~= match.Round() or target.shieldUntil > now then
		return false
	end
	local h = target.body
	if h.Parent ~= character or h.Health <= 0 then
		return false
	end
	local before = h.Health
	local shield = character:GetAttribute("VFShield")
	-- Strike is classified by the server after validating the active slot and ray.
	-- Spawn protection, team checks and native ForceFields still apply.
	local scaled = (damage or 20) * (if shield and shield > workspace:GetServerTimeNow() then 0.75 else 1)
	h:TakeDamage(if melee then before else scaled)
	if h.Health >= before then
		return false
	end
	-- FEEL-PASS-34: attacker position for the client damage direction marker.
	local shooterCharacter = shooter.Character
	local attackerRoot = if typeof(shooterCharacter) == "Instance"
		then shooterCharacter:FindFirstChild("HumanoidRootPart")
		else nil
	if attackerRoot and attackerRoot:IsA("BasePart") then
		character:SetAttribute("VFHitFrom", attackerRoot.Position)
		character:SetAttribute("VFHitAt", workspace:GetServerTimeNow())
	end
	if h.Health <= 0 then
		match.Elimination(shooter, victim, part.Position)
		local attacker = shooter.Character
		if attacker then
			attacker:SetAttribute("VFPracticeDowns", (attacker:GetAttribute("VFPracticeDowns") or 0) + 1)
		end
		return true, victim
	end
	return true
end
