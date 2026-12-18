-- DEV_ONLY isolated Studio test. See README before use.
local p = game.Players.LocalPlayer
local gui = p:WaitForChild("PlayerGui")
local layer = gui:WaitForChild("VF_AimLayer")
local dot = layer.TrainingReticle.FocusDot
local h = (p.Character or p.CharacterAdded:Wait()):WaitForChild("Humanoid")
local c = workspace.CurrentCamera
local client = p.PlayerScripts:WaitForChild("client")
task.wait(2)
local inputs = require(client.Inputs)
local pulse = require(client.Pulse)
local old = inputs.isHeld
inputs.isHeld = function(k)
	return k == "Aim" or old(k)
end
local out = {}
local fake = {
	FireServer = function(self)
		self.count += 1
	end,
	count = 0,
}
for _, a in { { "Idle", true }, { "Mantle", false }, { "Roll", false }, { "Dive", false }, { "Idle", false } } do
	h:SetAttribute("VFMode", a[1])
	h:SetAttribute("VFMantle", if a[2] then workspace:GetServerTimeNow() else nil)
	pulse.pulse(fake)
	table.insert(out, fake.count)
end
local run = game:GetService("RunService")
for _, f in { 45, 55, 65 } do
	run:BindToRenderStep("VF_TestAim", Enum.RenderPriority.Last.Value, function()
		c.FieldOfView = f
		pulse.render(c, h, true, 1, "Focus", true, 1)
	end)
	task.wait(0.5)
	local center = c.ViewportSize / 2
	local pix = dot.AbsolutePosition + dot.AbsoluteSize / 2 - layer.AbsolutePosition
	local q = c:WorldToViewportPoint(pulse.model:FindFirstChild("FocusCenter", true).WorldPosition)
	local ray = c:ViewportPointToRay(center.X, center.Y)
	local hit = c:WorldToViewportPoint(ray.Origin + ray.Direction * 50)
	table.insert(
		out,
		{
			fov = c.FieldOfView,
			dot = (pix - center).Magnitude,
			sight = (Vector2.new(q.X, q.Y) - center).Magnitude,
			ray = (Vector2.new(hit.X, hit.Y) - center).Magnitude,
			visible = dot.Visible,
			viewport = tostring(c.ViewportSize),
			origin = tostring(layer.AbsolutePosition),
		}
	)
	run:UnbindFromRenderStep("VF_TestAim")
end
inputs.isHeld = old
local n = 0
for _, g in gui:GetChildren() do
	if g.Name == "VF_AimLayer" then
		n += 1
	end
end
script:SetAttribute("Result", game.HttpService:JSONEncode({ layers = n, measurements = out }))
