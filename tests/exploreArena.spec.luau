-- Actual MatchArena staging and spawn handoff without launching Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local maps = require("../src/shared/MapRotationConfig")
local layout = require("../src/shared/ArenaLayout")
local world = rb.Instance.new("Folder")
local game = { ReplicatedStorage = { shared = { ArenaLayout = layout, DeadHarbor = require("../src/shared/DeadHarbor"), HarborArrivals = require("../src/shared/HarborArrivals") } } }
local arena = luau.load("return function(game, workspace, require, Instance, Enum, Color3, Vector3, CFrame, RaycastParams)\n" .. fs.readFile("src/server/MatchArena.luau") .. "\nend")()(game, world, function(dep) return dep end, rb.Instance, rb.Enum, rb.Color3, rb.Vector3, rb.CFrame, { new = function() return {} end })
local count = 0
local function check(ok, label)
 assert(ok, label)
 count += 1
end
local previous
for _, map in maps.List() do
 if map.id == "DeadHarbor" then continue end
 arena.build(map.id, "EXPLORE")
 local staged = world:FindFirstChild("VF_Arena")
 check(staged and staged:GetAttribute("MapId") == map.id, "correct map id staged")
 check(staged:GetAttribute("ArenaOrigin") == rb.Vector3.new(450, 0, 0), "correct existing arena origin")
 check(#world:GetChildren() == 1, "one arena only")
 check(not staged:FindFirstChild("Zone1"), "exploration does not present a mission objective")
 check(not previous or previous.Parent == nil, "old map removed on transition")
 local half, depth = layout.dimensions(map.id)
 for _, team in {"Lumen", "Vanta"} do
  local frame = arena.spawn(team, false, true, {}, 100, nil)
  local p = frame.Position - staged:GetAttribute("ArenaOrigin")
  check(math.abs(p.X) < half and math.abs(p.Z) < depth and p.Y == 4, map.id .. " spawn inside existing floor")
  for _, part in staged:GetChildren() do
   if part.Name == "Cover" or part.Name == "Partition" then
    local delta = frame.Position - part.Position
    check(math.abs(delta.X) > part.Size.X/2 or math.abs(delta.Z) > part.Size.Z/2, "spawn clear of solids")
   end
  end
 end
 previous = staged
end
arena.clear()
check(#world:GetChildren() == 0, "arena removed on return")
print("Actual MatchArena exploration staging and spawn: " .. count .. " checks passed")
