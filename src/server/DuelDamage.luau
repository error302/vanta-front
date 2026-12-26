--!strict
-- Only the server ray's first body part is eligible. No client-selected target.
return function(
	players: Players,
	match: any,
	sessions: { [Player]: any },
	shooter: Player,
	part: Instance,
	now: number,
	damage: number?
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
	h:TakeDamage((damage or 20) * (if shield and shield > workspace:GetServerTimeNow() then 0.75 else 1))
	if h.Health >= before then
		return false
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
