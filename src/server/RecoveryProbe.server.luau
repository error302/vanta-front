-- DEV_ONLY / temporary RECOVERY-03 Studio test fixture
local sts = game:GetService("StudioTestService")
if not game:GetService("RunService"):IsStudio() or sts:GetTestArgs() ~= "VF_Recovery03" then return end
local rs = game.ReplicatedStorage
local players = game.Players
local events = {}
local done = false
local function finish(status)
	if done then return end
	done = true
	local summary = status .. " | " .. table.concat(events," | ")
	print("VF_TEST_CHECK",summary)
	sts:EndTest(summary)
end
task.delay(150,function() finish("TIMEOUT "..tostring(#players:GetPlayers()).." clients "..tostring(rs:GetAttribute("VFVotePlayers"))) end)
if game.PlaceId ~= 85291622942077 or game.GameId ~= 10787650062 then finish("IDENTITY") return end
local signal = Instance.new("RemoteEvent")
signal.Name = "DEV_RecoveryProbe"
local ready, entered, exited = {}, {}, {}
signal.OnServerEvent:Connect(function(p, stage)
	if stage == "ready" then ready[p] = true
	elseif stage == "entered" then entered[p] = true
	elseif stage == "exited" then exited[p] = true end
end)
signal.Parent = rs
local function waitFor(stage, check)
	repeat task.wait(.12) until done or check()
	if done then error("timeout") end
	table.insert(events,stage)
	print("VF_TEST_PHASE",stage)
end
local function pair(state)
	local all = players:GetPlayers()
	return #all == 2 and state[all[1]] and state[all[2]]
end
local function voted()
	return rs:GetAttribute("VFVotePlayers") == 2 and rs:GetAttribute("VFVotes_Gridshift") == 2 and rs:GetAttribute("VFVoteEnd") ~= nil
end
local ok, err = pcall(function()
	waitFor("two menus",function() return pair(ready) end)
	signal:FireAllClients("join")
	waitFor("two votes",voted)
	for _,p in players:GetPlayers() do assert(not p:GetAttribute("VFDeployReady"),"early deploy") end
	signal:FireClient(players:GetPlayers()[2],"disconnect")
	waitFor("disconnect cleared",function()
		return #players:GetPlayers()==1 and rs:GetAttribute("VFVotePlayers")==1 and rs:GetAttribute("VFVoteEnd")==nil and rs:GetAttribute("VFVotes_Gridshift")==1
	end)
	sts:AddPlayers(1)
	waitFor("replacement ready",function() return pair(ready) end)
	signal:FireAllClients("join")
	waitFor("countdown restarted",voted)
	waitFor("arena built",function()
		local a=workspace:FindFirstChild("VF_Arena")
		return a and a:GetAttribute("MapId")=="Gridshift" and rs:GetAttribute("VFMatchMode")=="DOMINATION" and rs:GetAttribute("VFPvP")
	end)
	assert(rs:GetAttribute("VFRotationMap")=="Gridshift","wrong map")
	waitFor("both HUDs",function() return pair(entered) end)
	signal:FireAllClients("return")
	waitFor("both menus",function() return pair(exited) end)
	assert(not rs:GetAttribute("VFPvP") and rs:GetAttribute("VFVotePlayers")==0, "not reset")
end)
finish(if ok then "PASS" else tostring(err))
