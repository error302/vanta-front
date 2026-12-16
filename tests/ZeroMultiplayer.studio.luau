-- DEV_ONLY. Run in Studio Edit plugin context only. See docs/evidence/M1-05-D.
assert(game.PlaceId == 85291622942077 and not game:GetService("RunService"):IsRunning(), "Open VANTA FRONT in Edit")
workspace:SetAttribute("VF05DResult", nil)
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
local report={}
local ev=Instance.new("RemoteEvent")
ev.Name="VF05D"
ev.Parent=game.ReplicatedStorage
local ready={}
local started=false
ev.OnServerEvent:Connect(function(p,data)
 if data=="ready" then ready[p]=true
 local list=ps:GetPlayers()
 if #list==2 and ready[list[1]] and ready[list[2]] and not started then
 started=true
 report.actor=list[1].Name
 report.count=#list
 ev:FireAllClients(list[1])
 end
 else report[p.Name]=data if p.Name==report.actor then ev:SetAttribute("Done",true) end end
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
local c=p.Character or p.CharacterAdded:Wait()
local h=c:WaitForChild("Humanoid")
local r=c:WaitForChild("HumanoidRootPart")
local run=game:GetService("RunService")
local req=game.ReplicatedStorage:WaitForChild("VF_Request")
ev.OnClientEvent:Connect(function(actor)
 local own=p==actor
 r.CFrame=CFrame.new(if own then -47 else -44,3.8,if own then -23 else -29)
 local result={modes="",seen=0,minY=10,maxY=-10}
 local last=""
 local moving=false
 run:BindToRenderStep("VFAudit",490,function()
 if moving then h:Move(Vector3.new(0,0,-1),false) end
 local ac=actor.Character local ah=ac and ac:FindFirstChildOfClass("Humanoid")
 if not ah or not ah.RootPart then return end
 local m=ah:GetAttribute("VFMode") or "?"
 if m~=last then result.modes..=" "..m last=m end
 local suit=workspace:FindFirstChild(if own then "VF_CyberZero" else "VF_Observer_"..actor.UserId)
 if suit and suit:FindFirstChild("LowerTorso") then
 local y=suit.LowerTorso.Position.Y-ah.RootPart.Position.Y
 result.seen+=1
 result.minY=math.min(y,result.minY)
 result.maxY=math.max(y,result.maxY)
 result[m]=math.min(result[m] or 10,y)
 result.hidden=ac.LowerTorso.LocalTransparencyModifier
 result.yaw=ah:GetAttribute("VFFacing")
 result.pieces=#suit:GetChildren()
 end
 end)
 task.wait(4)
 if own then
 moving=true
 req:FireServer("Sprint",true)
 task.wait(0.84) req:FireServer("Crouch",true)
 task.wait(0.48) req:FireServer("Crouch",false)
 task.wait(0.32) req:FireServer("Evade",true)
 task.wait(0.25) req:FireServer("Prone",true)
 task.wait(0.68) moving=false
 task.wait(3) req:FireServer("Prone",true)
 task.wait(1.5)
 r.CFrame=CFrame.new(-47,3.8,-23)
 task.wait(1)
 moving=true
 task.wait(0.7) req:FireServer("Evade",true)
 task.wait(0.23) req:FireServer("Prone",true)
 task.wait(0.68) moving=false
 task.wait(3)
 else repeat task.wait(0.2) until ev:GetAttribute("Done") end
 run:UnbindFromRenderStep("VFAudit")
 ev:FireServer(result)
end)
repeat task.wait(0.25) until workspace:FindFirstChild("VF_CyberZero")
task.wait(10)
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
