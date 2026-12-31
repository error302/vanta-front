-- Pure client replay check. Engine datatypes, no live tracking or Studio mutations.
local rb = require("@lune/roblox")
local load = require("@lune/luau").load
local fs = require("@lune/fs")
local v = rb.Vector3.new
local function new(kind, name, parent)
	local object = rb.Instance.new(kind)
	object.Name = name
	object.Parent = parent
	return object
end
local function signal()
	local s = {}
	function s:Connect(cb)
		s.callback = cb
		return {
			Disconnect = function()
				s.callback = nil
			end,
		}
	end
	return s
end
local run = { Heartbeat = signal(), RenderStepped = signal() }
local world = new("Folder", "World")
local arena = new("Folder", "VF_Arena", world)
local deck = new("Part", "Deck", arena)
deck.Anchored = true
deck.CanCollide = true
deck.Transparency = 0
deck.Color = rb.Color3.fromRGB(35, 50, 70)
deck.Size = v(100, 2, 100)
deck.CFrame = rb.CFrame.new(0, -1, 0)
local function actor(id)
	local model = new("Model", "Body", world)
	local h = new("Humanoid", "Humanoid", model)
	h.Health = 100
	local head = new("Part", "Head", model)
	head.Archivable = true
	head.CFrame = rb.CFrame.new(id, 5, 0)
	head.Position = v(id, 5, 0)
	local scriptCopy = new("Script", "MustNotCopy", head)
	return {
		UserId = id,
		Character = model,
		GetAttribute = function()
			return false
		end,
	}, head, scriptCopy
end
local victim, selfHead, original = actor(2)
local attacker, eye = actor(15)
local enabled = true
local services = {
	RunService = run,
	ReplicatedStorage = {
		shared = { PresentationMotion = require("../src/shared/PresentationMotion") },
		GetAttribute = function(_, name)
			if name == "VFPvP" then
				return enabled
			end
			return "Active"
		end,
	},
	Players = {
		LocalPlayer = victim,
		GetPlayers = function()
			return { victim, attacker }
		end,
	},
}
local env = table.clone(rb)
local time = 1
env.os = {
	clock = function()
		return time
	end,
}
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.workspace = world
env.require = function(module)
	return module
end
local module = load(fs.readFile("src/client/FinalShot.luau"), { environment = env })()
local link = module.listen()
local body = victim.Character
local host = new("Frame", "Review")
local function show(reduced)
	return module.show(host, body, 15, v(15, 5, 0), v(2, 5, 0), reduced)
end
assert(not show(false), "no frame must use fallback")
for i = 1, 25 do
	time += 0.1
	selfHead.CFrame = rb.CFrame.new(2, 5, i * 0.04)
	eye.Position = v(15, 5, i * 0.1)
	run.Heartbeat.callback()
end
local stop = assert(show(false), "missing clip")
local viewport = host.RecordedPoses
assert(
	not viewport:FindFirstChild("MustNotCopy", true) and original.Parent == selfHead,
	"copied script or touched real actor"
)
local start = viewport:FindFirstChildOfClass("Camera").CFrame.Position
eye.Position = v(5000, 0, 0)
time += 1.2
run.RenderStepped.callback()
assert(
	run.RenderStepped.callback and viewport:FindFirstChildOfClass("Camera").CFrame.Position.X < 20,
	"slow tail follows history"
)
time += 0.17
run.RenderStepped.callback()
assert(not run.RenderStepped.callback, "stop rendering at final recorded pose")
local finish = viewport:FindFirstChildOfClass("Camera").CFrame.Position
assert((finish - v(15, 5, 0)).Magnitude < 0.01 and (finish - start).Magnitude > 0.2, "historical attacker position")
stop()
assert(not run.RenderStepped.callback and #host:GetChildren() == 0, "leaking viewport")
assert(not show(true), "expired history cannot be replayed twice")
eye.Position = v(15, 5, 0)
for _ = 1, 3 do
	time += 0.1
	run.Heartbeat.callback()
end
local still = assert(show(true), "missing reduced motion frame")
assert(not run.RenderStepped.callback, "reduced motion started animation")
still()
enabled = false
time += 0.2
run.Heartbeat.callback()
assert(not show(false), "stale clip on exit")
link:Disconnect()
assert(not run.Heartbeat.callback, "sampling remained active")
print(
	"Historical replay: fallback, motion, terminal ray, no scripts, no live following, cleanup, reduced motion and exit passed"
)
