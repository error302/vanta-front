--!strict
-- MENU-05 map deployment loading screen. Map-specific layout, real stage text,
-- determinate or indeterminate progress, timeout and return handling.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MenuTheme = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme"))
local BrandAssets = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("BrandAssets"))
local Components = require(script.Parent.Components)
local input = game:GetService("UserInputService")
local selection = game:GetService("GuiService")

local DeployScreen = {}

export type MapView = {
	id: string,
	name: string,
	mode: string,
	modeId: string?,
	objective: string,
	tip: string,
	status: string,
	accent: string,
}

export type Handle = {
	setStage: (text: string, fraction: number?) -> (),
	fail: (message: string) -> (),
	finish: (onDone: () -> ()) -> (),
	destroy: () -> (),
}

function DeployScreen.Show(map: MapView, layout: MenuTheme.Layout, onReturn: () -> (), onRetry: () -> ()): Handle
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "VF_Deploy"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false
	gui.DisplayOrder = 90
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local color = MenuTheme.Color
	-- Leave a fast admission on the existing camera transition. Catch input
	-- immediately so there is no second click through to the lobby.
	local shield = Components.Frame(gui, { size = UDim2.fromScale(1, 1), transparency = 1 })
	shield.Active = true
	selection.SelectedObject = nil
	local art = Components.Frame(gui, { size = UDim2.fromScale(1, 1), color = color.Void, name = "Art" })
	local photo = BrandAssets.MapImages[map.id]
	if typeof(photo) == "number" and photo > 0 then
		local image = Instance.new("ImageLabel")
		image.Name = "MapImage"
		image.Image = "rbxassetid://" .. tostring(photo)
		image.Size = UDim2.fromScale(1, 1)
		image.ScaleType = Enum.ScaleType.Crop
		image.BackgroundTransparency = 1
		image.Parent = art
	elseif map.id ~= "TrainingFacility" then
		require(script.Parent.Armory).preview(art, map.id, true)
	end
	local function shade(rotation: number, from: number, to: number)
		local wash = Components.Frame(art, { size = UDim2.fromScale(1, 1), color = color.Void })
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = rotation
		gradient.Transparency = NumberSequence.new(from, to)
		gradient.Parent = wash
	end
	shade(0, 0.04, 0.96)
	shade(90, 0.91, 0.04)
	local safe = Components.Frame(gui, {
		name = "Briefing",
		size = UDim2.fromScale(0.88, 1),
		position = UDim2.fromScale(0.06, 0),
		transparency = 1,
	})
	art.Visible, safe.Visible = false, false
	local function label(text: string, tint: string, weight: Enum.FontWeight)
		local view = Components.Label(safe, { text = text, color = tint, size = UDim2.fromOffset(1, 1) })
		view.FontFace = Components.Face(weight)
		return view
	end
	local mode = label(string.upper(map.mode), color.Amber, Enum.FontWeight.Bold)
	local badge = if map.modeId then require(script.Parent.Parent.ModeEmblem)(safe,map.modeId,54) else nil
	local tip = label(map.tip or "", color.Muted, Enum.FontWeight.Medium)
	tip.TextTruncate = Enum.TextTruncate.AtEnd
	local title = label(string.upper(map.name), color.Text, Enum.FontWeight.Heavy)
	local objective = label(map.objective, color.Text, Enum.FontWeight.Medium)
	objective.TextWrapped = true
	local stage = label("CONNECTING", color.Text, Enum.FontWeight.Bold)
	local rail = Components.Frame(safe, { color = color.Text, transparency = 0.78, size = UDim2.fromOffset(1, 2) })
	rail.ClipsDescendants = true
	local fill = Components.Frame(rail, { color = color.Amber, size = UDim2.fromScale(0.2, 1) })
	local buttons = Components.Frame(safe, { size = UDim2.fromOffset(1, 44), transparency = 1 })
	buttons.Visible = false
	local finished, failed, closed = false, false, false
	local function choose(action: () -> ())
		if not failed or closed or finished then
			return
		end
		failed = false
		action()
	end
	local retry = Components.Button(buttons, {
		text = "RETRY",
		primary = true,
		size = UDim2.new(0.4, -5, 1, 0),
		onActivate = function()
			choose(onRetry)
		end,
	})
	local back = Components.Button(buttons, {
		text = "RETURN TO LOBBY",
		size = UDim2.new(0.6, -5, 1, 0),
		position = UDim2.new(0.4, 5, 0, 0),
		onActivate = function()
			choose(onReturn)
		end,
	})
	retry.NextSelectionRight, back.NextSelectionLeft = back, retry
	for _, button in { retry, back } do
		button.FontFace = Components.Face(Enum.FontWeight.Bold)
		local corner = button:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(0, 2)
		end
	end
	local function arrange()
		-- A photo may extend under a notch. Never put a button there.
		local insets = selection:GetInsetArea(Enum.ScreenInsets.None)
		local width, height = safe.AbsoluteSize.X, safe.AbsoluteSize.Y
		art.Position = UDim2.fromOffset(insets.Min.X - gui.AbsolutePosition.X, insets.Min.Y - gui.AbsolutePosition.Y)
		art.Size = UDim2.fromOffset(insets.Width, insets.Height)
		local small = height < 400
		local large = math.clamp(math.floor(math.min(height * 0.14, width * 0.12)), 28, 80)
		local base = if small then 13 else math.clamp(math.floor(15 * layout.scale), 15, 23)
		local bottom = math.max(12, math.round(height * 0.075))
		local pos = math.max(40, math.floor(height * (if failed then 0.23 else 0.39)))
		local function line(view: TextLabel, y: number, w: number, h: number, size: number)
			view.Size = UDim2.fromOffset(w, h)
			view.Position = UDim2.fromOffset(0, y)
			view.TextSize = size
		end
		line(mode, pos - base - 5, width, base + 4, base)
		if badge then
			local side = math.clamp(math.floor(height*.15),40,92)
			badge.Size=UDim2.fromOffset(side,side)
			badge.Position=UDim2.fromOffset(0,pos-base-side-12)
			badge.Visible=not failed
		end
		tip.Visible = not failed and height>=300
		line(tip,height-bottom-2*base-28,width,base+4,base)
		line(title, pos, width, large + 6, large)
		line(objective, pos + large + 10, math.min(width, base * 34), base * 3 + 4, base + 1)
		objective.TextYAlignment = Enum.TextYAlignment.Top
		line(stage, height - bottom - base - 15, width, base + 4, base)
		rail.Size = UDim2.fromOffset(width, 3)
		rail.Position = UDim2.fromOffset(0, height - bottom - 3)
		buttons.Size = UDim2.fromOffset(math.min(width, 440), if small then 44 else 50)
		buttons.Position = UDim2.new(0, 0, 1, -bottom - buttons.Size.Y.Offset)
		retry.TextSize, back.TextSize = base + 1, base + 1
	end
	safe:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()
	local reduced = player:GetAttribute("VFReducedMotion") == true or selection.ReducedMotionEnabled
	local created = os.clock()
	local fraction: number? = nil
	local function reveal()
		art.Visible, safe.Visible = true, true
	end
	if map.modeId then
		reveal()
		local image = art:FindFirstChild("MapImage")
		if image and image:IsA("ImageLabel") and not reduced then
			game:GetService("TweenService"):Create(image,TweenInfo.new(12,Enum.EasingStyle.Sine),{Size=UDim2.fromScale(1.04,1.04),Position=UDim2.fromScale(-.02,-.02)}):Play()
		end
	end
	local function close()
		closed = true
		if selection.SelectedObject and selection.SelectedObject:IsDescendantOf(gui) then
			selection.SelectedObject = nil
		end
		gui:Destroy()
	end
	local function fail(message: string)
		if finished or closed or failed then
			return
		end
		failed = true
		reveal()
		mode.Text = "DEPLOYMENT PAUSED"
		objective.Text = message
		stage.Visible, rail.Visible, buttons.Visible = false, false, true
		arrange()
		if input.PreferredInput == Enum.PreferredInput.Gamepad then
			selection.SelectedObject = retry
		end
	end
	local keys = input.InputBegan:Connect(function(key, processed)
		if not failed or processed or input:GetFocusedTextBox() then
			return
		end
		if key.KeyCode == Enum.KeyCode.Return then
			choose(onRetry)
		elseif key.KeyCode == Enum.KeyCode.ButtonB or key.KeyCode == Enum.KeyCode.Backspace then
			choose(onReturn)
		end
	end)
	local progress = RunService.RenderStepped:Connect(function()
		if failed or finished then
			return
		end
		local elapsed = os.clock() - created
		if not map.modeId and elapsed < 0.18 then
			return
		end
		if not art.Visible then
			reveal()
		end
		if not fraction and not reduced then
			fill.Position = UDim2.fromScale(1.2 * (elapsed % 1.3) / 1.3 - 0.2, 0)
		end
	end)
	gui.Destroying:Once(function()
		keys:Disconnect()
		progress:Disconnect()
	end)
	return {
		setStage = function(text: string, value: number?)
			if finished or failed or closed then
				return
			end
			stage.Text = text
			fraction = value
			fill.Position = UDim2.fromOffset(0, 0)
			fill.Size = UDim2.fromScale(if value then math.clamp(value, 0, 1) else 0.2, 1)
		end,
		fail = fail,
		finish = function(onDone: () -> ())
			if finished or closed then
				return
			end
			finished = true
			stage.Text = "ENTERING MATCH"
			fill.Position = UDim2.fromOffset(0, 0)
			fill.Size = UDim2.fromScale(1, 1)
			task.delay(if reduced then 0 else MenuTheme.Motion.Deploy, function()
				if closed or not gui.Parent then
					return
				end
				close()
				onDone()
			end)
		end,
		destroy = close,
	}
end

return DeployScreen
