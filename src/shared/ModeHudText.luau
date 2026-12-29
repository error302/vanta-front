--!strict
-- Pure presentation helpers. Server ownership remains authoritative during contest/capture.
local M = {}
function M.flag(state: string, owner: string?): (string, string, boolean)
	local actual = if owner == "Vanta" or owner == "Lumen" then owner else ""
	local label = if actual == "" then "NEUTRAL" else string.upper(actual)
	if state == "Contested" then
		return actual, label .. "!", true
	end
	local progress = state:match("%d+%%")
	if progress then
		return actual, (if actual == "" then "–" else actual:sub(1, 1)) .. " " .. progress, false
	end
	return actual, label, false
end
function M.relay(info: string, holder: string): string
	local desc = if holder == "Contested"
		then "CONTESTED"
		elseif holder == "Vanta" or holder == "Lumen" then string.upper(holder) .. " HOLDING"
		else "NEUTRAL"
	return (if info ~= "" then info .. "  /  " else "") .. desc
end
function M.tdm(team: string?, limit: number, vanta: number, lumen: number): string
	if team ~= "Vanta" and team ~= "Lumen" then
		return "TEAM DEATHMATCH"
	end
	local score = if team == "Vanta" then vanta else lumen
	return string.format("%d TO WIN", math.max(0, limit - score))
end
return table.freeze(M)
