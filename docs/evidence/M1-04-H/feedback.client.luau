-- DEV_ONLY. Run once on the client of the isolated local Play session after the aim probe.
assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio())
local p = game.Players.LocalPlayer
local r = p.PlayerGui.VF_AimLayer.TrainingReticle
local results = {}
local conn = game.ReplicatedStorage.VF_Response.OnClientEvent:Connect(function(_, _, hit, n)
	table.insert(results, { hit = hit, total = n })
end)
local m = workspace.VF_Training:FindFirstChild("Marker")
local old = p:GetAttribute("VFReducedMotion")
for _, reduced in { false, true } do
	p:SetAttribute("VFReducedMotion", reduced)
	task.wait(0.35)
	game.ReplicatedStorage.VF_Request:FireServer("Pulse", m.Position)
	local marker, trail = false, false
	for _ = 1, 14 do
		game:GetService("RunService").RenderStepped:Wait()
		marker = marker or r.ConfirmedHit.Visible
		trail = trail or workspace.PulseTrail.Transparency < 1
	end
	table.insert(results, {
		marker = marker,
		trail = trail,
		reduced = reduced,
		rain = workspace.VF_Berth:FindFirstChildWhichIsA("ParticleEmitter", true).Enabled,
	})
end
p:SetAttribute("VFReducedMotion", old)
conn:Disconnect()
return results
