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
local receipt = require(script.Parent.SoloDebrief)(gui, #config.relays)
local mobile = require(storage.shared.MobileLayout)
local guiService = game:GetService("GuiService")
local ring = require(script.Parent.ObjectiveRing)
local card = Art.box(gui, 0, 0, 366, 42)
card.Name = "ObjectiveCard"
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0, 5)
local scale = Instance.new("UIScale")
scale.Parent = card
local function line(y: number, size: number, color: Color3, parent: Instance?)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromOffset(186, size + 4)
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
-- One feathered contrast field, no boxed timer or hard partitions.
-- Objective and directional copy remain readable against the scene.
Art.wash(card, 10, 0, 346, 30, 0.48)
local heading = Art.label(card, 0, 0, 116, 34, 21, "", white)
heading.Name = "ObjectiveName"
local clock = Art.label(card, 120, 0, 126, 34, 32, "", white)
clock.Name = "ObjectiveTime"
local hint = Art.label(card, 250, 0, 116, 34, 19, "", amber)
hint.Name = "ObjectiveHint"
local function fitText(label: TextLabel, maximum: number, minimum: number): UITextSizeConstraint
	label.TextStrokeTransparency = 0.10
	label.TextScaled = true
	label.TextWrapped = false
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = minimum
	constraint.MaxTextSize = maximum
	constraint.Parent = label
	return constraint
end
local headingLimit = fitText(heading, 21, 12)
local clockLimit = fitText(clock, 32, 18)
local limit = fitText(hint, 19, 12)
local steps = {}
-- Compact objective pips under the timer, not a full-width dashboard rail.
local stepSpan = 150
local stepStart = (366 - stepSpan) / 2
local stepWidth = stepSpan / #config.relays
local stepY, stepHeight = 35, 4
for i = 1, #config.relays do
	local bar = Art.box(card, stepStart + (i - 1) * stepWidth, stepY, stepWidth - 4, stepHeight, Art.edge, 0.15)
	bar.Name = "RelayStep" .. i
	steps[i] = bar
end
local progress = Art.box(card, 0, stepY, 0, stepHeight, amber)
progress.Name = "LinkProgress"
-- Distant relay parts can stream out while the player is in the lobby.
-- Keep directions available from the same coordinates used by HarborLayout.
local pads: { Vector3 } = {}
for i, relay in config.relays do
	pads[i] = Vector3.new(relay.x, 0.012, relay.z)
end
local linkedPill = Instance.new("Frame")
linkedPill.Name = "RelayNotice"
linkedPill.Size = UDim2.fromOffset(204, 22)
linkedPill.AnchorPoint = Vector2.new(0.5, 0)
local pillScale = Instance.new("UIScale")
pillScale.Parent = linkedPill
local function layout()
	local size = gui.AbsoluteSize
	local portrait = size.X < size.Y
	limit.MaxTextSize = if portrait then 21 else 19
	headingLimit.MaxTextSize = if portrait then 22 else 21
	clockLimit.MaxTextSize = if portrait then 34 else 32
	if portrait then
		local bands = mobile.portraitBands(size.X, size.Y, gui.AbsolutePosition.Y, guiService:GetGuiInset().Y)
		card.Position = UDim2.fromOffset(bands.headerX, bands.headerY)
		scale.Scale = bands.soloScale
		pillScale.Scale = bands.soloPillScale
		linkedPill.Position = UDim2.fromOffset(bands.headerX, bands.headerY + card.Size.Y.Offset * scale.Scale)
		return
	end
	local hud = mobile.hud(size.X, size.Y)
	local lift = hud.header
	card.Position = UDim2.new(0.5, 0, 0, lift)
	scale.Scale = hud.solo
	pillScale.Scale = math.max(0.72, scale.Scale)
	linkedPill.Position = UDim2.new(0.5, 0, 0, lift + math.ceil(card.Size.Y.Offset * scale.Scale) + 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
guiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
layout()
linkedPill.BackgroundColor3 = Color3.fromHex("0A111A")
linkedPill.BackgroundTransparency = 1
Art.wash(linkedPill, 6, 1, 192, 20, 0.45)
linkedPill.BorderSizePixel = 0
linkedPill.Visible = false
linkedPill.Parent = gui
local linked = line(2, 14, white, linkedPill)
linked.TextStrokeTransparency = 0.18
linked.Name = "NoticeText"
linked.TextScaled = true
linked.TextWrapped = false
local noticeLimit = Instance.new("UITextSizeConstraint")
noticeLimit.MinTextSize = 9
noticeLimit.MaxTextSize = 14
noticeLimit.Parent = linked
-- One reusable deck marker. Its actual diameter matches the server radius.
local circle = Instance.new("Part")
circle.Name = "VF_LinkRadius"
circle.Shape = Enum.PartType.Cylinder
circle.Size = Vector3.new(0.025, 2 * config.radius, 2 * config.radius)
circle.Anchored = true
circle.CanCollide, circle.CanQuery, circle.CanTouch, circle.CastShadow = false, false, false, false
circle.Material = Enum.Material.Neon
circle.Transparency = 0.78
local marker = Instance.new("Frame")
marker.Name = "CurrentRelay"
marker.Size = UDim2.fromOffset(36, 36)
marker.AnchorPoint = Vector2.new(0.5, 0.5)
marker.BackgroundTransparency = 1
marker.Visible = false
marker.Parent = gui
local target: Vector3? = nil
local function project()
	local cam = workspace.CurrentCamera
	if not target or not cam or not gui.Enabled then
		marker.Visible = false
		return
	end
	local point, visible = cam:WorldToScreenPoint(target + Vector3.yAxis * 11)
	local x, y = point.X - gui.AbsolutePosition.X, point.Y - gui.AbsolutePosition.Y
	local outsideAim = math.abs(x - gui.AbsoluteSize.X / 2) > 46 or math.abs(y - gui.AbsoluteSize.Y / 2) > 38
	marker.Visible = visible and outsideAim and y > 20 and (y > 118 or math.abs(x - gui.AbsoluteSize.X / 2) > 118)
	if marker.Visible then
		marker.Position = UDim2.fromOffset(x, y)
	end
end
local update = game:GetService("RunService").RenderStepped:Connect(project)
local badge = Instance.new("Frame")
badge.Size = UDim2.fromOffset(22, 22)
badge.Position = UDim2.fromScale(0.5, 0.5)
badge.AnchorPoint = Vector2.new(0.5, 0.5)
badge.Rotation = 45
badge.BorderSizePixel = 0
badge.BackgroundColor3 = card.BackgroundColor3
badge.Parent = marker
local outline = Instance.new("UIStroke")
outline.Thickness = 2
outline.Color = amber
outline.Parent = badge
local ordinal = line(8, 14, white, marker)
ordinal.ZIndex = 2
ordinal.Size = UDim2.fromOffset(24, 20)
local down = line(0, 18, white, gui)
down.Name = "Reconnecting"
down.Position = UDim2.fromScale(0.5, 0.68)
down.Size = UDim2.fromOffset(226, 36)
down.BackgroundColor3 = card.BackgroundColor3
down.BackgroundTransparency = 0.16
down.Text = "SIGNAL LOST    /    REDEPLOYING"
down.TextSize = 14
down.Visible = false
gui.Destroying:Once(function()
	receipt.destroy()
	circle:Destroy()
	update:Disconnect()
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
		and not player:GetAttribute("VFExploreMap")
		and storage:GetAttribute("VFPvP") ~= true
	if not gui.Enabled then
		receipt.hide()
		circle.Parent = nil
		target, down.Visible = nil, false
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
	if running then
		receipt.observe(stage - 1)
	elseif stage ~= 0 or not (complete or result == "TIME EXPIRED") then
		receipt.hide()
	end
	local now = os.clock()
	local body = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	down.Visible = running and (not body or body.Health <= 0 or not body:GetAttribute("VFSpawnAt"))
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
			if last > 0 and stage == 0 and result == "TIME EXPIRED" then
				audio.Play("RelayLink", { speed = 0.72 })
			end
			linkedUntil = 0
		end
		last = stage
		stageAt = now
		circle.Parent = nil
		target = nil
		if running then
			local active = pads[stage]
			circle.CFrame = CFrame.new(active + Vector3.yAxis * 0.065) * CFrame.Angles(0, 0, math.pi / 2)
			circle.Color = amber
			ring(circle, true, amber, 0, false)
			circle.Parent = workspace
			ordinal.Text = tostring(stage)
		end
	end
	linked.Visible = running and now < linkedUntil
	linkedPill.Visible = linked.Visible
	linked.TextTransparency = math.clamp(1 - (linkedUntil - now) * 3, 0, 1)
	linked.TextStrokeTransparency = 0.18 + 0.82 * linked.TextTransparency
	heading.TextColor3 = if running then white elseif complete then linked.TextColor3 else amber
	heading.Text = if relay
		then relay.name
		elseif complete then "ALL ONLINE"
		else storage:GetAttribute("RelayResult") or ""
	clock.Text = if running
		then string.format("%02d:%02d", left // 60, left % 60)
		else (if complete then string.format("%.1f s", finish) else "00:00")
	clock.TextColor3 = if running and left <= 10 then Color3.fromHex("FF946D") else white
	for i, bar in steps do
		bar.BackgroundColor3 = if complete or i < stage then Art.cyan elseif i == stage then amber else Art.edge
	end
	progress.Visible = running and percent > 0
	if progress.Visible then
		progress.Position = UDim2.fromOffset(stepStart + (stage - 1) * stepWidth, stepY)
		progress.Size = UDim2.fromOffset((stepWidth - 4) * math.clamp(percent / 100, 0, 1), stepHeight)
		steps[stage].BackgroundColor3 = Art.edge
	end
	if stage == 0 and (complete or result == "TIME EXPIRED") then
		receipt.update(player, "SOLO RELAY", if complete then "Complete" else "Expired", left, finish, best, record)
	end
	if not relay then
		hint.TextColor3 = amber
		linked.Visible = complete
		linkedPill.Visible = complete
		linked.TextTransparency = 0
		linked.TextStrokeTransparency = 0.18
		linked.Text = if record then "NEW BEST  /  3 OF 3" else string.format("BEST  /  %.1f s", best)
		hint.Text = string.format("LOBBY IN  %ds", left)
		return
	end
	local cam = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cam or not root then
		hint.Text = "REDEPLOYING"
		return
	end
	local delta = pads[stage] - root.Position
	target = if not down.Visible and delta.Magnitude > 13 then pads[stage] else nil
	local localDir = cam.CFrame:VectorToObjectSpace(delta)
	local dir = if math.abs(localDir.X) > math.abs(localDir.Z) * 0.35
		then (if localDir.X > 0 then "RIGHT" else "LEFT")
		elseif localDir.Z > 0 then "BEHIND"
		else "AHEAD"
	local needsKill = not storage:GetAttribute("VFRelayGunKill")
	if needsKill and stage == 3 then
		if now >= linkedUntil and now - stageAt < 4.8 then
			linked.Visible = true
			linkedPill.Visible = true
			linked.TextTransparency = 0
			linked.TextStrokeTransparency = 0.18
			linked.Text = "FINAL LINK LOCKED"
		end
		hint.TextColor3 = amber
		hint.Text = "ELIMINATE GUARD"
		progress.Visible = false
		return
	end
	if needsKill and now >= linkedUntil and percent == 0 and left >= config.seconds - 4 then
		linked.Visible = true
		linkedPill.Visible = true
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
		linkedPill.Visible = true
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
