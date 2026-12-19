-- DEV_ONLY. Run lune run tests/ProbeHarbor.luau <tag> after BuildHarbor.
-- Play the separate Probe file, manually deploy and leave controls untouched.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local tag = assert(require("@lune/process").args[1], "Supply the harbor build tag")
assert(tag:match("^[%w_-]+$"))
local input = "places/DeadHarbor-" .. tag .. ".rbxl"
local output = "places/Probe-" .. tag .. ".rbxl"
assert(not fs.isFile(output), "Existing probe preserved. Use a fresh tag.")
local place = rb.deserializePlace(fs.readFile(input))
assert(place.ReplicatedStorage:GetAttribute("VFMap") == "DeadHarbor", "Expected the Dead Harbor build")
assert(place.ServerScriptService.server:FindFirstChild("HarborOpponents"), "Rebuild with harbor opponents")
local probe = rb.Instance.new("LocalScript")
probe.Name = "DEV_ONLY_NovaProbe"
probe.Source = [=[
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local storage = game:GetService("ReplicatedStorage")
if storage:GetAttribute("VFMap") ~= "DeadHarbor" then return end
local p = game.Players.LocalPlayer
local function deployed()
	return p:GetAttribute("VFDeployReady") == "DeadHarbor" and p:GetAttribute("VFMenuOpen") == false
end
local function waitFor(limit, predicate)
	local deadline = os.clock() + limit
	repeat
		if predicate() then return true end
		task.wait(0.05)
	until os.clock() >= deadline
	return false
end
local function log(message)
	print("[DEV_ONLY] NOVA " .. message)
end
log("waiting for manual deployment")
if not waitFor(300, deployed) then log("deployment timeout") return end
local folder = workspace:WaitForChild("VF_Opponents", 8)
local bot = folder and folder:WaitForChild("NOVA", 5)
local torso = bot and bot:WaitForChild("Torso", 5)
if not torso then log("missing target") return end
local character = p.Character
local h = character and character:FindFirstChildOfClass("Humanoid")
if not h then log("missing character") return end
local function active()
	return deployed() and p.Character == character and h.Health > 0 and bot.Parent ~= nil
end
local start = workspace:GetServerTimeNow()
local healthStart = h.Health
local initialDowns = character:GetAttribute("VFPracticeDowns") or 0
local requests, replies, hits, shots, lost = 0, 0, 0, 0, 0
local previous = healthStart
local a = h.HealthChanged:Connect(function(hp)
	lost += math.max(0, previous - hp)
	previous = hp
end)
local b = bot:GetAttributeChangedSignal("VFFired"):Connect(function() shots += 1 end)
local c = storage.VF_Response.OnClientEvent:Connect(function(owner, _, hit)
	if owner ~= character then return end
	replies += 1
	if hit then hits += 1 end
end)
log("deployed, observing return fire")
waitFor(12, function() return not active() or (shots >= 1 and lost > 0) or shots >= 3 end)
log(string.format("observed shots=%d healthLost=%.1f elapsed=%.1f", shots, lost, workspace:GetServerTimeNow()-start))
while requests < 18 and active() and bot:GetAttribute("VFBotDown") == false do
	storage.VF_Request:FireServer("Pulse", torso.Position)
	requests += 1
	task.wait(0.27)
end
task.wait(0.45)
local down = bot:GetAttribute("VFBotDown") == true
local downs = (character:GetAttribute("VFPracticeDowns") or 0) - initialDowns
log(string.format("sent=%d replies=%d hits=%d hp=%s down=%s credited=%d", requests, replies, hits,
	tostring(bot:GetAttribute("VFBotHealth")), tostring(down), downs))
local revived = down and waitFor(13, function()
	return bot:GetAttribute("VFBotDown") == false and bot:GetAttribute("VFBotHealth") == 100
end)
a:Disconnect()
b:Disconnect()
c:Disconnect()
local passed = active() and revived and shots > 0 and hits >= 5 and downs == 1
log(string.format("respawn=%s shots=%d healthLost=%.1f result=%s", tostring(revived), shots, lost,
	if passed then "PASS" else "CHECK"))
]=]
luau.load(probe.Source)
probe.Parent = place.StarterPlayer.StarterPlayerScripts
fs.writeFile(output, rb.serializePlace(place))
print("DEV_ONLY local probe", output)
