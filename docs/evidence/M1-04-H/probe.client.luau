-- DEV_ONLY temporary StarterPlayerScripts LocalScript for isolated local Studio Play.
-- Leave controls untouched. Read Result on the PlayerScripts copy, then stop Play.
local run = game:GetService("RunService")
assert(run:IsStudio() and game.PlaceId == 0 and run:IsClient())
local p = game.Players.LocalPlayer
local gui = p:WaitForChild("PlayerGui")
local layer = gui:WaitForChild("VF_AimLayer")
local dot = layer.TrainingReticle.FocusDot
local h = (p.Character or p.CharacterAdded:Wait()):WaitForChild("Humanoid")
local c = workspace.CurrentCamera
local client = p.PlayerScripts:WaitForChild("client")
local request = game.ReplicatedStorage:WaitForChild("VF_Request")
local inputs = require(client.Inputs)
local pulse = require(client.Pulse)
task.wait(2)
local old = inputs.isHeld
local held = false
local out = { measurements = {}, touch = game:GetService("UserInputService").TouchEnabled }
local originalFov = c.FieldOfView
local function waitFor(attr, value)
	local deadline = os.clock() + 3
	while h:GetAttribute(attr) ~= value do
		assert(
			h.Health > 0 and os.clock() < deadline,
			"Timeout or death waiting for " .. attr .. "=" .. tostring(value)
		)
		task.wait()
	end
end

local function cycle(keepHeld)
	held = true
	-- Establish initial Focus through the server. Only TrainingView can request it again after equip.
	request:FireServer("Aim", true)
	waitFor("VFMode", "Focus")
	request:FireServer("Stow", true)
	waitFor("VFStowed", true)
	waitFor("VFMode", "Idle")
	held = keepHeld
	if not keepHeld then
		request:FireServer("Aim", false)
	end
	run.RenderStepped:Wait()
	run.RenderStepped:Wait()
	request:FireServer("Stow", false)
	waitFor("VFStowed", false)
	if keepHeld then
		waitFor("VFMode", "Focus")
	else
		local deadline = os.clock() + 1
		repeat
			assert(h:GetAttribute("VFMode") == "Idle", "Unexpected mode after released equip")
			task.wait()
		until os.clock() >= deadline
	end
	assert(h.Health > 0)
	return h:GetAttribute("VFMode")
end

local ok, err = pcall(function()
	waitFor("VFStowed", false)
	waitFor("VFMode", "Idle")
	inputs.isHeld = function(k)
		return if k == "Aim" then held else old(k)
	end
	out.released = cycle(false)
	out.held = cycle(true)
	for _, f in { 45, 55, 65 } do
		run:BindToRenderStep("VF_TestAim", Enum.RenderPriority.Last.Value, function()
			c.FieldOfView = f
			pulse.render(c, h, true, 1, "Focus", true, 1)
		end)
		task.wait(0.5)
		run:UnbindFromRenderStep("VF_TestAim")
		assert(h.Health > 0 and h:GetAttribute("VFMode") == "Focus")
		local axis = c:WorldToViewportPoint(c.CFrame.Position + c.CFrame.LookVector * 100)
		local center = Vector2.new(axis.X, axis.Y)
		local pix = dot.AbsolutePosition + dot.AbsoluteSize / 2 - gui.VF_Range.AbsolutePosition
		local q, visible = c:WorldToViewportPoint(pulse.model:FindFirstChild("FocusCenter", true).WorldPosition)
		local ray = c:ViewportPointToRay(pix.X, pix.Y)
		local hit = c:WorldToViewportPoint(ray.Origin + ray.Direction * 50)
		table.insert(out.measurements, {
			fov = c.FieldOfView,
			dot = (pix - center).Magnitude,
			sight = (Vector2.new(q.X, q.Y) - center).Magnitude,
			ray = (Vector2.new(hit.X, hit.Y) - center).Magnitude,
			visible = visible and dot.Visible and dot.Parent.Visible and layer.Enabled,
			viewport = tostring(c.ViewportSize),
			opticalCenter = tostring(center),
			layer = tostring(layer.AbsoluteSize),
			origin = tostring(layer.AbsolutePosition),
		})
	end
end)
if not ok then
	out.error = tostring(err)
	run:UnbindFromRenderStep("VF_TestAim")
end
inputs.isHeld = old
request:FireServer("Aim", false)
if h:GetAttribute("VFStowed") then
	request:FireServer("Stow", false)
end
c.FieldOfView = originalFov
script:SetAttribute("Result", game.HttpService:JSONEncode(out))
