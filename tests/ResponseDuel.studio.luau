-- DEV_ONLY. Run in Edit on an isolated local DeadHarbor-Response place.
assert(
	game.PlaceId == 0
		and string.match(game.Name, "^DeadHarbor%-Response")
		and not game:GetService("RunService"):IsRunning(),
	"Use only a local Response build in Edit"
)
local test = game:GetService("StudioTestService")
local server = Instance.new("Script")
local client = Instance.new("LocalScript")
server.Name = "VF_ResponseCheck"
client.Name = server.Name
server.Source = [==[
local test = game:GetService("StudioTestService")
if not game:GetService("RunService"):IsStudio() or test:GetTestArgs() ~= "Response08" then
	return
end
local rs = game.ReplicatedStorage
local players = game.Players
local started = os.clock()
local report = { phase = "waiting" }
local ready = {}
local event = Instance.new("RemoteEvent")
event.Name = "VF_ResponseCheck"
event.OnServerEvent:Connect(function(p, phase)
	if phase == "ready" then
		ready[p] = true
	end
	if phase == "confirmed" then
		report.confirmed = true
	end
	if phase == "review" then
		report.review = true
	end
	if phase == "readyHUD" then
		report.readyHUD = true
	end
	if phase == "usedHUD" then
		report.usedHUD = true
	end
end)
event.Parent = rs
local function finish()
	report.elapsed = math.round(os.clock() - started)
	test:EndTest(game:GetService("HttpService"):JSONEncode(report))
end
task.delay(90, finish)
repeat
	task.wait(0.25)
until #players:GetPlayers() == 2 and ready[players:GetPlayers()[1]] and ready[players:GetPlayers()[2]]
report.phase = "deploy"
event:FireAllClients("deploy")
repeat
	task.wait(0.2)
until rs:GetAttribute("VFPvP") and rs:GetAttribute("VFMatchPhase") == "Active"
local a, b = unpack(players:GetPlayers())
report.phase = "active"
report.opposing = a:GetAttribute("VFTeam") ~= b:GetAttribute("VFTeam")
local function burst(shooter, victim)
	local old = victim.Character
	local hum = old.Humanoid
	task.wait(3.6)
	event:FireClient(shooter, "burst", victim)
	local sent = os.clock()
	repeat
		task.wait(0.1)
	until hum.Health <= 0 or os.clock() - sent > 6
	if hum.Health > 0 then
		return false
	end
	repeat
		task.wait(0.1)
	until (
			victim.Character
			and victim.Character ~= old
			and victim.Character:FindFirstChild("Humanoid")
			and victim.Character.Humanoid:GetAttribute("VFCharge")
		) or os.clock() - sent > 12
	return victim.Character ~= nil
		and victim.Character ~= old
		and victim:GetAttribute("VFDeployReady") == "DeadHarbor"
		and victim.Character.Humanoid:GetAttribute("VFCharge") == 24
end
for i = 1, 3 do
	report.phase = "burst" .. i
	if not burst(a, b) then
		finish()
		return
	end
	report.respawns = i
	if i == 1 then
		event:FireClient(a, "streak")
		task.wait(0.8)
		report.earlyBlocked = a.Character.Humanoid:GetAttribute("VFUsed") == 0
	end
end
report.downs = a.Character:GetAttribute("VFPracticeDowns")
report.ammo = a.Character.Humanoid:GetAttribute("VFCharge")
report.score = rs:GetAttribute("VFScore" .. a:GetAttribute("VFTeam"))
event:FireClient(a, "streak")
task.wait(1)
report.sweep = a.Character.Humanoid:GetAttribute("VFUsed") == 1 and a.Character.Humanoid:GetAttribute("VFSweep") ~= nil
report.returnFire = burst(b, a)
report.otherScore = rs:GetAttribute("VFScore" .. b:GetAttribute("VFTeam"))
report.phase = "finished"
finish()
]==]
client.Source = [==[
if not game:GetService("RunService"):IsStudio() then
	return
end
local p = game.Players.LocalPlayer
local rs = game.ReplicatedStorage
local e = rs:WaitForChild("VF_ResponseCheck", 30)
if not e then
	return
end
local menu = rs:WaitForChild("VF_Menu")
local req = rs:WaitForChild("VF_Request")
repeat
	task.wait(0.15)
until p:GetAttribute("VFMenuOpen") == true and p.Character and p.Character:FindFirstChild("Head")
rs.VF_Response.OnClientEvent:Connect(function(_, _, hit)
	if hit then
		e:FireServer("confirmed")
	end
end)
rs.VF_DeathReview.OnClientEvent:Connect(function()
	e:FireServer("review")
end)
e.OnClientEvent:Connect(function(cmd, target)
	if cmd == "deploy" then
		menu:FireServer("Deploy", "DeadHarbor")
		return
	end
	if cmd == "streak" then
		local hud = p.PlayerGui:FindFirstChild("ScorestreakProgress", true)
		local function check(expected, msg)
			if not hud or not hud.Visible then
				return
			end
			for _, v in hud:GetDescendants() do
				if v:IsA("TextLabel") and v.Text == expected and v.Parent.Visible then
					e:FireServer(msg)
				end
			end
		end
		check("READY", "readyHUD")
		req:FireServer("Streak")
		task.wait(0.55)
		check("USED", "usedHUD")
		return
	end
	for i = 1, 12 do
		local c = target.Character
		if not c or not c:FindFirstChild("Humanoid") or c.Humanoid.Health <= 0 then
			break
		end
		local point = c.HumanoidRootPart.Position
		req:FireServer("Pulse", point, i, (point - p.Character.Head.Position).Unit)
		task.wait(0.18)
	end
end)
e:FireServer("ready")
]==]
server.Parent = game.ServerScriptService
client.Parent = game.StarterPlayer.StarterPlayerScripts
task.spawn(function()
	local ok, result = pcall(function()
		return test:ExecuteMultiplayerTestAsync(2, "Response08")
	end)
	server:Destroy()
	client:Destroy()
	print("VF_DUEL_RESULT", ok, tostring(result))
end)
return "started"
