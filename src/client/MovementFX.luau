--!strict
-- Remove only our own last local transform before native camera input runs.
local clips = require(game.ReplicatedStorage.shared.ZeroMotion)
local input = game:GetService("UserInputService")
local player = game.Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "VF_StudioMotion"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.Visible = false
label.Position = UDim2.fromOffset(8, 8)
label.Size = UDim2.fromOffset(207, 60)
label.Font = Enum.Font.Code
label.BackgroundColor3 = Color3.fromHex("101827")
label.BackgroundTransparency = 0.16
label.TextColor3 = Color3.fromHex("FFE09B")
label.TextSize = 12
label.TextXAlignment = Enum.TextXAlignment.Left
label.BorderSizePixel = 0
label.Parent = gui
input.InputBegan:Connect(function(i, used)
	if not used and i.KeyCode == Enum.KeyCode.F6 then
		label.Visible = not label.Visible
	end
end)
local phase, bank, bob, bankV, bobV = 0, 0, 0, 0, 0
local offset = CFrame.identity
local last: CFrame? = nil
local function before(cam: Camera)
	if last and cam.CFrame:FuzzyEq(last, 0.0001) then
		cam.CFrame = cam.CFrame * offset:Inverse()
	end
	last = nil
end
-- Exact critical damping with a constant goal over a render step.
local function spring(x: number, v: number, target: number, dt: number, k: number)
	local a = x - target
	local b = v + k * a
	local d = math.exp(-k * dt)
	return target + (a + b * dt) * d, (v - b * k * dt) * d
end
local elapsed = 0
local old = Vector3.zero
local floorY: number? = nil
local stepOffset = 0
local dip, dipV, airTime, fallSpeed = 0, 0, 0, 0
local function after(cam: Camera, h: Humanoid, first: boolean, dt: number, quiet: boolean)
	local root = h.RootPart
	if not root then
		return
	end
	local vel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local speed = vel.Magnitude
	local mode = h:GetAttribute("VFMode") or "Idle"
	local walking = mode == "Walk" or mode == "Tactical" or mode == "Sprint" or mode == "Crouch"
	local ground = h.FloorMaterial ~= Enum.Material.Air
	-- Landing weight: only a real fall counts, so stair steps and floor flicker stay quiet.
	if ground then
		if airTime > 0.08 and fallSpeed < -10 then
			dipV += math.clamp(-fallSpeed * 0.006, 0, 0.18)
		end
		airTime, fallSpeed = 0, 0
	else
		airTime += dt
		fallSpeed = math.min(fallSpeed, root.AssemblyLinearVelocity.Y)
	end
	local step = if walking and ground then math.min(speed / 22, 1) else 0
	phase = (phase + dt * math.min(speed, 26) * math.pi * 2 / clips.stride(speed)) % (math.pi * 2)
	local running = clips.sprint(speed)
	local crouched = mode == "Crouch"
	local pelvis = clips.body(phase / (2 * math.pi), running, if crouched then 1 else 0)
	local bobTarget = pelvis + (if crouched then 0.268 else 0.066 + 0.053 * running)
	local lateral = math.clamp(vel:Dot(cam.CFrame.RightVector) / 24, -1, 1)
	local lean = if mode == "Dive" then 0.045 elseif mode == "Slide" then 0.03 elseif walking then 0.017 else 0
	local amount = (player:GetAttribute("VFCameraMotion") or 100) / 100
	local rise = if floorY then root.Position.Y - floorY else 0
	floorY = if ground and walking then root.Position.Y else nil
	if floorY and math.abs(rise) < 1.1 then
		stepOffset = math.clamp(stepOffset - rise, -0.65, 0.65) * math.exp(-dt * 13)
	else
		stepOffset = 0
	end
	if quiet or amount == 0 then
		bank, bob, bankV, bobV = 0, 0, 0, 0
		dip, dipV = 0, 0
	else
		bank, bankV = spring(bank, bankV, -lean * lateral * amount, dt, 28)
		bob, bobV = spring(bob, bobV, if first then 1.2 * amount * bobTarget * step else 0, dt, 24)
		dip, dipV = spring(dip, dipV, 0, dt, 20)
		offset = CFrame.new(0, bob - dip, 0) * CFrame.Angles(0, 0, bank)
		if first then
			offset += cam.CFrame:VectorToObjectSpace(Vector3.yAxis * stepOffset * amount)
		end
		cam.CFrame = cam.CFrame * offset
		last = cam.CFrame
	end
	elapsed += dt
	if elapsed >= 0.1 then
		if label.Visible then
			label.Text = string.format(
				"  %s  /  %s\n  %4.1f studs/s   a %4.1f\n  cap %4.1f   bank %+.1f deg",
				mode,
				if ground then "GROUND" else "AIR",
				speed,
				(vel - old).Magnitude / elapsed,
				h.WalkSpeed,
				math.deg(bank)
			)
		end
		old = vel
		elapsed = 0
	end
end
return {
	phase = function()
		return phase
	end,
	before = before,
	after = after,
}
