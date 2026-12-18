-- DEV_ONLY. Use tests/Prepare-ZeroMultiplayer.ps1 to prepare a short-lived Edit snippet.
local preparedAt = 0 -- MEMORY_PREFLIGHT
local age = os.time() - preparedAt
assert(age >= 0 and age <= 60, "Run Prepare-ZeroMultiplayer.ps1 on the Studio host before testing")
assert(game.PlaceId == 85291622942077 and not game:GetService("RunService"):IsRunning(), "Open VANTA FRONT in Edit")
assert(workspace:GetAttribute("VF05DResult") == nil, "Archive the previous result first")
local st = game:GetService("StudioTestService")
local root = game.ServerScriptService
local sc = game.StarterPlayer.StarterPlayerScripts
assert(sc.client:FindFirstChild("ZeroObservers"))
assert(not root:FindFirstChild("VF05D") and not sc:FindFirstChild("VF05D"), "Existing VF05D test detected")
local s = Instance.new("Script")
s.Name = "VF05D"
s.Source = [==[local st=game:GetService("StudioTestService")
if not game:GetService("RunService"):IsStudio() or st:GetTestArgs()~="VF05D" then return end
local ps=game.Players
-- Flat elevated course avoids walls, bots and automatic mantles.
local lane=Instance.new("Part")
lane.Anchored=true lane.Size=Vector3.new(50,1,500)
lane.Position=Vector3.new(0,79.5,-175) lane.Parent=workspace
local report={phases={},version=2}
local ev=Instance.new("RemoteEvent")
ev.Name="VF05D"
ev.Parent=game.ReplicatedStorage
local ready={}
local warm={}
local started=false
ev.OnServerEvent:Connect(function(p,data)
 if typeof(data)=="string" then
  report.phases[p.Name]=data
  if data~="ready" and data~="warm" then return end
 end
 if data=="warm" then
 warm[p]=true
 local list=ps:GetPlayers()
 if #list==2 and warm[list[1]] and warm[list[2]] then ev:SetAttribute("Go",true) end
 return
 end
 if data=="ready" then ready[p]=true
 local list=ps:GetPlayers()
 if #list==2 and ready[list[1]] and ready[list[2]] and not started then
 started=true
 report.actor=list[1].Name
 report.count=#list
 ev:FireAllClients(list[1])
 end
 else report[p.Name]=data report.phases[p.Name]="finished" if p.Name==report.actor then ev:SetAttribute("Done",true) end end
end)
for i=1,105 do task.wait(1) if report.count and report.Player1 and report.Player2 then break end end
report.n=#ps:GetPlayers()
st:EndTest(game:GetService("HttpService"):JSONEncode(report))]==]
s.Parent = root
local c = Instance.new("LocalScript")
c.Name = "VF05D"
c.Source = [==[if not game:GetService("RunService"):IsStudio() then return end
local ev=game.ReplicatedStorage:WaitForChild("VF05D",15) if not ev then return end
local p=game.Players.LocalPlayer
ev:FireServer("awaiting live rig")
local h,r
repeat
 task.wait(.1)
 local c=p.Character
 h=c and c:FindFirstChildOfClass("Humanoid")
 r=h and h.Health>0 and h.RootPart
until r and workspace:FindFirstChild("VF_CyberZero")
local run=game:GetService("RunService")
local req=game.ReplicatedStorage:WaitForChild("VF_Request")
ev.OnClientEvent:Connect(function(actor)
 local own=p==actor
 ev:FireServer("warming up")
 r.CFrame=CFrame.new(if own then 0 else 8,84,0)
 local result={modes="",seen=0,minY=10,maxY=-10}
 local last=""
 local moving=false
 local prev=nil
 result.stats={}
 -- DEV_ONLY bracket callbacks at camera+1 and character+1, including any other work in those intervals.
 local frames,localView,peers={},{},{}
 local collecting=false
 local function bracket(name,priority,samples)
  local start=0
  run:BindToRenderStep(name.."Start",priority,function() start=os.clock() end)
  run:BindToRenderStep(name.."End",priority+2,function()
   if collecting then table.insert(samples,(os.clock()-start)*1000) end
  end)
 end
 bracket("VFLocal",Enum.RenderPriority.Camera.Value,localView)
 bracket("VFPeers",Enum.RenderPriority.Character.Value,peers)
 run:BindToRenderStep("VFAudit",490,function(dt)
 if collecting then table.insert(frames,dt*1000) end
 if moving then h:Move(Vector3.new(0,0,-1),false) end
 local ac=actor.Character local ah=ac and ac:FindFirstChildOfClass("Humanoid")
 if not ah or not ah.RootPart then return end
 local m=ah:GetAttribute("VFMode") or "?"
 if ah.RootPart.Position.Y<75 then return end
 if not own then
 local cam=workspace.CurrentCamera
 cam.CameraType=Enum.CameraType.Scriptable
 local pos=ah.RootPart.Position
 cam.CFrame=CFrame.lookAt(pos+Vector3.new(8,1,4),pos-Vector3.yAxis)
 end
 if m~=last then result.modes..=" "..m last=m end
 local suit=workspace:FindFirstChild(if own then "VF_CyberZero" else "VF_Observer_"..actor.UserId)
 if suit and suit:FindFirstChild("LowerTorso") then
 local y=suit.LowerTorso.Position.Y-ah.RootPart.Position.Y
 local f=result.stats[m] or {frames=0,mid=0,step=0,span=0,gap=0,z=ah.RootPart.Position.Z}
 result.stats[m]=f
 f.frames+=1
 if not own then
 local _,visible=workspace.CurrentCamera:WorldToViewportPoint(suit.LowerTorso.Position)
 if visible then f.inView=(f.inView or 0)+1 end
 end
 f.gap=math.max(f.gap,dt)
 f.step=math.max(f.step,math.abs(y-(prev or y)))
 f.span=math.max(f.span,math.abs((suit.LeftFoot.Position-suit.RightFoot.Position).Z))
 if y < -1.25 and y > -2.55 then f.mid+=1 end
 prev=y
 f.travel=math.abs(ah.RootPart.Position.Z-f.z)
 result.seen+=1
 result.minY=math.min(y,result.minY)
 result.maxY=math.max(y,result.maxY)
 result[m]=math.min(result[m] or 10,y)
 result.hidden=ac.LowerTorso.LocalTransparencyModifier
 result.yaw=ah:GetAttribute("VFFacing")
 result.pieces=#suit:GetChildren()
 end
 end)
 local stable=0
 repeat
 local dt=run.RenderStepped:Wait()
 stable=if dt<0.32 and result.seen>0 then stable+1 else 0
 until stable>=30
 ev:FireServer("warm")
 repeat task.wait(0.1) until ev:GetAttribute("Go")
 ev:FireServer("running route")
 collecting=true
 result.viewport=tostring(workspace.CurrentCamera.ViewportSize)
 local visibleSuit=workspace:FindFirstChild(if own then "VF_CyberZero" else "VF_Observer_"..actor.UserId)
 local head=visibleSuit and visibleSuit:FindFirstChild("Head")
 result.head=head and head.ClassName
 result.visor=0
 if head then
  for _,part in head:GetChildren() do
   if part.Name=="Crimson" and part.Anchored and not (part.CanCollide or part.CanTouch or part.CanQuery) then result.visor+=1 end
  end
 end
 task.wait(1)
 if own then
 moving=true
 req:FireServer("Sprint",true)
 task.wait(1.25) req:FireServer("Crouch",true)
 task.wait(0.48) req:FireServer("Crouch",false)
 task.wait(0.75) req:FireServer("Evade",true)
 task.wait(0.25) req:FireServer("Prone",true)
 task.wait(0.68) moving=false
 task.wait(1.5) req:FireServer("Prone",true)
 task.wait(1.5)
 moving=true
 task.wait(1.6) req:FireServer("Crouch",true)
 task.wait(0.58) req:FireServer("Crouch",false)
 task.wait(1) req:FireServer("Evade",true)
 task.wait(0.23) req:FireServer("Prone",true)
 task.wait(0.68) moving=false
 task.wait(1.6)
 else repeat task.wait(0.2) until ev:GetAttribute("Done") end
 run:UnbindFromRenderStep("VFAudit")
 collecting=false
 for _,name in {"VFLocal","VFPeers"} do
  run:UnbindFromRenderStep(name.."Start")
  run:UnbindFromRenderStep(name.."End")
 end
 local function summary(samples)
  table.sort(samples)
  local n=#samples
  return {n=n,median=samples[math.ceil(n*.5)],p95=samples[math.ceil(n*.95)],max=samples[n]}
 end
 result.ms={frame=summary(frames),localView=summary(localView),peer=summary(peers)}
 ev:FireServer(result)
end)
ev:FireServer("placing rig")
r.CFrame=CFrame.new(0,84,0)
task.wait(5)
ev:FireServer("ready")]==]
c.Parent = sc
task.spawn(function()
	local ok, res = pcall(function()
		return st:ExecuteMultiplayerTestAsync(2, "VF05D")
	end)
	s:Destroy()
	c:Destroy()
	workspace:SetAttribute("VF05DResult", tostring(ok) .. " " .. tostring(res))
end)
return "started"
