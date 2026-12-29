--!strict
-- Reuse existing menu-only, non-interacting art in local and peer field views.
-- All game state stays on the server; this adapter never changes selection.
local preview = require(script.Parent.menu.WeaponPreview)
local catalog = require(game.ReplicatedStorage.shared.TrialArsenal)
local M = {}
function M.usesPreview(id: string?): boolean
	return catalog.valid(id) and id ~= "ar_01" and catalog.get(id).kind ~= "HANDGUN"
		and catalog.get(id).kind ~= "MELEE"
end
function M.create(parent: Instance, id: string, pivot: CFrame): Model
	assert(M.usesPreview(id), "Expected an alternate primary preview")
	local model = preview.primary(parent, id, 0)
	model.Name = "VF_FieldPrimary"
	model:ScaleTo(1 / 1.32)
	model:PivotTo(pivot)
	return model
end
return M
