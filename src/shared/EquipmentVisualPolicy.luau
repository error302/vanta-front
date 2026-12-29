--!strict
-- Pure presentation budget for replicated cosmetic burst markers.
-- No gameplay damage, targeting, or hitbox decisions.
local M = {}
M.MarkerLifetime = 2.4
M.MaxReplayAge = 1.25
M.CleanupAfter = 2.15
export type Plan = { haze: number, glow: number, flecks: number, light: boolean }
function M.plan(age: number, distance: number, deployed: boolean, menu: boolean, low: boolean, reduced: boolean, active: number): Plan?
	if not deployed or menu or age ~= age or distance ~= distance or age < -0.2 or age > M.MaxReplayAge
		or distance < 0 or distance > 180 or active >= (if low then 3 else 6) then
		return nil
	end
	if reduced then
		return { haze = if low then 5 else 8, glow = 0, flecks = 0, light = false }
	end
	if low or distance > 90 then
		return { haze = 7, glow = 3, flecks = 4, light = false }
	end
	return { haze = 15, glow = 6, flecks = 10, light = true }
end
return table.freeze(M)
