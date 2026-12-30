local p = game.Players.LocalPlayer
local run = game:GetService("RunService")
local cam = workspace.CurrentCamera
local root = p.Character.HumanoidRootPart
local h = p.Character.Humanoid
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
local quality = require(p.PlayerScripts:FindFirstChild("HarborQuality", true))
local rain = workspace.VF_Port.Squall:FindFirstChildOfClass("ParticleEmitter")
local visibleRate = {}
local reducedTime = 0
local misses = 0
local skips = 0
local slow19 = 0
local slow25 = 0
local shadowSeconds = 0
local duration = 0
local stats = game:GetService("Stats")
local totals = {
	RenderGPUFrameTime = 0,
	RenderCPUFrameTime = 0,
	SceneDrawcallCount = 0,
	SceneTriangleCount = 0,
	ShadowsDrawcallCount = 0,
	UI2DDrawcallCount = 0,
	PhysicsStepTime = 0,
}
local frames, first, third = {}, {}, {}
local m = {
	clock = game.Lighting.ClockTime,
	start = tostring(root.Position),
	size = tostring(cam.ViewportSize),
	preset = p:GetAttribute("VFGraphicsPreset"),
	modes = {},
	cloud = 0,
	moving = 0,
	deployed = 0,
}
local function report(t)
	local n = #t
	if n == 0 then
		return {}
	end
	table.sort(t)
	local total, slow = 0, 0
	for _, dt in t do
		total += dt
		if dt > 50 then
			slow += 1
		end
	end
	return {
		n = n,
		fps = 1000 * n / total,
		p50 = t[math.ceil(n * 0.5)],
		p95 = t[math.ceil(n * 0.95)],
		p99 = t[math.ceil(n * 0.99)],
		max = t[n],
		over50 = slow,
	}
end
local name = "VFRoute52"
run:UnbindFromRenderStep(name)
cam:SetAttribute(name, nil)
run:BindToRenderStep(name, Enum.RenderPriority.Last.Value + 5, function(dt)
	if
		not p.Character
		or not p.Character:FindFirstChild("HumanoidRootPart")
		or not p.Character:FindFirstChild("Humanoid")
	then
		return
	end
	if root ~= p.Character.HumanoidRootPart then
		root = p.Character.HumanoidRootPart
		h = p.Character.Humanoid
		m.respawns = (m.respawns or 0) + 1
	end
	if h.Health <= 0 or p:GetAttribute("VFDeployReady") ~= "DeadHarbor" or p:GetAttribute("VFMenuOpen") then
		return
	end
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	if duration == 0 and speed < 1 then
		return
	end
	if game.Lighting.GlobalShadows then
		shadowSeconds += dt
	end
	if dt > 0.019 then
		slow19 += 1
	end
	if dt > 0.025 then
		slow25 += 1
	end
	duration += dt
	for k in totals do
		totals[k] += stats[k]
	end
	if quality.constrained() then
		reducedTime += dt
	end
	if #frames % 60 == 0 then
		table.insert(visibleRate, math.floor(rain.Rate * 10 + 0.5) / 10)
	end
	if dt > 1 / 60 then
		misses += 1
	end
	if dt > 1 / 30 then
		skips += 1
	end
	table.insert(frames, dt * 1000)
	local fps = p.CameraMode == Enum.CameraMode.LockFirstPerson
	table.insert(if fps then first else third, dt * 1000)
	if clouds and clouds.Enabled then
		m.cloud += dt
	end
	if p:GetAttribute("VFDeployReady") == "DeadHarbor" and not p:GetAttribute("VFMenuOpen") then
		m.deployed += dt
	end
	if speed > 1 then
		m.moving += dt
	end
	local key = h:GetAttribute("VFMode") or "unset"
	m.modes[key] = (m.modes[key] or 0) + 1
	if duration >= 60 then
		run:UnbindFromRenderStep(name)
		for k in totals do
			totals[k] /= #frames
		end
		m.rainRate = visibleRate
		m.trimmedSeconds = reducedTime
		m.overBudget = misses
		m.over33 = skips
		m.means = totals
		m.over19 = slow19
		m.over25 = slow25
		m.shadowSeconds = shadowSeconds
		m.duration = duration
		m.finish = tostring(root.Position)
		m.overall = report(frames)
		m.first = report(first)
		m.third = report(third)
		cam:SetAttribute(name, game.HttpService:JSONEncode(m))
	end
end)
return m.start
