-- Exercise the production server dispatch with synthetic query results.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Vec = require("@lune/roblox").Vector3
local kit = require("../src/shared/FieldKit")
local players = {}
function players:GetPlayerFromCharacter(model)
	return model.peer
end
local game = { ReplicatedStorage = { shared = { FieldKit = kit } } }
function game:GetService(service)
	assert(service == "Players", "only the player registry should be queried")
	return players
end
local factory = luau.load(
	"return function(game, require)\n" .. fs.readFile("src/server/FieldImpact.luau") .. "\nend"
)()
local impact = factory(game, function(module)
	assert(module == kit, "use the production FieldKit")
	return module
end)

local function target()
	return { IsA = function(_, class)
		return class == "Model"
	end }
end
local actor, direct, shielded, blocked, other = target(), target(), target(), target(), target()
shielded.peer = { GetAttribute = function(_, key)
	return key == "VFPerkFlakJacket"
end }
local function part(parent, distance, canQuery)
	return {
		CanQuery = canQuery ~= false,
		Parent = parent,
		Position = Vec.new(distance, 0, 0),
		IsDescendantOf = function(_, obj)
			return parent == obj
		end,
	}
end
local touch = part(direct, 1)
local nearby = part(shielded, 4)
local wall = part(other, 2)
local params = {}
local world = {}
function world:GetPartBoundsInRadius(center, radius)
	assert(center == Vec.zero and radius == 14, "query the configured effect volume")
	return { touch, part(direct, 2), part(actor, 1), part(blocked, 3), wall, nearby,
		part(shielded, 5), part(target(), 14), part(target(), 0.1, false) }
end
local rays = 0
function world:Raycast(center, direction, options)
	assert(options == params and center == Vec.zero, "preserve the supplied origin and filters")
	rays += 1
	return { Instance = if direction.X < 4 then wall else nearby }
end
local hits = {}
impact(world, Vec.zero, { Instance = touch }, params, actor, function(candidate)
	return candidate ~= wall
end, function(ray, damage)
	local model = ray.Instance.Parent
	assert(hits[model] == nil, "duplicate target")
	hits[model] = damage
end)
assert(hits[direct] == kit.damage("Frag", 1), "use the authoritative contact even if a second ray would miss")
assert(hits[shielded] == math.floor(kit.damage("Frag", 4) * 0.55), "keep the existing perk multiplier")
assert(rays == 2, "only eligible, in-range, unseen bodies need a visibility check")
for model in hits do
	assert(model == direct or model == shielded, "self, scenery, hidden or non-query parts must not enter the hit route")
end
print("FieldImpact direct, occlusion, radius, eligibility, deduplication and perk checks passed")
