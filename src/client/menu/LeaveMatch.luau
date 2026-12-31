--!strict
-- Local pause overlay. The server continues the round until ReturnLobby is accepted.
local guiService = game:GetService("GuiService")
local user = game:GetService("UserInputService")
local player = game.Players.LocalPlayer
local ui = require(script.Parent.Components)
local inputs = require(script.Parent.Parent.Inputs)
local theme = require(game.ReplicatedStorage.shared.Config.MenuTheme)

return function(send: (string, any?) -> ())
	local current: ScreenGui? = nil
	local pending = false
	local anchoredRoot: BasePart? = nil
	local rootWasAnchored = false
	-- A pause must actually stop local movement. The server keeps the round
	-- running, but the player should not be able to walk or jump while reading
	-- the panel, and a respawn during the pause must be frozen too.
	local function freezePaused(frozen: boolean)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		if frozen then
			if root and not anchoredRoot then
				anchoredRoot = root
				rootWasAnchored = root.Anchored
				root.Anchored = true
			end
			if humanoid then
				humanoid:Move(Vector3.zero, false)
			end
		elseif anchoredRoot then
			if anchoredRoot.Parent then
				anchoredRoot.Anchored = rootWasAnchored
			end
			anchoredRoot = nil
		end
	end
	player.CharacterAdded:Connect(function()
		if current then
			task.defer(function()
				if current then
					anchoredRoot = nil
					freezePaused(true)
				end
			end)
		end
	end)
	local function dismiss()
		if not current then
			return
		end
		current:Destroy()
		current = nil
		pending = false
		guiService.SelectedObject = nil
		freezePaused(false)
		if player:GetAttribute("VFDeployReady") then
			player:SetAttribute("VFMenuOpen", false)
			inputs.setContext("Training")
		end
	end
	local function toggle()
		if current then
			if not pending then
				dismiss()
			end
			return
		end
		if not player:GetAttribute("VFDeployReady") then
			return
		end
		inputs.setContext("Menu")
		player:SetAttribute("VFMenuOpen", true)
		freezePaused(true)
		local gui = Instance.new("ScreenGui")
		current = gui
		gui.Name = "VF_Pause"
		gui.DisplayOrder = 110
		gui.ResetOnSpawn = false
		gui.ClipToDeviceSafeArea = false
		gui.Parent = player.PlayerGui
		local shade = ui.Frame(gui, {
			size = UDim2.new(1, 240, 1, 240),
			position = UDim2.fromOffset(-120, -120),
			color = theme.Color.Void,
			transparency = 0.08,
		})
		shade.Active = true
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.43, 0.05),
			NumberSequenceKeypoint.new(1, 0.62),
		})
		fade.Parent = shade
		local panel = ui.Frame(gui, {
			size = UDim2.new(0.8, 0, 0, 186),
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromScale(0.045, 0.5),
			transparency = 1,
		})
		local cap = Instance.new("UISizeConstraint")
		cap.MaxSize = Vector2.new(438, 186)
		cap.Parent = panel
		local rs = game.ReplicatedStorage
		local harbor = player:GetAttribute("VFDeployReady") == "DeadHarbor"
		local versus = rs:GetAttribute("VFPvP") == true
		local explore = player:GetAttribute("VFExploreMap")
		local map = require(rs.shared.MapRotationConfig).Get(if explore then explore elseif versus then rs:GetAttribute("VFRotationMap") else nil)
		local mode = if not harbor then "PRACTICE"
			elseif explore then "SOLO EXPLORE"
			elseif versus then require(rs.shared.GameModeConfig).Get(rs:GetAttribute("VFMatchMode")).label
			else "SOLO RELAY"
		local title = ui.Label(panel, {
			text = if harbor then string.upper(if map then map.name else "Dead Harbor") else "FOUNDRY",
			size = UDim2.new(1, -32, 0, 38),
			position = UDim2.fromOffset(16, 4),
			textSize = 30,
		})
		title.FontFace = ui.Face(Enum.FontWeight.Heavy)
		local message = ui.Label(panel, {
			text = mode .. (if explore then "    /    EXPLORING" else "    /    MATCH RUNNING"),
			size = UDim2.new(1, -32, 0, 22),
			position = UDim2.fromOffset(16, 40),
			textSize = 14,
			color = theme.Color.Amber,
			wrap = true,
		})
		message.FontFace = ui.Face(Enum.FontWeight.Bold)
		local view = player:GetAttribute("VFMenuPerspective")
		local isFirst = view == "FPS" or view == "Fists"
		local cameraButton = ui.Button(panel, {
			name = "SwitchView",
			text = if isFirst then "THIRD PERSON" else "FIRST PERSON",
			size = UDim2.new(0.5, -20, 0, 42),
			position = UDim2.fromOffset(16, 75),
			textSize = 14,
			onActivate = function()
				if pending then
					return
				end
				dismiss()
				player:SetAttribute("VFMenuPerspective", if isFirst then "TPS" else "FPS")
			end,
		})
		local controls = ui.Button(panel, {
			name = "MatchControls",
			text = "CONTROLS",
			size = UDim2.new(0.5, -20, 0, 42),
			position = UDim2.new(0.5, 4, 0, 75),
			textSize = 14,
			onActivate = function()
				if pending then
					return
				end
				dismiss()
				task.defer(require(script.Parent.Parent.ControlDesk).open)
			end,
		})
		local stay = ui.Button(panel, {
			name = "Btn_STAY_IN_MATCH",
			text = "RESUME",
			primary = true,
			size = UDim2.new(0.5, -20, 0, 50),
			position = UDim2.fromOffset(16, 124),
			onActivate = function()
				if not pending then
					dismiss()
				end
			end,
		})
		stay.Modal = true
		local confirm = false
		local leave: TextButton
		leave = ui.Button(panel, {
			text = "LEAVE MATCH",
			name = "Leave",
			size = UDim2.new(0.5, -20, 0, 50),
			position = UDim2.new(0.5, 4, 0, 124),
			onActivate = function()
				if pending then
					return
				end
				if not confirm then
					confirm = true
					cameraButton.Visible = false
					controls.Visible = false
					message.Size = UDim2.new(1, -32, 0, 78)
					title.Text = "LEAVE MATCH?"
					message.Text = "You will return to the lobby. Your current match participation will end."
					leave.Text = "RETURN TO LOBBY"
					leave.BackgroundColor3 = Color3.fromHex("922333")
					if user.GamepadEnabled then
						guiService.SelectedObject = stay
					end
					return
				end
				pending = true
				title.Text = "RETURNING TO LOBBY"
				message.Text = "Waiting for server confirmation…"
				send("ReturnLobby", nil)
				task.delay(6, function()
					if current == gui and pending then
						pending = false
						title.Text = "NO RESPONSE"
						message.Text = "No confirmation received. Retry or stay in match."
						leave.Text = "RETRY"
					end
				end)
			end,
		})
		for _, button in { stay, leave, cameraButton, controls } do
			button.FontFace = ui.Face(Enum.FontWeight.Bold)
			local corner = button:FindFirstChildOfClass("UICorner")
			if corner then
				corner.CornerRadius = UDim.new(0, 2)
			end
		end
		if user.GamepadEnabled then
			guiService.SelectedObject = stay
		end
	end
	return toggle, dismiss
end
