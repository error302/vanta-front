local rb = require("@lune/roblox")
local load = require("@lune/luau").load
local read = require("@lune/fs").readFile
local climb = load(read("src/shared/MantleProbe.luau"), { environment = rb })()
local layout = require("../src/shared/ArenaLayout")
local v = rb.Vector3.new
local world = { VF_Arena = {}, VF_Training = {} }
function world:FindFirstChild(name)
	return self[name]
end
local p = { Name = "Landing", Parent = world.VF_Training, Size = v(5, 3.5, 4.5), Anchored = true, CanCollide = true }
local covered = false
function world:Raycast(point, dir)
	if dir.Y < 0 then
		return { Instance = if covered then {} else p, Position = point - v(0, 0.6, 0), Normal = v(0, 1, 0) }
	end
	if dir.Z >= 0 then
		return nil
	end
	local t = (point.Z - p.Size.Z / 2) / -dir.Z
	if t > 1 or t < 0 then
		return nil
	end
	return { Position = point + dir * t, Normal = v(0, 0, 1), Instance = p }
end
local function check(dir, gap)
	p.CFrame = rb.CFrame.new(0, p.Size.Y / 2, 0)
	return climb.find(world, v(0, 0, p.Size.Z / 2 + (gap or 2)), dir or v(0, 0, -1), {})
end
local top = check()
assert(top and math.abs(top.Y - 3.5) < 0.001 and math.abs(top.Z) < 1, "harbor crate")
assert(check(v(0.72, 0, -0.694)), "diagonal contact")
assert(not check(nil, 3.8), "out of reach")
assert(not check(v(0, 0, -2)) and not check(v(0, 1, 0)) and not check(v(0 / 0, 0, -1)), "bad input")
covered = true
assert(not check(), "blocked supporting surface")
covered = false
p.Anchored = false
assert(not check(), "moving object")
p.Anchored = true
p.CanCollide = false
assert(not check(), "dressing")
p.CanCollide = true
p.Name = "Fence"
assert(not check(), "boundary")
p.Name = "Cover"
assert(not check(), "unapproved folder")
p.Parent = world.VF_Arena
local passed, blocked = 0, 0
for _, id in { "Gridshift", "SectorZero", "TheGrid", "BlackoutPier" } do
	layout.solids(id, function(name, _, _, _, w, h, d)
		p.Name, p.Size = name, v(w, h, d)
		if name == "Cover" and h <= 6 then
			assert(check(), id .. " missed low cover")
			passed += 1
		else
			assert(not check(), id .. " unsafe surface")
			blocked += 1
		end
	end)
end
assert(passed >= 16 and blocked > 40, "coverage")
print("Mantle probe OK", passed, "arena ledges", blocked, "rejected surfaces")
