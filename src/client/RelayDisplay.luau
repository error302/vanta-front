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
local function line(y: number, size: number, color: Color3)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromOffset(185, size + 4)
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, y)
	t.TextSize = size
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.42
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	t.Parent = gui
	return t
end
local heading = line(6, 12, white)
local clock = line(22, 20, white)
local hint = line(47, 11, amber)
local progress = Instance.new("Frame")
progress.AnchorPoint = Vector2.new(0.5, 0)
progress.Position = UDim2.new(0.5, 0, 0, 66)
progress.BackgroundColor3 = amber
progress.BorderSizePixel = 0
progress.Parent = gui
local pads: { BasePart } = {}
for i = 1, #config.relays do
	pads[i] = map:WaitForChild("Relay" .. i) :: BasePart
end
local linked = line(73, 13, Color3.fromHex("80F1C6"))
local linkedUntil = 0
local best = math.huge
local record = false
local last = -1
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
		for i, pad in pads do
			pad.Color = if i == stage
				then Color3.fromHex("A56B24")
				elseif i < stage or (stage == 0 and complete) then Color3.fromHex("256C65")
				else Color3.fromHex("334853")
		end
	end
	linked.Visible = running and now < linkedUntil
	linked.TextTransparency = math.clamp(1 - (linkedUntil - now) * 3, 0, 1)
	heading.TextColor3 = if running then white elseif complete then linked.TextColor3 else amber
	heading.Text = if relay then "RELAY   /   " .. relay.name else storage:GetAttribute("RelayResult") or ""
	clock.Text = if running
		then string.format("%02d:%02d", left // 60, left % 60)
		else (if complete then string.format("%.1f s", finish) else "OFFLINE")
	progress.Size = UDim2.fromOffset(if running then 1.3 * percent else 0, 2)
	if not relay then
		hint.TextColor3 = amber
		linked.Visible = complete
		linked.TextTransparency = 0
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
	local delta = pads[stage].Position - root.Position
	local localDir = cam.CFrame:VectorToObjectSpace(delta)
	local dir = if math.abs(localDir.X) > math.abs(localDir.Z) * 0.35
		then (if localDir.X > 0 then "RIGHT" else "LEFT")
		elseif localDir.Z > 0 then "BEHIND"
		else "AHEAD"
	local needsKill = not storage:GetAttribute("VFRelayGunKill")
	if needsKill then
		linked.Visible = true
		linked.TextTransparency = 0
		linked.Text = if stage == 3 then "FINAL LINK LOCKED" else "GET 1 FIREARM ELIMINATION"
		if stage == 3 then
			hint.Text = string.format("DOWN A GUARD  /  %s  %d ST", dir, math.round(delta.Magnitude))
			progress.Size = UDim2.fromOffset(0, 2)
			return
		end
	end
	local state = storage:GetAttribute("RelayLinkState")
	local exposed = percent > 0 and state == "EXPOSED"
	local secured = percent > 0 and state == "SECURED"
	hint.TextColor3 = if exposed then Color3.fromHex("FF9375") elseif secured then linked.TextColor3 else amber
	progress.BackgroundColor3 = hint.TextColor3
	if exposed then
		linked.Visible = true
		linked.TextTransparency = 0
		linked.Text = "USE SMOKE OR DOWN GUARD"
	end
	hint.Text = if exposed
		then string.format("EXPOSED   /   %d%%", percent)
		elseif secured then string.format("SECURED   /   3×   %d%%", percent)
		elseif percent > 0 then string.format("LINKING   %d%%", percent)
		else string.format("%d / %d    %s   %d ST", stage, #config.relays, dir, math.round(delta.Magnitude))
end)
return true
