# Canonical Studio solo Play probes

Run each Luau block independently with execute_luau on Client in the indicated solo test. Only use simulated device coordinates on the named device presets. Wait for the actual lobby, deploy, then wait for Custom camera before any combat probe. Leave game settings unchanged. Stop only your own Play and restore the original simulator device and graphics.

## Phone or tablet deployment

```luau
local p = game.Players.LocalPlayer
local ui = p.PlayerGui
local u = game:GetService("UserInputService")
local vi = u:CreateVirtualInput()
local cam = workspace.CurrentCamera
local sz = cam.ViewportSize
local function touch(id, state, pos)
	vi:SendTouch(id, Enum.UserInputState[state], pos)
end
local function point(name)
	local b = ui:FindFirstChild(name, true)
	return b.AbsolutePosition + b.AbsoluteSize / 2
end
local res = game:GetService("StudioDeviceSimulatorService"):GetResolutionAsync()
local extra = (res - sz) / 2 + game.GuiService:GetGuiInset()
task.delay(0.3, function()
	local t = point("Btn_DEPLOY") + extra
	touch(1, "Begin", t)
	task.wait(0.08)
	touch(1, "End", t)
end)
return "deferred"
```

## Inspect the scene

```luau
local p = game.Players.LocalPlayer
local d = workspace.VF_Training.Deck
local m = game.MaterialService:FindFirstChild(d.MaterialVariant)
local n = 0
local s = 0
for _, v in workspace.DH_Static:GetDescendants() do
	if v:IsA("BasePart") and v.Transparency < 1 then
		if v.Name == "Runoff" then
			n += 1
		elseif v.Name == "Sheen" then
			s += 1
		end
	end
end
local c = workspace.CurrentCamera
return {
	camera = tostring(c.CameraType),
	size = tostring(c.ViewportSize),
	menu = p:GetAttribute("VFMenuOpen"),
	tier = p:GetAttribute("VFGraphicsPreset"),
	map = p:GetAttribute("VFDeployReady"),
	variant = d.MaterialVariant,
	base = tostring(d.Material),
	physics = tostring(d.CurrentPhysicalProperties),
	deck = d.LocalTransparencyModifier,
	normal = m and m.NormalMap,
	rough = m and m.RoughnessMap,
	color = m and m.ColorMap,
	runoff = n,
	sheen = s,
	hp = p.Character.Humanoid.Health,
}
```

## Frame window

```luau
local p = game.Players.LocalPlayer
local cam = workspace.CurrentCamera
local function sample(label)
	local times = {}
	local t, gpu, cpu = 0, 0, 0
	local stats = game.Stats
	local run = game:GetService("RunService")
	local start = cam.CFrame
	repeat
		local dt = run.PreRender:Wait()
		t += dt
		gpu += stats.RenderGPUFrameTime
		cpu += stats.RenderCPUFrameTime
		table.insert(times, dt * 1000)
	until t >= 2.5
	table.sort(times)
	local n = #times
	return {
		label = label,
		preset = p:GetAttribute("VFGraphicsPreset"),
		n = n,
		fps = n / t,
		p50 = times[math.ceil(n * 0.5)],
		p95 = times[math.ceil(n * 0.95)],
		gpu = gpu * 1000 / n,
		cpu = cpu * 1000 / n,
		pos = tostring(start.Position),
		move = (start.Position - cam.CFrame.Position).Magnitude,
		turn = (start.LookVector - cam.CFrame.LookVector).Magnitude,
		live = not p:GetAttribute("VFMenuOpen"),
		size = tostring(cam.ViewportSize),
	}
end
return sample("Medium")
```

## Fire drag, repeat with FOCUS in place of PULSE

```luau
local p = game.Players.LocalPlayer
local ui = p.PlayerGui
local u = game:GetService("UserInputService")
local vi = u:CreateVirtualInput()
local cam = workspace.CurrentCamera
local sz = cam.ViewportSize
local function touch(id, state, pos)
	vi:SendTouch(id, Enum.UserInputState[state], pos)
end
local function point(name)
	local b = ui:FindFirstChild(name, true)
	return b.AbsolutePosition + b.AbsoluteSize / 2
end
local res = game:GetService("StudioDeviceSimulatorService"):GetResolutionAsync()
local extra = (res - sz) / 2 + game.GuiService:GetGuiInset()
local h = p.Character:FindFirstChildOfClass("Humanoid")
local t = point("PULSE") + extra
local q = Vector2.new(sz.X * 0.14, sz.Y * 0.78) + extra
local a = h:GetAttribute("VFCharge")
local r = { start = a, at = tostring(t), size = tostring(sz), hp = h.Health }
local function yaw()
	local _, y = cam.CFrame:ToOrientation()
	return math.deg(y)
end
touch(3, "Begin", q)
task.wait(0.08)
for i = 1, 6 do
	touch(3, "Change", q - Vector2.new(0, i * 10))
	task.wait(0.025)
end
local before = yaw()
touch(4, "Begin", t)
task.wait(0.12)
for i = 1, 12 do
	touch(4, "Change", t - Vector2.new(i * 5, i))
	task.wait(0.025)
end
r.during = h.MoveDirection.Magnitude
r.turn = yaw() - before
touch(4, "End", t - Vector2.new(60, 12))
task.wait(0.19)
r.afterFire = h.MoveDirection.Magnitude
r.ammo = h:GetAttribute("VFCharge")
local stopped = yaw()
touch(3, "End", q - Vector2.new(0, 60))
task.wait(0.3)
r.drift = yaw() - stopped
r.after = h.MoveDirection.Magnitude
r.final = h:GetAttribute("VFCharge")
r.endHP = h.Health
return r
```

## Desktop after deploy

```luau
local p = game.Players.LocalPlayer
local ui = p.PlayerGui
local u = game:GetService("UserInputService")
local vi = u:CreateVirtualInput()
local cam = workspace.CurrentCamera
local sz = cam.ViewportSize
local function touch(id, state, pos)
	vi:SendTouch(id, Enum.UserInputState[state], pos)
end
local function point(name)
	local b = ui:FindFirstChild(name, true)
	return b.AbsolutePosition + b.AbsoluteSize / 2
end
vi.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
local h = p.Character.Humanoid
local out = {}
local function state(name)
	task.wait(0.35)
	out[name] = {
		weapon = h:GetAttribute("VFWeapon"),
		ammo = h:GetAttribute("VFCharge"),
		refill = h:GetAttribute("VFRefill") ~= nil,
		fov = cam.FieldOfView,
		view = p:GetAttribute("VFMenuPerspective"),
	}
end
local function wheel(n)
	vi:SendPointerAction(sz / 2, { Wheel = n })
end
local function key(k)
	vi:SendKey(true, Enum.KeyCode[k])
	task.wait(0.08)
	vi:SendKey(false, Enum.KeyCode[k])
end
local function mouse(ads, down)
	vi:SendMouseButton(sz / 2, if ads then Enum.UserInputType.MouseButton2 else Enum.UserInputType.MouseButton1, down)
end
state("start")
mouse(true, true)
state("ads")
mouse(false, true)
task.wait(0.3)
mouse(false, false)
mouse(true, false)
state("fire")
key("R")
state("reload")
task.wait(2)
state("full")
wheel(-1)
state("down")
wheel(1)
state("up")
key("Two")
state("sidearm")
key("Three")
state("melee")
key("H")
state("cycle")
key("V")
state("view")
return out
```

## F4, Tab and wheel isolation with the panel closed at start

```luau
local p = game.Players.LocalPlayer
local ui = p.PlayerGui
local u = game:GetService("UserInputService")
local vi = u:CreateVirtualInput()
local cam = workspace.CurrentCamera
local sz = cam.ViewportSize
local function touch(id, state, pos)
	vi:SendTouch(id, Enum.UserInputState[state], pos)
end
local function point(name)
	local b = ui:FindFirstChild(name, true)
	return b.AbsolutePosition + b.AbsoluteSize / 2
end
vi.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
local function key(k)
	vi:SendKey(true, Enum.KeyCode[k])
	task.wait(0.08)
	vi:SendKey(false, Enum.KeyCode[k])
	task.wait(0.3)
end
key("F4")
key("Tab")
local g = ui:FindFirstChild("WeaponShortcuts", true)
local h = p.Character.Humanoid
local prev = h:GetAttribute("VFWeapon")
vi:SendPointerAction(sz / 2, { Wheel = -1 })
task.wait(0.3)
return {
	visible = g.Visible,
	fits = g.TextFits,
	text = g.Text,
	menu = p:GetAttribute("VFMenuOpen"),
	touch = ui.VF_TrainingControls.Enabled,
	before = prev,
	after = h:GetAttribute("VFWeapon"),
}
```
