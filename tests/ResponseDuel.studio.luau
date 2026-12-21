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
if not game:GetService("RunService"):IsStudio() or test:GetTestArgs() ~= "Response09" then
	return
end
local rs = game.ReplicatedStorage
local players = game.Players
local started = os.clock()
local report = { phase = "waiting" }
local ready = {}
local respawns = {}
local resultsAt
rs:GetAttributeChangedSignal("VFMatchPhase"):Connect(function()
	if rs:GetAttribute("VFMatchPhase") == "Results" then
		resultsAt = os.clock()
	end
end)
local event = Instance.new("RemoteEvent")
event.Name = "VF_ResponseCheck"
event.OnServerEvent:Connect(function(p, phase)
	if phase == "VICTORY" or phase == "DEFEAT" then
		report[phase] = true
	end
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
task.delay(780, finish)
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
	if not old or not old:FindFirstChild("Humanoid") or old.Humanoid.Health <= 0 then
		task.wait(1)
		return false
	end
	local hum = old.Humanoid
	task.wait(3.3)
	if rs:GetAttribute("VFMatchPhase") ~= "Active" then
		return false
	end
	event:FireClient(shooter, "burst", victim)
	local sent = os.clock()
	repeat
		task.wait(0.1)
	until hum.Health <= 0 or os.clock() - sent > 18 or rs:GetAttribute("VFMatchPhase") == "Results"
	if rs:GetAttribute("VFMatchPhase") == "Results" then
		return true
	end
	local died = os.clock()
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
		)
		or os.clock() - died > 40
		or rs:GetAttribute("VFMatchPhase") == "Results"
	local current = victim.Character
	local replacement = current and current:FindFirstChild("Humanoid")
	if
		current == old
		or not replacement
		or victim:GetAttribute("VFDeployReady") ~= "DeadHarbor"
		or replacement:GetAttribute("VFCharge") ~= replacement:GetAttribute("VFCapacity")
	then
		return false
	end
	table.insert(respawns, math.round((os.clock() - died) * 1000))
	return true
end
local function score(p)
	return rs:GetAttribute("VFScore" .. p:GetAttribute("VFTeam"))
end
local limit = rs:GetAttribute("VFScoreLimit")
local missed = 0
for i = 1, limit * 2 do
	report.phase = "burst" .. i
	local reverse = (score(a) + score(b) + 1) % 11 == 0
	local ok = if reverse then burst(b, a) else burst(a, b)
	report.score = score(a)
	report.otherScore = score(b)
	if rs:GetAttribute("VFMatchPhase") == "Results" then
		break
	end
	if not ok then
		missed += 1
		report.missed = missed
		continue
	end
	local downs = score(a) + score(b)
	report.respawns = #respawns
	if downs == 1 or downs == 3 or downs == 6 or downs == 9 then
		event:FireClient(a, "streak")
		task.wait(1)
		local h = a.Character.Humanoid
		local used = h:GetAttribute("VFUsed")
		if downs == 1 then
			report.earlyBlocked = used == 0
		elseif downs == 3 then
			report.sweep = used == 1 and h:GetAttribute("VFSweep") ~= nil
		elseif downs == 6 then
			report.blackout = used == 2 and b.Character.Humanoid:GetAttribute("VFBlackout") ~= nil
		else
			report.supply = used == 3
				and h:GetAttribute("VFCharge") == h:GetAttribute("VFCapacity")
				and h:GetAttribute("VFFrag") == 1
				and h:GetAttribute("VFSmoke") == 1
		end
	end
end
repeat
	task.wait(0.05)
until rs:GetAttribute("VFMatchPhase") == "Results"
report.phase = "results"
local ended = resultsAt or os.clock()
table.sort(respawns)
report.medianMs = respawns[math.ceil(#respawns / 2)]
report.maxRespawnMs = respawns[#respawns]
report.score = score(a)
report.otherScore = score(b)
report.win = score(a) > score(b) and rs:GetAttribute("VFMatchWinner") == a:GetAttribute("VFTeam")
repeat
	task.wait(0.05)
until not rs:GetAttribute("VFPvP") and not a:GetAttribute("VFDeployReady") and not b:GetAttribute("VFDeployReady")
report.gapMs = math.round((os.clock() - ended) * 1000)
report.reset = rs:GetAttribute("VFScoreLumen")==0 and rs:GetAttribute("VFScoreVanta")==0 and rs:GetAttribute("VFMatchWinner") == ""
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
rs:GetAttributeChangedSignal("VFMatchPhase"):Connect(function()
	while rs:GetAttribute("VFMatchPhase") == "Results" do
		task.wait(0.15)
		local panel = p.PlayerGui:FindFirstChild("Match", true)
		if panel and panel:IsA("Frame") and panel.Visible then
			for _, v in panel:GetChildren() do
				if v:IsA("TextLabel") and v.Visible and (v.Text == "VICTORY" or v.Text == "DEFEAT") then
					e:FireServer(v.Text)
					return
				end
			end
		end
	end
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
	local initial = target.Character
	for i = 1, 40 do
		local c = target.Character
		if c ~= initial or not c or not c:FindFirstChild("Humanoid") or c.Humanoid.Health <= 0 then
			break
		end
		if not c:FindFirstChild("HumanoidRootPart") or not p.Character or not p.Character:FindFirstChild("Head") then
			break
		end
		local point = c.HumanoidRootPart.Position
		req:FireServer("Pulse", point, i, (point - p.Character.Head.Position).Unit)
		task.wait(0.145)
	end
	local h = p.Character and p.Character:FindFirstChild("Humanoid")
	if h and (h:GetAttribute("VFCharge") or 24) <= 7 then
		req:FireServer("Reload", true)
	end
end)
e:FireServer("ready")
]==]
server.Parent = game.ServerScriptService
client.Parent = game.StarterPlayer.StarterPlayerScripts
task.spawn(function()
	local ok, result = pcall(function()
		return test:ExecuteMultiplayerTestAsync(2, "Response09")
	end)
	server:Destroy()
	client:Destroy()
	print("VF_DUEL_RESULT", ok, tostring(result))
end)
return "started"
