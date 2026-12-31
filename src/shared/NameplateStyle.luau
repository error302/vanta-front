--!strict
-- Visual presentation only: the established game mode/team decides the badge.
local M = {}
-- One visual contract for simulated opponents and real player nameplates.
-- A compact condensed typeset label, small relationship marker, and subtle
-- outline provide readable identity without an opaque plate.
M.FontFamily = "rbxasset://fonts/families/RobotoCondensed.json"
M.TextPixels = 15
M.StrokeAlpha = 0.32
M.StrokeHex = "0C1016"
M.HeightPixels = 20
M.Dot = utf8.char(0x2022) .. " "
function M.relation(pvp: boolean, own: string?, other: string?, mode: string?): string
	if not pvp then
		return "friendly"
	end
	if own == nil or other == nil or own == "" or other == "" then
		return "neutral"
	end
	return if mode == "FREE FOR ALL" or own ~= other then "enemy" else "friendly"
end
function M.describe(displayName: string, relation: string, accessible: boolean, incoming: boolean?): (string, string)
	local marker = if accessible
		then (if relation == "enemy"
			then utf8.char(0x25BC) .. " "
			elseif relation == "friendly" then utf8.char(0x25C6) .. " "
			else "")
		elseif incoming and relation == "enemy" then utf8.char(0x25B2) .. " "
		elseif relation == "enemy" or relation == "friendly" then M.Dot
		else ""
	local tone = if relation == "neutral"
		then "D7DEE5"
		elseif relation == "friendly" then "75DDFF"
		elseif accessible then "FFC15C"
		else "FF525D"
	return marker .. displayName, tone
end
return table.freeze(M)
