local map = assert(workspace:FindFirstChild("VF_Training"), "Missing map")
local counts = {}
for _, p in map:GetChildren() do
	assert(p.Anchored, p.Name)
	assert(p.CanCollide == p.CanQuery, p.Name)
	counts[p.Name] = (counts[p.Name] or 0) + 1
end
assert(counts.Marker == 3 and counts.Landing == 3 and counts.Steps == 6, "Unexpected course layout")
local pads = 0
for _, s in workspace:GetDescendants() do
	if s:IsA("SpawnLocation") and s.Enabled then
		pads += 1
	end
end
assert(pads == 1, "Expected one active spawn")
local function hit(x, z, name)
	local result = workspace:Raycast(Vector3.new(x, 26, z), Vector3.new(0, -30, 0))
	assert(result and result.Instance.Name == name, name)
end
hit(-25, -24, "Steps")
hit(-25, -40, "Launch")
hit(-23, -53, "Landing")
hit(-23, -48, "Deck")
hit(15, -35, "Marker")
hit(55, -30, "SideWall")
hit(0, -91, "EndWall")
return "PASS: 7 rays, anchored geometry, one spawn, course counts"
