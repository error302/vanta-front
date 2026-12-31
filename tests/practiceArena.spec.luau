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
local function signal()
	local signalObject = {}
	function signalObject:Connect(callback)
		self.handler = callback
		return {
			Disconnect = function()
				self.handler = nil
			end,
		}
	end
	return signalObject
end
local delayed
local deployment = signal()
function p:GetAttributeChangedSignal(name)
	assert(name == "VFDeployReady", "only server deployment drives decor")
	return deployment
end
local services = {
	Players = {
		PlayerAdded = signal(),
		PlayerRemoving = signal(),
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
local bay
local function load(name)
	local make = luau.load(
		"return function(Vector3,Color3,CFrame,Enum,Instance,UDim2,Vector2,workspace,game,task,script,require)\n"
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
		},
		{
			delay = function(seconds, callback)
				assert(seconds == 10, "short lobby grace period")
				delayed = callback
			end,
		},
		{ Parent = { FoundryBay = "FoundryBay" } },
		function(key)
			assert(key == "FoundryBay", "unexpected module")
			return bay
		end
	)
end
bay = load("FoundryBay")
local build = load("PracticeArena")
local training, foundry, lab = load("Training"), load("Foundry"), load("MovementLab")
local parked = rb.Instance.new("Folder")
local practice = training.build(true)
practice.Parent = parked
foundry().Parent = parked
local original = practice.Deck.CFrame
local arena, bind = build(parked, training, foundry, lab)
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
local generated, bindGenerated = build(nil, training, foundry, lab)
assert(generated.VF_Training.Deck.CFrame == original + offset, "Generated fallback")
-- Parked course and cosmetic model have independent pivots in Studio.
local shifted, skin = training.build(true), foundry()
local drift = v(4.55, 2.0375, -3.26)
shifted.Deck.Position += drift
bay(shifted, skin)
local checked = {}
for _, part in skin:GetChildren() do
	assert(part.Anchored and not (part.CanQuery or part.CanTouch or part.CanCollide), "Inert skin")
	if part.Shape == rb.Enum.PartType.Cylinder and math.abs(part.Size.Y - 0.38) < 0.001 then
		for n = 1, 3 do
			local center = v(5 + 10 * n, 5, -18 - 17 * n + 1.03) + drift
			if (part.CFrame.Position - center).Magnitude < 0.001 then
				checked[n] = true
			end
		end
	end
end
assert(checked[1] and checked[2] and checked[3], "Every ring centered on its marker")
local function physical(root)
	local count = 0
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") and (item.CanCollide or item.CanTouch or item.CanQuery) then
			count += 1
		end
	end
	return count
end
local solids = physical(arena)
local decor = arena.VF_Foundry
for _, part in decor:GetChildren() do
	part.CastShadow = true -- parked source can predate the generated shadow policy
end
p.VFDeployReady = "DeadHarbor"
local stop = bind()
assert(stop and not decor.Parent and solids == physical(arena), "harbor-only server omits just the inert panels")
assert(parked.VF_Foundry.Parent == parked and #parked.VF_Foundry:GetChildren() == 327, "source art intact")
p.VFDeployReady = "TrainingFacility"
deployment.handler()
local shadows = 0
for _, part in decor:GetChildren() do
	if part.CastShadow then
		shadows += 1
	end
end
assert(decor.Parent == arena and shadows > 0 and shadows < 327, "retain structural shadows")
local peer = { VFDeployReady = "TrainingFacility", GetAttribute = p.GetAttribute }
local peerEvent = signal()
function peer:GetAttributeChangedSignal()
	return peerEvent
end
services.Players.PlayerAdded.handler(peer)
p.VFDeployReady = nil
deployment.handler()
assert(not delayed and decor.Parent == arena, "remain while another player uses practice")
services.Players.PlayerRemoving.handler(peer)
assert(not peerEvent.handler and delayed, "disconnect starts grace period")
p.VFDeployReady = "TrainingFacility"
deployment.handler()
delayed()
assert(decor.Parent == arena, "quick return reuses panels")
p.VFDeployReady = nil
deployment.handler()
delayed()
assert(
	not decor.Parent and physical(arena) == solids and arena.VF_Training.Deck.CFrame == original + offset,
	"idle cleanup"
)
stop()
assert(not deployment.handler and not services.Players.PlayerAdded.handler, "teardown disconnects listeners")
p.VFDeployReady = "TrainingFacility"
local stopGenerated = bindGenerated()
assert(generated.VF_Foundry and stopGenerated, "already deployed on service start")
p.VFDeployReady = nil
deployment.handler()
stopGenerated()
delayed()
assert(not deployment.handler and not services.Players.PlayerRemoving.handler, "pending cleanup after stop is harmless")
parked.VF_Foundry:GetChildren()[1].CanCollide = true
local mixed, bindMixed = build(parked, training, foundry, lab)
assert(not bindMixed() and mixed.VF_Foundry and physical(mixed) == solids + 1, "retain unrecognized gameplay geometry")
p.VFDeployReady = "TrainingFacility"
print("Practice cladding passed parked, generated, concurrent users, leave, rejoin and teardown", shadows, "shadows")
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
