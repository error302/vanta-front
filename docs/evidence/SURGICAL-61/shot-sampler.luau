local camera = workspace.CurrentCamera
local folder = workspace.VF_PulseEffects
local model = workspace.VF_Pulse
local flash = folder.PulseMuzzleFlash
local core = model:FindFirstChildWhichIsA("ParticleEmitter", true).Parent
local rs = game:GetService("RunService")
local name = "VF_Shot61"
rs:UnbindFromRenderStep(name)
local frames, done = 0, 0
local samples = {}
local live = false
rs:BindToRenderStep(name, Enum.RenderPriority.Last.Value + 2, function()
	frames += 1
	if flash.Transparency < 1 and model.Parent then
		local nearest = math.huge
		for _, p in folder:GetChildren() do
			if p.Name == "PulseTrail" and p.Transparency < 1 then
				nearest =
					math.min(nearest, (p.Position - p.CFrame.LookVector * p.Size.Z * 0.5 - core.Position).Magnitude)
			end
		end
		table.insert(
			samples,
			{
				flash = (flash.Position - core.Position).Magnitude,
				trace = if nearest == math.huge then -1 else nearest,
				first = not live,
				frame = frames,
				fov = camera.FieldOfView,
			}
		)
		live = true
		done = frames + 15
	else
		live = false
	end
	if (done > 0 and done <= frames) or frames > 750 then
		rs:UnbindFromRenderStep(name)
		camera:SetAttribute(name, game.HttpService:JSONEncode(samples))
	end
end)
camera:SetAttribute(name, nil)
return { part = core.Name, mode = game.Players.LocalPlayer.CameraMode.Name }
