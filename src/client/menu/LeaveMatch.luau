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
		gui.Parent = player.PlayerGui
		local shade = ui.Frame(gui, { size = UDim2.fromScale(1, 1), color = theme.Color.Void, transparency = 0.34 })
		shade.Active = true
		local panel = ui.Frame(shade, {
			size = UDim2.new(0.9, 0, 0, 190),
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromScale(0.5, 0.5),
			color = theme.Color.Panel,
		})
		local cap = Instance.new("UISizeConstraint")
		cap.MaxSize = Vector2.new(520, 190)
		cap.Parent = panel
		local title = ui.Label(panel, {
			text = "MATCH MENU",
			size = UDim2.new(1, -32, 0, 40),
			position = UDim2.fromOffset(16, 10),
			textSize = 23,
			color = theme.Color.Amber,
		})
		local message = ui.Label(panel, {
			text = "The match is still running.",
			size = UDim2.new(1, -32, 0, 61),
			position = UDim2.fromOffset(16, 49),
			textSize = 16,
			wrap = true,
		})
		local stay = ui.Button(panel, {
			text = "STAY IN MATCH",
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
					title.Text = "Leave match?"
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
						title.Text = "SERVER NOT RESPONDING"
						message.Text = "No confirmation received. Retry or stay in match."
						leave.Text = "RETRY"
					end
				end)
			end,
		})
		if user.GamepadEnabled then
			guiService.SelectedObject = stay
		end
	end
	return toggle, dismiss
end
