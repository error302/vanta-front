--!strict
-- DEV_ONLY. Server progression, client countdown and direction to the current relay.
local storage = game:GetService("ReplicatedStorage")
local audio = require(script.Parent.GameAudio)
local config = require(storage.shared.DeadHarbor)
local player = game.Players.LocalPlayer
local map = workspace:WaitForChild("VF_Training")
local gui = Instance.new("ScreenGui")
gui.Name = "VF_Relay"
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local amber = Color3.fromHex("FFC875")
local white = Color3.fromHex("F0F4F7")
local Art = require(script.Parent.HudArt)
local ring = require(script.Parent.ObjectiveRing)
local card = Art.wash(gui, 0, 0, 412, 48)
card.Name = "ObjectiveCard"
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0, 5)
local scale = Instance.new("UIScale")
scale.Parent = card
Art.line(card, 144, 16, 141, 32, 2, Art.cyan)
Art.line(card, 267, 16, 264, 32, 2, Art.amber)
local function line(y: number, size: number, color: Color3, parent: Instance?)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromOffset(185, size + 4)
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, y)
	t.TextSize = size
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.42
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	t.Parent = parent or gui
	return t
end
local heading = Art.label(card, 0, 0, 137, 48, 21, "", white)
local clock = Art.label(card, 151, -1, 101, 48, 30, "", white)
local hint = Art.label(card, 274, 0, 145, 48, 19, "", amber)
hint.TextScaled = true
hint.TextWrapped = false
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 20
limit.Parent = hint
local progress = Instance.new("Frame")
progress.AnchorPoint = Vector2.new(0.5, 1)
progress.Position = UDim2.new(0.5, 0, 1, -2)
progress.BackgroundColor3 = amber
progress.BorderSizePixel = 0
progress.Parent = card
-- Distant relay parts can stream out while the player is in the lobby.
-- Keep directions available from the same coordinates used by HarborLayout.
local pads: { Vector3 } = {}
for i, relay in config.relays do
	pads[i] = Vector3.new(relay.x, 0.012, relay.z)
end
local linked = line(73, 13, Color3.fromHex("80F1C6"))
local function layout()
	scale.Scale = math.clamp(math.min(gui.AbsoluteSize.X / 1260, gui.AbsoluteSize.Y / 680), 0.5, 1.24)
	linked.Position = UDim2.new(0.5, 0, 0, 9 + 48 * scale.Scale)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
-- A single local paint surface, matched to the authoritative relay diameter.
local circle = Instance.new("Part")
circle.Shape = Enum.PartType.Cylinder
circle.Name = "VF_LinkRadius"
circle.Size = Vector3.new(0.025, config.radius * 2, config.radius * 2)
circle.Anchored = true
circle.CanCollide = false
circle.CanQuery = false
circle.CanTouch = false
circle.CastShadow = false
circle.Transparency = 0.78
circle.Material = Enum.Material.Neon
gui.Destroying:Once(function()
	circle:Destroy()
end)
local linkedUntil = 0
local best = math.huge
local record = false
local last = -1
-- Keep the old square pads out of both modes, including streamed replacements.
local function hidePlate(item: Instance)
	if item:IsA("BasePart") and string.match(item.Name, "^Relay%d+$") then
		item.LocalTransparencyModifier = 1
	end
end
for _, item in map:GetChildren() do
	hidePlate(item)
end
map.ChildAdded:Connect(hidePlate)
local stageAt = 0
local elapsed = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.1 then
		return
	end
	elapsed = 0
	gui.Enabled = player:GetAttribute("VFMenuOpen") ~= true
		and player:GetAttribute("VFDeployReady") == "DeadHarbor"
		and storage:GetAttribute("VFPvP") ~= true
	if not gui.Enabled then
		circle.Parent = nil
		last = -1
		linkedUntil = 0
		return
	end
	local stage = storage:GetAttribute("RelayIndex") or 1
	local percent = storage:GetAttribute("RelayHold") or 0
	local deadline = storage:GetAttribute("RelayDeadline") or 0
	local left = math.max(0, math.ceil(deadline - workspace:GetServerTimeNow()))
	local relay = config.relays[stage]
	local running = relay ~= nil and stage > 0
	local result = storage:GetAttribute("RelayResult")
	local complete = result == "ALL RELAYS ONLINE"
	local now = os.clock()
	if stage == 0 and not result then
		return
	end
	local finish = storage:GetAttribute("RelayFinishTime")
	if stage == 0 and complete and not finish then
		return
	end
	if stage ~= last then
		if stage == 0 and complete then
			record = finish < best
			best = math.min(best, finish)
		end
		if last > 0 and (stage == last + 1 or (stage == 0 and complete)) then
			linked.Text = config.relays[last].name .. "   /   ONLINE"
			linkedUntil = now + 1.35
			audio.Play("RelayLink", { speed = if complete then 1.6 else 1 + 0.16 * (last - 1) })
		elseif stage <= 1 then
			linkedUntil = 0
		end
		last = stage
		stageAt = now
		circle.Parent = nil
		if running then
			local active = pads[stage]
			circle.CFrame = CFrame.new(active + Vector3.yAxis * 0.065) * CFrame.Angles(0, 0, math.pi / 2)
			circle.Color = amber
			ring(circle, true, amber, 0, false)
			circle.Parent = workspace
		end
	end
	linked.Visible = running and now < linkedUntil
	linked.TextTransparency = math.clamp(1 - (linkedUntil - now) * 3, 0, 1)
	linked.TextStrokeTransparency = 0.18 + 0.82 * linked.TextTransparency
	heading.TextColor3 = if running then white elseif complete then linked.TextColor3 else amber
	heading.Text = if relay
		then relay.name
		elseif complete then "ALL ONLINE"
		else storage:GetAttribute("RelayResult") or ""
	clock.Text = if running
		then string.format("%02d:%02d", left // 60, left % 60)
		else (if complete then string.format("%.1f s", finish) else "OFFLINE")
	progress.Size = UDim2.fromOffset(if running then 3.7 * percent else 0, 2)
	if not relay then
		hint.TextColor3 = amber
		linked.Visible = complete
		linked.TextTransparency = 0
		linked.TextStrokeTransparency = 0.18
		linked.Text = if record then "NEW BEST  /  3 OF 3" else string.format("BEST  /  %.1f s", best)
		hint.Text = string.format("NEXT RUN   /   %ds", left)
		return
	end
	local cam = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cam or not root then
		hint.Text = "REDEPLOYING"
		return
	end
	local body = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local delta = pads[stage] - root.Position
	local localDir = cam.CFrame:VectorToObjectSpace(delta)
	local dir = if math.abs(localDir.X) > math.abs(localDir.Z) * 0.35
		then (if localDir.X > 0 then "RIGHT" else "LEFT")
		elseif localDir.Z > 0 then "BEHIND"
		else "AHEAD"
	local needsKill = not storage:GetAttribute("VFRelayGunKill")
	if needsKill and stage == 3 then
		if now >= linkedUntil and now - stageAt < 4.8 then
			linked.Visible = true

			linked.TextTransparency = 0
			linked.TextStrokeTransparency = 0.18
			linked.Text = "FINAL LINK LOCKED"
		end
		hint.TextColor3 = amber
		hint.Text = "ELIMINATE GUARD"
		progress.Size = UDim2.fromOffset(0, 2)
		return
	end
	if needsKill and now >= linkedUntil and percent == 0 and left >= config.seconds - 4 then
		linked.Visible = true
		linked.TextTransparency = 0
		linked.TextStrokeTransparency = 0.18
		linked.Text = "ELIMINATE ONE GUARD"
	end
	local state = storage:GetAttribute("RelayLinkState")
	local exposed = percent > 0 and state == "EXPOSED"
	local secured = percent > 0 and state == "SECURED"
	hint.TextColor3 = if exposed then Color3.fromHex("FF9375") elseif secured then linked.TextColor3 else amber
	progress.BackgroundColor3 = hint.TextColor3
	circle.Color = hint.TextColor3
	ring(circle, true, circle.Color, percent, exposed)
	if exposed then
		linked.Visible = true
		linked.TextTransparency = 0
		linked.TextStrokeTransparency = 0.18
		linked.Text = if body and (body:GetAttribute("VFSmoke") or 0) > 0
			then "SMOKE OR ELIMINATE GUARD"
			else "ELIMINATE GUARD"
	end
	hint.Text = if exposed
		then string.format("EXPOSED   /   %d%%", percent)
		elseif secured then string.format("SECURED  3x  %d%%", percent)
		elseif percent > 0 then string.format("LINKING   %d%%", percent)
		else string.format("%d/%d  %s  %d", stage, #config.relays, dir, math.round(delta.Magnitude))
end)
return true
