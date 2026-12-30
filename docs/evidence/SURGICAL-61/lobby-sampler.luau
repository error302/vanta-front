local cam = workspace.CurrentCamera
local stats = game:GetService("Stats")
local p = game.Players.LocalPlayer
local times = {}
local duration, cpu, gpu, draws = 0, 0, 0, 0
local rs = game:GetService("RunService")
local key = "VFBench61"
cam:SetAttribute(key, nil)
rs:UnbindFromRenderStep(key)
rs:BindToRenderStep(key, Enum.RenderPriority.Last.Value + 10, function(dt)
	duration += dt
	table.insert(times, dt * 1000)
	cpu += stats.RenderCPUFrameTime
	gpu += stats.RenderGPUFrameTime
	draws += stats.SceneDrawcallCount
	if duration >= 10 then
		rs:UnbindFromRenderStep(key)
		table.sort(times)
		local n = #times
		cam:SetAttribute(
			key,
			game.HttpService:JSONEncode({
				viewport = tostring(cam.ViewportSize),
				preset = p:GetAttribute("VFGraphicsPreset"),
				inMenu = p:GetAttribute("VFMenuOpen"),
				fps = n / duration,
				n = n,
				p95 = times[math.ceil(n * 0.95)],
				p99 = times[math.ceil(n * 0.99)],
				max = times[n],
				cpu = cpu / n,
				gpu = gpu / n,
				draws = draws / n,
				mb = stats:GetTotalMemoryUsageMb(),
			})
		)
	end
end)
return "sampling"
