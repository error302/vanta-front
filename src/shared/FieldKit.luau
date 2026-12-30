--!strict
-- HUD-09 uses a separate server token for each streak.
-- The standard field kit is independent of the private weapon trials.
local Kit = {}
function Kit.available(isStudio: boolean, placeId: number, universeId: number): boolean
	return (placeId == 85291622942077 and universeId == 10787650062)
		or (isStudio and placeId == 0 and universeId == 0)
end

Kit.tiers = table.freeze({ 300, 550, 850 })
Kit.names = table.freeze({ "SIGNAL SWEEP", "RELAY DRONE", "SHIELD RELAY" })
Kit.perks = table.freeze({ "FLOW", "RELAY", "CAPACITOR" })
Kit.duration = table.freeze({ 9, 12, 8 })
Kit.counters = table.freeze({ "VFPracticeDowns", "VFHeadBonuses", "VFRelayCaptures", "VFFlagCaptures", "VFTagPoints" })
Kit.weights = table.freeze({ 100, 50, 50, 150, 1 })
-- Adjacent replicated score counters can arrive in either order. Preserve
-- a precision or multi-elimination callout through the short tally window.
function Kit.callout(prior: string, current: string, merge: boolean): string
	if merge and (prior == "CROSSFLOW" or prior == "BREAKWATER"
		or (prior == "HEADSHOT" and current ~= "CROSSFLOW" and current ~= "BREAKWATER")) then
		return prior
	end
	return current
end
function Kit.highlight(downs: number, delta: number, interval: number, healthFraction: number): string?
	if delta <= 0 or healthFraction <= 0 then
		return nil
	end
	if delta > 1 or (downs >= 2 and interval <= 4) then
		return "CROSSFLOW"
	end
	if healthFraction < 0.31 then
		return "BREAKWATER"
	end
	return nil
end
function Kit.points(c: Instance): number
	local sum = 0
	for i, key in Kit.counters do
		sum += (c:GetAttribute(key) or 0) * Kit.weights[i]
	end
	return sum
end
function Kit.state(score: number, i: number, expiry: number?, now: number): string
	if expiry then
		return if expiry > now then "ACTIVE" else "USED"
	end
	return if score >= Kit.tiers[i] then "READY" else "LOCKED"
end
function Kit.canSpend(score: number, i: unknown, expiry: number?, now: number): boolean
	return type(i) == "number" and (i == 1 or i == 2 or i == 3) and Kit.state(score, i, expiry, now) == "READY"
end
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
		return if distance <= 6 then 100 else 0
	end
	if kind == "Fists" then
		return if distance <= 5 then 100 else 0
	end
	if kind == "Frag" and distance < 14 then
		return math.ceil(105 * (1 - distance / 14))
	end
	return 0
end
return table.freeze(Kit)
