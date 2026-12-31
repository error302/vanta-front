--!strict
local mobile = require(game.ReplicatedStorage.shared.MobileLayout)
local p = game.Players.LocalPlayer
local rs = game.ReplicatedStorage
-- Signed headings wrap through north. Keep the bearing clear of moving ticks.
local function compass(gui: ScreenGui)
	local art = require(script.Parent.HudArt)
	local tape, scale = art.anchor(gui, "Bearing", 0.5, 0, 336, 29)
	art.wash(tape, 0, -2, 336, 25, 0.38)
	local directions = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
	local needle = art.label(tape, 134, 0, 68, 19, 18, "", art.white)
	needle.TextStrokeTransparency = 0.04
	needle.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json",Enum.FontWeight.Bold)
	art.line(tape, 164, 20, 168, 24, 2, art.amber)
	art.line(tape, 168, 24, 172, 20, 2, art.amber)
	local marks = {}
	for i = 1, 19 do
		local tick = art.box(tape, 0, 18, 1, 4, art.white)
		local name = art.label(tick, -20, -18, 41, 17, 15, "")
		name.FontFace = needle.FontFace
		marks[i] = { tick = tick, name = name }
	end
	local guiService = game:GetService("GuiService")
	local last = -1
	local function resize()
		last = -1
		local size = gui.AbsoluteSize
		local hud = mobile.hud(size.X, size.Y)
		scale.Scale = hud.compass
		local y = if size.X < size.Y
			then math.max(58, -gui.AbsolutePosition.Y, guiService:GetGuiInset().Y) + 2
			else hud.top
		tape.Position = UDim2.new(0.5, 0, 0, y)
		tape.Visible = size.X >= 342
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(resize)
	local topbar = guiService:GetPropertyChangedSignal("TopbarInset"):Connect(resize)
	gui.Destroying:Once(function()
		topbar:Disconnect()
	end)
	resize()
	return function(cam: Camera)
		local d = cam.CFrame.LookVector
		local yaw = math.round(math.deg(math.atan2(d.X, -d.Z))) % 360
		if not tape.Visible or yaw == last then return end
		last = yaw
		needle.Text = ("%s  %03d"):format(directions[math.round(yaw / 45) % 8 + 1], yaw)
		for i, mark in marks do
			local bearing = (math.round(yaw / 5) + i - 10) * 5
			local dx = (bearing - yaw) * 3.8
			local major = bearing % 15 == 0
			local fade = math.clamp((math.abs(dx) - 104) / 57, 0, 1)
			local tick, name = mark.tick, mark.name
			tick.Visible = math.abs(dx) > 29 and math.abs(dx) < (if gui.AbsoluteSize.X < gui.AbsoluteSize.Y then 88 else 162)
			if tick.Visible then
				tick.Position = UDim2.fromOffset(168 + dx, 18)
				tick.Size = UDim2.fromOffset(1, if major then 7 else 3)
				tick.BackgroundTransparency = 0.18 + 0.82 * fade
				name.Visible = major and math.abs(dx) >= 44
				if name.Visible then
					name.Text = if bearing % 45 == 0 then directions[(bearing / 45) % 8 + 1] else tostring(bearing % 360)
					name.TextTransparency = fade
					name.TextStrokeTransparency = 0.05 + 0.95 * fade
				end
			end
		end
	end
end

return function(gui: ScreenGui, aimLayer: ScreenGui)
	task.spawn(function()
		for _ = 1, 8 do
			if pcall(function()
				game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			end) then
				break
			end
			task.wait(0.25)
		end
	end)
	local events = require(script.Parent.HudEvents)(gui, aimLayer)
	-- Isolate the moving map and bearing. A camera turn must not dirty the
	-- cached kit, health, score or event artwork in VF_Range.
	local navigation = Instance.new("ScreenGui")
	navigation.Name = "VF_Navigation"
	navigation.DisplayOrder = gui.DisplayOrder - 1
	navigation.ResetOnSpawn = false
	navigation.ScreenInsets = gui.ScreenInsets
	navigation.Enabled = gui.Enabled
	navigation.Parent = gui.Parent
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		navigation.Enabled = gui.Enabled
	end)
	gui.Destroying:Once(function()
		navigation:Destroy()
	end)
	local map = require(script.Parent.RangeMap)(navigation)
	local bearing = compass(navigation)
	local overlay = require(script.Parent.MatchOverlay)(gui, events)
	local kit = require(script.Parent.KitDisplay)(gui, events)
	-- Pulse.render only runs for a living character. A player eliminated on
	-- the final point must still get the server result and the save update.
	local results: RBXScriptConnection? = nil
	local function syncResults()
		local showing = rs:GetAttribute("VFMatchPhase") == "Results"
			and rs:GetAttribute("VFPvP") == true and p:GetAttribute("VFDeployReady") == "DeadHarbor"
			and not p:GetAttribute("VFMenuOpen")
		if showing and not results then
			results = game:GetService("RunService").PreRender:Connect(function()
				local cam = workspace.CurrentCamera
				if cam then
					overlay(true, cam, os.clock())
				end
			end)
		elseif not showing and results then
			results:Disconnect()
			results = nil
			overlay(false, workspace.CurrentCamera, os.clock())
		end
	end
	local subscriptions = {
		rs:GetAttributeChangedSignal("VFMatchPhase"):Connect(syncResults),
		rs:GetAttributeChangedSignal("VFPvP"):Connect(syncResults),
		p:GetAttributeChangedSignal("VFDeployReady"):Connect(syncResults),
		p:GetAttributeChangedSignal("VFMenuOpen"):Connect(syncResults),
	}
	gui.Destroying:Once(function()
		for _, connection in subscriptions do
			connection:Disconnect()
		end
		if results then
			results:Disconnect()
		end
	end)
	syncResults()
	return function(
		cam: Camera,
		mode: string,
		_hits: number,
		charge: number,
		stowed: boolean,
		loading: boolean,
		phase: number
	)
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if results or not gui.Enabled or not c or not h then
			return
		end
		local now = os.clock()
		map(cam)
		bearing(cam)
		events.update(h, c, now)
		kit(h, c, mode, charge, stowed, loading, phase, now)
		overlay(p:GetAttribute("VFDeployReady") == "DeadHarbor" and rs:GetAttribute("VFPvP") == true, cam, now)
	end
end
