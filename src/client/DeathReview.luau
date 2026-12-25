--!strict
-- Reconstruct only the confirmed elimination event. No live actors or camera tracking.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local DeathReview = {}
local duration = 1.45

function DeathReview.start(event: RemoteEvent, owner: Instance)
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "VF_DeathReview"
	gui.DisplayOrder = 2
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

	local veil = block(gui, "Backdrop", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), ink)
	veil.BackgroundTransparency = 0.28
	local card = block(veil, "Killcam", UDim2.new(1, -32, 0, 196), UDim2.fromScale(0.5, 0.5), ink)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(430, 196)
	bounds.Parent = card
	block(card, "Accent", UDim2.fromOffset(52, 3), UDim2.fromOffset(18, 0), warm)
	caption(card, "KILLCAM  /  FINAL SHOT", 12, 12, warm)
	local attacker = caption(card, "", 35, 24, white)
	local detail = caption(card, "", 68, 12, muted)
	local trace = block(card, "ShotTrace", UDim2.new(1, -42, 0, 2), UDim2.fromOffset(21, 113), Color3.fromHex("455566"))
	local beam = block(trace, "Path", UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), warm)
	local start = block(trace, "Origin", UDim2.fromOffset(9, 9), UDim2.fromScale(0, 0.5), warm)
	local finish = block(trace, "Impact", UDim2.fromOffset(9, 9), UDim2.fromScale(1, 0.5), cool)
	start.AnchorPoint, finish.AnchorPoint = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.5)
	start.Rotation, finish.Rotation = 45, 45
	caption(card, "ATTACKER", 119, 10, warm)
	local you = caption(card, "YOU", 119, 10, cool)
	you.TextXAlignment = Enum.TextXAlignment.Right

	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, -18, 1, -10)
	skip.Size = UDim2.fromOffset(125, 44)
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
		event.OnClientEvent:Connect(function(character: Model, name: string, distance: number)
			if character ~= player.Character or player:GetAttribute("VFMenuOpen") then
				return
			end
			close()
			attacker.Text = name
			detail.Text = string.format("ARC-7   /   %d STUDS", math.round(distance))
			gui.Enabled = true
			updatePrompt()
			beam.Size = UDim2.fromScale(1, 1)
			if not GuiService.ReducedMotionEnabled and player:GetAttribute("VFReducedMotion") ~= true then
				beam.Size = UDim2.fromScale(0, 1)
				animation = TweenService:Create(beam, TweenInfo.new(0.45, Enum.EasingStyle.Quart), {
					Size = UDim2.fromScale(1, 1),
				})
				animation:Play()
			end
			timeout = task.delay(duration, function()
				timeout = nil
				close()
			end)
		end),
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
