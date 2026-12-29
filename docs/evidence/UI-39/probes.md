# UI-39 solo Studio probes

Run in Client only. Use the phone and tablet presets in README, in LandscapeLeft. For synthetic touch and deployment see [the FPS-38 snippets](../FPS-38/probes.md). Run each group separately. Phone and tablet checks used the same drag probe. The relay fixture below runs only in temporary solo Play after the timing sample. Stop Play after the fixture.

## Visible text fit
```luau
local p=game.Players.LocalPlayer local root=p.PlayerGui local clipped={} for _,v in root:GetDescendants() do if (v:IsA("TextLabel") or v:IsA("TextButton")) and v.Visible and not v.TextFits and #v.Text>0 then local s=v.Parent local show=true while s and s~=root do if (s:IsA("GuiObject") and not s.Visible) or (s:IsA("ScreenGui") and not s.Enabled) then show=false end s=s.Parent end if show then table.insert(clipped,{v.Name,v.Text:sub(1,38),tostring(v.AbsoluteSize)}) end end end return clipped
```

## Static spawn, ten seconds
```luau
local p=game.Players.LocalPlayer local cam=workspace.CurrentCamera
local function sample(label)
 local times={} local t,gpu,cpu=0,0,0 local stats=game.Stats local run=game:GetService("RunService")
 local start=cam.CFrame
 repeat local dt=run.PreRender:Wait() t+=dt gpu+=stats.RenderGPUFrameTime cpu+=stats.RenderCPUFrameTime table.insert(times,dt*1000) until t>=10
 table.sort(times) local n=#times
 return {label=label,preset=p:GetAttribute("VFGraphicsPreset"),n=n,fps=n/t,p50=times[math.ceil(n*.5)],p95=times[math.ceil(n*.95)],gpu=gpu*1000/n,cpu=cpu*1000/n,pos=tostring(start.Position),move=(start.Position-cam.CFrame.Position).Magnitude,turn=(start.LookVector-cam.CFrame.LookVector).Magnitude,live=not p:GetAttribute("VFMenuOpen"),size=tostring(cam.ViewportSize)}
end
return sample("desktop10")
```
Change the label for tablet and phone. The first series used 2.5 seconds. For the Low trial on tablet replace the final return with the following.
```luau
local saved=p:GetAttribute("VFGraphicsPreset") p:SetAttribute("VFGraphicsPreset","Low") task.wait(1.2) local ok,res=pcall(sample,"tabletLow10") p:SetAttribute("VFGraphicsPreset",saved) return res
```

## Snapshot while live
```luau
local p=game.Players.LocalPlayer local h=p.Character.Humanoid local ui=p.PlayerGui local m=ui:FindFirstChild("Magazine",true) local c=ui:FindFirstChild("ObjectiveCard",true) local r={health=h.Health,display=ui:FindFirstChild("HealthValue",true).Text,rounds=h:GetAttribute("VFCharge"),relay=game.ReplicatedStorage:GetAttribute("RelayIndex"), hud={},steps={}} for _,v in m:GetDescendants() do if v:IsA("TextLabel") then table.insert(r.hud,v.Text) end end for _,v in c:GetChildren() do if v.Name:match("RelayStep") then table.insert(r.steps,v.BackgroundColor3:ToHex()) end end return r
```

## Synthetic second stage and low clock
```luau
local rs=game.ReplicatedStorage local p=game.Players.LocalPlayer local c=p.PlayerGui:FindFirstChild("ObjectiveCard",true) if not c or not c.Parent.Enabled then return "inactive" end local before={} local values={RelayIndex=2,RelayHold=50,RelayDeadline=workspace:GetServerTimeNow()+8} for k,v in values do before[k]=rs:GetAttribute(k) rs:SetAttribute(k,v) end task.wait(.24) local f=c.LinkProgress local r={steps={},labels={},fraction=f.AbsoluteSize.X/c.RelayStep2.AbsoluteSize.X,visible=f.Visible} for _,o in c:GetChildren() do if o.Name:match("RelayStep") then r.steps[o.Name]=o.BackgroundColor3:ToHex() elseif o:IsA("TextLabel") then table.insert(r.labels,{o.Text,o.TextColor3:ToHex()}) end end for k,v in values do if rs:GetAttribute(k)==v then rs:SetAttribute(k,before[k]) end end return r
```
