--!strict
-- Reconstruct only the confirmed elimination event. No live actors or camera tracking.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local replay = require(script.Parent.FinalShot)
local DeathReview = {}
local duration = 1.65

function DeathReview.start(event: RemoteEvent, owner: Instance)
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "VF_DeathReview"
	gui.DisplayOrder = 12
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local warm = Color3.fromHex("FFBE65")
	local cool = Color3.fromHex("88DEEC")
	local ink = Color3.fromHex("0B121D")
	local white = Color3.fromHex("F6F8FF")
	local muted = Color3.fromHex("BBCBD6")
	local function block(parent: Instance, name: string, size: UDim2, pos: UDim2, color: Color3): Frame
		local node = Instance.new("Frame")
		node.Name = name
		node.BackgroundColor3 = color
		node.BorderSizePixel = 0
		node.Size, node.Position = size, pos
		node.Parent = parent
		return node
	end
	local function caption(parent: Instance, text: string, y: number, size: number, color: Color3): TextLabel
		local node = Instance.new("TextLabel")
		node.BackgroundTransparency = 1
		node.Size = UDim2.new(1, -36, 0, size + 8)
		node.Position = UDim2.fromOffset(18, y)
		node.TextXAlignment = Enum.TextXAlignment.Left
		node.Font = Enum.Font.GothamBold
		node.TextColor3, node.TextSize, node.Text = color, size, text
		node.TextTruncate = Enum.TextTruncate.AtEnd
		node.Parent = parent
		return node
	end

	local stage = block(gui, "HistoricalView", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), ink)
	stage.BackgroundTransparency = 0.35
	local card = block(gui, "Killcam", UDim2.new(1, -24, 0, 82), UDim2.new(0.5, 0, 1, -12), ink)
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.BackgroundTransparency = 0.08
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(720, 82)
	bounds.Parent = card
	local beam = block(card, "ReplayProgress", UDim2.new(1, 0, 0, 3), UDim2.fromOffset(0, 0), warm)
	local badge = block(card, "AssaultProfile", UDim2.fromOffset(124, 45), UDim2.new(1, -246, 0, 18), ink)
	badge.BackgroundTransparency = 1
	local hasBadge = require(script.Parent.AssaultArt)(badge)
	local title = caption(card, "FINAL SHOT", 5, 11, warm)
	local attacker = caption(card, "", 22, 20, white)
	local detail = caption(card, "", 49, 12, muted)
	local mark = block(gui, "ReplayAim", UDim2.fromOffset(4, 4), UDim2.fromScale(0.5, 0.5), cool)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	local stopReplay: (() -> ())? = nil
	for _, label in { title, attacker, detail } do
		label.Size = UDim2.new(1, -122, 0, label.TextSize + 8)
	end
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, -18, 1, -10)
	skip.Size = UDim2.fromOffset(85, 44)
	skip.BackgroundColor3 = Color3.fromHex("203043")
	skip.BorderSizePixel = 0
	skip.Font = Enum.Font.GothamBold
	skip.TextColor3 = white
	skip.TextSize = 12
	skip.Text = "SKIP"
	skip.Parent = card
	local timeout: thread? = nil
	local animation: Tween? = nil
	local function close()
		gui.Enabled = false
		if stopReplay then
			stopReplay()
			stopReplay = nil
		end
		if timeout then
			task.cancel(timeout)
			timeout = nil
		end
		if animation then
			animation:Cancel()
			animation = nil
		end
	end

	local function updatePrompt()
		local input = UserInputService.PreferredInput
		skip.Text = if input == Enum.PreferredInput.Gamepad
			then "A   SKIP"
			elseif input == Enum.PreferredInput.KeyboardAndMouse then "SPACE   SKIP"
			else "SKIP"
	end

	local connections = {
		replay.listen(),
		event.OnClientEvent:Connect(
			function(
				character: Model,
				name: string,
				distance: number,
				id: number?,
				weapon: string?,
				origin: Vector3?,
				impact: Vector3?,
				head: boolean?,
				kind: string?
			)
				if character ~= player.Character or player:GetAttribute("VFMenuOpen") then
					return
				end
				close()
				attacker.Text = name
				badge.Visible = hasBadge and kind == "ASSAULT" and card.AbsoluteSize.X >= 500
				for _, label in { title, attacker, detail } do
					label.Size = UDim2.new(1, if badge.Visible then -275 else -122, 0, label.TextSize + 8)
				end
				local reduced = GuiService.ReducedMotionEnabled or player:GetAttribute("VFReducedMotion") == true
				if id and origin and impact then
					stopReplay = replay.show(stage, character, id, origin, impact, reduced)
				end
				mark.Visible = stopReplay ~= nil
				title.Text = (
					if not stopReplay
						then "ELIMINATED BY"
						elseif reduced then "FINAL FRAME"
						else "KILLCAM  /  RECONSTRUCTION"
				) .. (if head then "  +  HEADSHOT" else "")
				detail.Text = string.format("%s   /   %d STUDS", weapon or "IMPACT", math.round(distance))
				gui.Enabled = true
				updatePrompt()
				beam.Size = UDim2.new(1, 0, 0, 3)
				if not reduced then
					beam.Size = UDim2.fromOffset(0, 3)
					animation = TweenService:Create(beam, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
						Size = UDim2.new(1, 0, 0, 3),
					})
					animation:Play()
				end
				timeout = task.delay(duration, function()
					timeout = nil
					close()
				end)
			end
		),
		skip.Activated:Connect(close),
		UserInputService.InputBegan:Connect(function(input)
			if
				gui.Enabled
				and not UserInputService:GetFocusedTextBox()
				and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA)
			then
				close()
			end
		end),
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updatePrompt),
		player.CharacterRemoving:Connect(close),
		player.CharacterAdded:Connect(close),
		player:GetAttributeChangedSignal("VFMenuOpen"):Connect(close),
	}
	owner.Destroying:Once(function()
		close()
		for _, connection in connections do
			connection:Disconnect()
		end
		gui:Destroy()
	end)
end

return DeathReview
