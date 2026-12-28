--!strict
-- One accepted server hit per target. Keep the original contact even when
-- the effect origin is inside a second volume and a new ray misses.
local kit = require(game.ReplicatedStorage.shared.FieldKit)
local players = game:GetService("Players")

return function(
	world: Workspace,
	center: Vector3,
	direct: RaycastResult?,
	params: RaycastParams,
	character: Model,
	eligible: (Instance) -> boolean,
	hit: (RaycastResult, number) -> ()
)
	local seen: { [Instance]: boolean } = {}
	local function try(part: BasePart, contact: RaycastResult?)
		local model = part.Parent
		if not model or not model:IsA("Model") or seen[model] or not part.CanQuery
			or part:IsDescendantOf(character) or not eligible(part) then
			return
		end
		local delta = part.Position - center
		local damage = kit.damage("Frag", delta.Magnitude)
		if damage <= 0 then
			return
		end
		local ray = contact or world:Raycast(center, delta * 1.05, params)
		if not ray or ray.Instance.Parent ~= model or not eligible(ray.Instance) then
			return
		end
		local peer = players:GetPlayerFromCharacter(model)
		if peer and peer:GetAttribute("VFPerkFlakJacket") == true then
			damage = math.max(1, math.floor(damage * 0.55))
		end
		seen[model] = true
		hit(ray, damage)
	end
	if direct then
		try(direct.Instance, direct)
	end
	for _, part in world:GetPartBoundsInRadius(center, 14) do
		try(part, nil)
	end
end
