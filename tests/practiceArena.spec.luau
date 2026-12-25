-- Build the real practice models and exercise a trial in server-local coordinates.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local v = rb.Vector3.new
local world = rb.Instance.new("Folder")
local now = 0
local tick
local h = { Health = 100, HipHeight = 2, FloorMaterial = rb.Enum.Material.Concrete, RootPart = { Size = v(2, 2, 1) } }
local p = { VFDeployReady = "TrainingFacility", Character = {
	FindFirstChildOfClass = function()
		return h
	end,
} }
for _, obj in { p, h } do
	function obj:GetAttribute(key)
		return self[key]
	end
	function obj:SetAttribute(key, value)
		self[key] = value
	end
end
local services = {
	Players = {
		GetPlayers = function()
			return { p }
		end,
	},
	RunService = { Heartbeat = {
		Connect = function(_, f)
			tick = f
		end,
	} },
}
local function load(name)
	local make = luau.load(
		"return function(Vector3,Color3,CFrame,Enum,Instance,UDim2,Vector2,workspace,game)\n"
			.. fs.readFile("src/server/" .. name .. ".luau")
			.. "\nend"
	)()
	return make(
		rb.Vector3,
		rb.Color3,
		rb.CFrame,
		rb.Enum,
		rb.Instance,
		rb.UDim2,
		rb.Vector2,
		if name == "TimeTrial"
			then {
				GetServerTimeNow = function()
					return now
				end,
			}
			else world,
		{
			GetService = function(_, service)
				return services[service]
			end,
		}
	)
end
local build = load("PracticeArena")
local training, foundry, lab = load("Training"), load("Foundry"), load("MovementLab")
local parked = rb.Instance.new("Folder")
local practice = training.build(true)
practice.Parent = parked
foundry().Parent = parked
local original = practice.Deck.CFrame
local arena = build(parked, training, foundry, lab)
local offset = arena:GetAttribute("Origin")
assert(practice.Deck.CFrame == original and practice.Parent == parked, "Keep parked range intact")
assert(arena.VF_Training.Deck.CFrame == original + offset, "Translate clone once")
assert(arena.VF_MovementLab.Incline.CFrame.Position.X > 900, "Movement lane offset")
assert(arena.VF_Foundry and not arena.SpawnLocation.Enabled, "Foundry staged without spawn competition")
local markers = 0
for _, o in arena.VF_Training:GetChildren() do
	if o.Name == "Marker" and o.CanQuery then
		markers += 1
	end
end
assert(markers == 3, "Three hittable panels")
local generated = build(nil, training, foundry, lab)
assert(generated.VF_Training.Deck.CFrame == original + offset, "Generated fallback")
rb.Instance.new("Script").Parent = practice
assert(not pcall(build, parked, training, foundry, lab), "No embedded scripts")
load("TimeTrial")(offset)
local function step(pos)
	now += 1
	h.RootPart.Position = pos + v(0, 3, 0)
	tick(1)
end
local start = v(-25, 0.2, -14)
step(start)
assert(not h.TrialPad, "Ignore world-space start")
step(start + offset)
assert(h.TrialPad == 1, "Start on offset line")
p.VFDeployReady = "DeadHarbor"
step(start + offset)
assert(not h.TrialPad and not h.TrialStart, "Changing maps clears timer")
p.VFDeployReady = "TrainingFacility"
for i, pad in { start, v(-25, 4.7, -40), v(-23, 4.7, -53), v(-28, 4.7, -65), v(-23, 4.7, -77) } do
	step(pad + offset)
	assert(h.TrialPad == i, "Advance one checkpoint")
end
assert(p.TrialBest == 4 and h.TrialRecord, "Session record at finish")
print(
	"Practice arena passed parked and generated range, inert models, movement lane, three targets and five trial gates"
)
