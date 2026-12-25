--!strict
-- MENU-05 map deployment loading screen. Map-specific layout, real stage text,
-- determinate or indeterminate progress, timeout and return handling.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MenuTheme = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme"))
local BrandAssets = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("BrandAssets"))
local Components = require(script.Parent.Components)
local logo = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("VantaLogo"))

local DeployScreen = {}

export type MapView = {
	id: string,
	name: string,
	mode: string,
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

local TIMEOUT = MenuTheme.Timeout.Deploy

function DeployScreen.Show(map: MapView, layout: MenuTheme.Layout, onReturn: () -> (), onRetry: () -> ()): Handle
	local player = Players.LocalPlayer
	local scale = layout.scale
	local function px(value: number): number
		return math.max(value, math.round(value * scale))
	end
	local compact = layout.compact
	local accent = map.accent
	local gui = Instance.new("ScreenGui")
	gui.Name = "VF_Deploy"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 90
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	local root = Components.Frame(gui, {
		size = UDim2.fromScale(1, 1),
		color = MenuTheme.Color.Void,
		name = "Root",
	})
	local safe = Components.Frame(root, {
		size = UDim2.fromScale(1, 1),
		color = MenuTheme.Color.Void,
		transparency = 1,
		name = "Safe",
	})
	safe.AnchorPoint = Vector2.new(0.5, 0.5)
	safe.Position = UDim2.fromScale(0.5, 0.5)
	safe.Size = UDim2.fromScale(1, 1)
	-- Ambient backdrop: large diagonal accent bars and a procedural skyline.
	local art = Components.Frame(safe, {
		size = UDim2.fromScale(1, 1),
		color = MenuTheme.Color.Backdrop,
		name = "Art",
	})
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 35
	gradient.Color = ColorSequence.new(Color3.fromHex(MenuTheme.Color.Backdrop), Color3.fromHex(MenuTheme.Color.Void))
	gradient.Parent = art
	for i = 1, 5 do
		local bar = Components.Frame(art, {
			size = UDim2.fromScale(0.012, 0.9),
			position = UDim2.fromScale(0.05 + i * 0.055, 0.05 + (i % 2) * 0.06),
			anchor = Vector2.new(0.5, 0),
			color = accent,
			name = "AccentBar",
		})
		bar.BackgroundTransparency = 0.86
		bar.Rotation = 14
	end
	local blockCount = 12
	for i = 1, blockCount do
		local height = 0.12 + ((i * 37) % 26) / 100
		local tower = Components.Frame(art, {
			size = UDim2.new(1 / blockCount, -6, height, 0),
			position = UDim2.fromScale((i - 1) / blockCount, 1 - height - 0.02),
			color = if i % 3 == 0 then accent else MenuTheme.Color.Panel,
			name = "Skyline",
		})
		tower.BackgroundTransparency = if i % 3 == 0 then 0.86 else 0.72
	end
	local mapImage = BrandAssets.MapImages[map.id]
	if typeof(mapImage) == "number" and mapImage > 0 then
		local img = Instance.new("ImageLabel")
		img.Name = "MapImage"
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = "rbxassetid://" .. tostring(mapImage)
		img.ScaleType = Enum.ScaleType.Crop
		img.ImageTransparency = 0.63
		img.Parent = art
	end

	if map.id ~= "TrainingFacility" and (typeof(mapImage) ~= "number" or mapImage <= 0) then
		local window = Components.Frame(art, {
			name = "Arena",
			position = UDim2.fromScale(if compact then 0.58 else 0.56, 0.16),
			size = UDim2.fromScale(0.44, 0.68),
			transparency = 1,
		})
		require(script.Parent.Armory).preview(window, map.id, true)
	end
	local dx = if compact then 0.05 else 0.07
	local top = if compact then 0.06 else 0.1
	local titleWidth = if compact then 0.9 else 0.56
	local mark = logo(safe, { iconOnly = true })
	mark.AnchorPoint = Vector2.new(1, 0)
	mark.Position = UDim2.fromScale(1 - dx, 0.012)
	local markSize = math.floor(math.min(layout.width * 0.18, layout.height * (if compact then 0.14 else 0.17)))
	mark.Size = UDim2.fromOffset(markSize, markSize)
	local harbor = map.id == "DeadHarbor"
	Components.Label(safe, {
		text = "VANTA FRONT   /   DEPLOYMENT",
		size = UDim2.fromScale(if compact then 0.72 else 0.4, 0.04),
		position = UDim2.fromScale(dx, top),
		color = accent,
		font = MenuTheme.Font.Heading,
		textSize = math.max(12, math.round(12 * scale)),
	})
	local title = Components.Label(safe, {
		text = string.upper(map.name),
		size = UDim2.fromScale(titleWidth, 0.2),
		position = UDim2.fromScale(dx, top + 0.05),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = math.max(28, math.round(44 * scale)),
		wrap = true,
	})
	if harbor then
		if compact then
			local badge = math.floor(layout.height * 0.09)
			mark.Size = UDim2.fromOffset(badge, badge)
		end
		local plan = require(ReplicatedStorage.shared.DeadHarbor)
		local band = Components.Frame(safe, {
			name = "HarborPlan",
			size = UDim2.fromScale(titleWidth, 0.17),
			position = UDim2.fromScale(dx, top + 0.055),
			color = accent,
		})
		local wash = Instance.new("UIGradient")
		wash.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(167, 211, 230))
		wash.Parent = band
		for _, cargo in plan.cargo do
			local block = Components.Frame(band, {
				name = "Cargo",
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.fromScale(0.5 + cargo[1] / plan.width, 0.5 + cargo[2] / plan.depth),
				size = UDim2.fromScale(cargo[3] / plan.width, cargo[4] / plan.depth),
				color = MenuTheme.Color.Void,
				transparency = 0.88,
			})
			Components.Stroke(block, MenuTheme.Color.Text, 0.65)
		end
		title.Parent = band
		title.Size = UDim2.fromScale(0.96, 0.96)
		title.Position = UDim2.fromScale(0.02, 0.02)
		title.TextColor3 = Color3.fromHex(MenuTheme.Color.Void)
		title.TextXAlignment = Enum.TextXAlignment.Center
		title.TextWrapped = false
		title.TextScaled = true
	end
	Components.Label(safe, {
		text = string.upper(map.mode) .. "   /   " .. string.upper(map.status),
		size = UDim2.fromScale(titleWidth, 0.05),
		position = UDim2.fromScale(dx, top + 0.24),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Heading,
		textSize = math.max(11, math.round(13 * scale)),
	})
	local card = Components.Frame(safe, {
		size = UDim2.fromScale(titleWidth, if compact then 0.26 else 0.2),
		position = UDim2.fromScale(dx, top + 0.31),
		color = MenuTheme.Color.Panel,
		transparency = 0.14,
		radius = MenuTheme.Radius.Panel,
		name = "Brief",
	})
	Components.Stroke(card, MenuTheme.Color.Line, 0.5)
	Components.Label(card, {
		text = "OBJECTIVE",
		size = UDim2.new(1, -24, 0, 18),
		position = UDim2.fromOffset(12, 8),
		color = accent,
		font = MenuTheme.Font.Heading,
		textSize = math.max(10, math.round(11 * scale)),
	})
	Components.Label(card, {
		text = map.objective,
		size = UDim2.new(1, -24, 1, -34),
		position = UDim2.fromOffset(12, 28),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Body,
		textSize = math.max(11, math.round(14 * scale)),
		wrap = true,
	})
	if not compact then
		Components.Label(safe, {
			text = "TIP",
			size = UDim2.fromScale(0.3, 0.03),
			position = UDim2.fromScale(0.66, top + 0.1),
			color = accent,
			font = MenuTheme.Font.Heading,
			textSize = math.max(11, math.round(12 * scale)),
		})
		Components.Label(safe, {
			text = map.tip,
			size = UDim2.fromScale(0.27, 0.16),
			position = UDim2.fromScale(0.66, top + 0.14),
			color = MenuTheme.Color.Muted,
			font = MenuTheme.Font.Body,
			textSize = math.max(12, math.round(14 * scale)),
			wrap = true,
		})
	end

	-- Live status rail along the bottom.
	local railY = if compact then 0.7 else 0.78
	local stage = Components.Label(safe, {
		text = "PREPARING DEPLOYMENT",
		size = UDim2.fromScale(titleWidth, 0.045),
		position = UDim2.fromScale(dx, railY - 0.07),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = math.max(12, math.round(14 * scale)),
	})
	local railWidth = if compact then 0.9 else 0.56
	local rail, fill = Components.Bar(safe, 10, math.max(4, math.round(5 * scale)), accent)
	rail.Size = UDim2.new(railWidth, 0, 0, math.max(4, math.round(5 * scale)))
	rail.Position = UDim2.fromScale(dx, railY)
	fill.Size = UDim2.fromScale(0.22, 1)
	local pct = Components.Label(safe, {
		text = "WAITING",
		size = UDim2.fromScale(0.2, 0.04),
		position = UDim2.fromScale(dx + railWidth - 0.2, railY - 0.07),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Mono,
		textSize = math.max(11, math.round(12 * scale)),
		align = Enum.TextXAlignment.Right,
	})
	local failure = Components.Label(safe, {
		text = "",
		size = UDim2.fromScale(railWidth, 0.07),
		position = UDim2.fromScale(dx, railY + 0.05),
		color = MenuTheme.Color.Red,
		font = MenuTheme.Font.Body,
		textSize = math.max(12, math.round(13 * scale)),
		wrap = true,
	})
	local returnBtn = Components.Button(safe, {
		text = "RETURN TO LOBBY",
		size = UDim2.fromOffset(px(190) + 30, px(42)),
		position = UDim2.new(dx, px(170) + 30, railY + 0.13, 0),
		onActivate = onReturn,
	})
	local retryButton = Components.Button(safe, {
		text = "RETRY",
		size = UDim2.fromOffset(px(140) + 30, px(42)),
		position = UDim2.fromScale(dx, railY + 0.13),
		primary = true,
		onActivate = function()
			failure.Text = ""
			retryButton.Visible = false
			returnBtn.Visible = false
			onRetry()
		end,
	})
	retryButton.Visible = false
	returnBtn.Visible = false
	retryButton.Selectable = false
	returnBtn.Selectable = false

	local handle: Handle = nil :: any
	local started = os.clock()
	local phase = 0
	local spinning = true
	local fraction: number? = nil
	local done = false
	local cancelled = false
	local failureMessage = ""
	local timeoutAt = TIMEOUT

	local function showFailure(message: string)
		if done then
			return
		end
		failureMessage = message
		failure.Text = message
		stage.Text = "DEPLOYMENT PAUSED"
		pct.Text = "FAILED"
		spinning = false
		retryButton.Visible = true
		returnBtn.Visible = true
		retryButton.Selectable = true
		returnBtn.Selectable = true
	end

	handle = {
		setStage = function(text: string, value: number?)
			if done then
				return
			end
			failureMessage = ""
			failure.Text = ""
			retryButton.Visible = false
			returnBtn.Visible = false
			retryButton.Selectable = false
			returnBtn.Selectable = false
			stage.Text = text
			fraction = value
			spinning = value == nil
			started = os.clock()
			timeoutAt = TIMEOUT
		end,
		fail = function(message: string)
			showFailure(message)
		end,
		finish = function(onDone: () -> ())
			if done then
				return
			end
			done = true
			spinning = false
			stage.Text = "ENTERING " .. string.upper(map.name)
			pct.Text = "READY"
			fill.Size = UDim2.fromScale(1, 1)
			task.spawn(function()
				local begin = os.clock()
				local duration = if game.Players.LocalPlayer:GetAttribute("VFReducedMotion")
					then 0
					else MenuTheme.Motion.Deploy
				while os.clock() - begin < duration do
					if cancelled or not gui.Parent then
						return
					end
					local alpha = math.min(1, (os.clock() - begin) / duration) * 0.85
					root.BackgroundTransparency = alpha
					art.BackgroundTransparency = alpha
					game:GetService("RunService").RenderStepped:Wait()
				end
				if cancelled or not gui.Parent then
					return
				end
				gui:Destroy()
				onDone()
			end)
		end,
		destroy = function()
			done = true
			cancelled = true
			spinning = false
			gui:Destroy()
		end,
	}

	local connection = RunService.RenderStepped:Connect(function(dt: number)
		if done or failureMessage ~= "" then
			return
		end
		phase += dt
		if os.clock() - started > timeoutAt then
			showFailure("Deployment is taking longer than expected. Check your connection and retry.")
			return
		end
		if fraction then
			local wave = 0.94 + math.sin(phase * 3.2) * 0.04
			fill.Size = UDim2.fromScale(math.clamp(fraction * wave, 0, 1), 1)
			pct.Text = string.format("%d%%", math.floor(fraction * 100))
		elseif spinning then
			local dots = 1 + math.floor(phase * 2.5) % 3
			fill.Size = UDim2.fromScale(0.18 + 0.06 * math.sin(phase * 2.4), 1)
			pct.Text = string.rep(".", dots)
		end
	end)
	local oldDestroy = handle.destroy
	handle.destroy = function()
		connection:Disconnect()
		oldDestroy()
	end
	local oldFinish = handle.finish
	handle.finish = function(onDone: () -> ())
		connection:Disconnect()
		oldFinish(onDone)
	end
	return handle
end

return DeployScreen
