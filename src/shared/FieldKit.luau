--!strict
-- DEV_ONLY local test gear. No inventory or progression writes.
local Kit = {}
Kit.tiers = table.freeze({ 300, 550, 850 })
Kit.names = table.freeze({ "SWEEP", "BLACKOUT", "RESUPPLY" })
function Kit.ready(score: number, used: number, hardline: boolean?): number?
	local threshold = Kit.tiers[used + 1]
	if not threshold then
		return nil
	end
	local needed = if hardline then math.max(0, threshold - 100) else threshold
	return if score >= needed then used + 1 else nil
end
function Kit.nextSlot(slot: string, enabled: boolean): string
	if slot == "Gun" then
		return if enabled then "Knife" else "Fists"
	end
	return if slot == "Knife" then "Fists" else "Gun"
end
function Kit.blocked(a: Vector3, b: Vector3): boolean
	local line = b - a
	local smoke = workspace:FindFirstChild("VF_Clouds")
	if not smoke then
		return false
	end
	for _, cloud in smoke:GetChildren() do
		if cloud.Name == "VF_Smoke" and cloud:IsA("BasePart") then
			local t = math.clamp((cloud.Position - a):Dot(line) / math.max(0.001, line:Dot(line)), 0, 1)
			if (cloud.Position - a - line * t).Magnitude < cloud.Size.X / 2 then
				return true
			end
		end
	end
	return false
end
function Kit.damage(kind: string, distance: number): number
	if distance < 0 then
		return 0
	end
	if kind == "Knife" then
		return if distance <= 6 then 55 else 0
	end
	if kind == "Fists" then
		return if distance <= 5 then 30 else 0
	end
	if kind == "Frag" and distance < 14 then
		return math.ceil(105 * (1 - distance / 14))
	end
	return 0
end
return table.freeze(Kit)
