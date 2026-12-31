-- DEV_ONLY. Run in canonical Edit after tests/Prepare-ZeroMultiplayer.ps1 passes.
local prepared = 0 -- PREFLIGHT
assert(os.time()-prepared >= 0 and os.time()-prepared <= 60)
assert(game.PlaceId==85291622942077 and game.GameId==10787650062 and not game:GetService("RunService"):IsRunning())
local test=game:GetService("StudioTestService")
local ss=game.ServerScriptService
local cl=game.StarterPlayer.StarterPlayerScripts
local tag="VF_Frame71"
assert(not ss:FindFirstChild(tag) and not cl:FindFirstChild(tag))
local s=Instance.new("Script")
s.Name=tag
s.Source=[==[
local test=game:GetService("StudioTestService")
if not game:GetService("RunService"):IsStudio() or test:GetTestArgs()~="VF_Frame71" then return end
local r=game.ReplicatedStorage
local ps=game.Players
local probe=Instance.new("RemoteEvent")
probe.Name="VF_Frame71"
local report={connections=0,clients=0,ballots=0,votes=0,contested=false,active=false,replicated=0,score=0}
local received={}
local ack={}
local function finish(why)
 if report.finish then return end
 report.finish=why
 local json=game.HttpService:JSONEncode(report)
 print("FRAME71_SERVER "..json)
 test:EndTest(json)
end
task.delay(145,function()finish("server watchdog")end)
probe.OnServerEvent:Connect(function(p,k,phase,owner,a,b,menu)
 if k=="hello" and not received[p] then received[p]=true report.clients+=1 end
 if k=="state" and phase=="Active" and owner==r:GetAttribute("VFFlagOwner2") and owner~="" and
  a==r:GetAttribute("VFScoreLumen") and b==r:GetAttribute("VFScoreVanta") and a+b>0 and menu==false and not ack[p] then
  ack[p]=true report.replicated+=1
 end
end)
probe.Parent=r
local function poll(timeout,fn)
 local untilTime=time()+timeout
 repeat if fn() then return true end task.wait(.2) until time()>untilTime
 return false
end
if not poll(85,function()
 report.connections=#ps:GetPlayers()
 return report.connections==2 and report.clients==2
end) then finish("join timeout") return end
local a,b=unpack(ps:GetPlayers())
probe:SetAttribute("Join",true)
if not poll(36,function()
 report.ballots=math.max(report.ballots,r:GetAttribute("VFVotePlayers") or 0)
 report.votes=math.max(report.votes,r:GetAttribute("VFVotes_DeadHarbor") or 0)
 report.mode=r:GetAttribute("VFMatchMode")
 report.phase=r:GetAttribute("VFMatchPhase")
 return report.phase=="Active" and a.Character and b.Character and a.Character.PrimaryPart and b.Character.PrimaryPart
end) then finish("queue timeout") return end
report.active=r:GetAttribute("VFPvP")==true
report.teams={a:GetAttribute("VFTeam"),b:GetAttribute("VFTeam")}
report.deployed=a:GetAttribute("VFDeployReady")=="DeadHarbor" and b:GetAttribute("VFDeployReady")=="DeadHarbor"
local map=workspace:FindFirstChild("VF_Arena")
local zone=map and map:FindFirstChild("Zone2")
if not zone or not report.deployed or not report.teams[1] or report.teams[1]==report.teams[2] then finish("spawn mismatch") return end
local function place(p,x)
 local c=p.Character
 local root=c and c:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local target=zone.Position+Vector3.new(x,3,0)
 if (root.Position-target).Magnitude>2 then c:PivotTo(CFrame.new(target)) end
end
report.contested=poll(5,function()
 place(a,-2.5) place(b,2.5)
 return r:GetAttribute("VFFlag2")=="Contested"
end)
local scored=poll(18,function()
 place(a,-2.5) place(b,13)
 report.owner=r:GetAttribute("VFFlagOwner2")
 report.score=r:GetAttribute("VFScore"..report.teams[1]) or 0
 report.capture=a.Character and a.Character:GetAttribute("VFFlagCaptures")
 return report.owner==report.teams[1] and report.score>0 and report.replicated==2
end)
finish(if scored and report.contested and report.active and report.votes==2 and report.mode=="DOMINATION" and (report.capture or 0)>0 then "pass" else "incomplete")
]==]
local c=Instance.new("LocalScript")
c.Name=tag
c.Source=[==[
local r=game.ReplicatedStorage
local ev=r:WaitForChild("VF_Frame71",80)
if not ev or not game:GetService("RunService"):IsStudio() then return end
local p=game.Players.LocalPlayer
local menu=r:WaitForChild("VF_Menu",40)
repeat task.wait(.25) until p:GetAttribute("VFQueue")=="idle" and p:GetAttribute("VFMenuOpen")
ev:FireServer("hello")
repeat task.wait(.1) until ev:GetAttribute("Join")
menu:FireServer("Queue","DOMINATION")
repeat task.wait(.25) until p:GetAttribute("VFVoteId")
menu:FireServer("MapVote",{id=p:GetAttribute("VFVoteId"),map="DeadHarbor"})
while task.wait(.3) do
 if r:GetAttribute("VFMatchPhase")=="Active" then
  ev:FireServer("state",r:GetAttribute("VFMatchPhase"),r:GetAttribute("VFFlagOwner2"),r:GetAttribute("VFScoreLumen"),r:GetAttribute("VFScoreVanta"),p:GetAttribute("VFMenuOpen"))
 end
end
]==]
s.Parent=ss
c.Parent=cl
task.defer(function()
 local ok,result=pcall(function()return test:ExecuteMultiplayerTestAsync(2,tag) end)
 s:Destroy()
 c:Destroy()
 print("FRAME71_RESULT "..tostring(ok).." "..tostring(result))
end)
return "FRAME71 started"
