--!strict
local input = game:GetService("UserInputService")
local player = game.Players.LocalPlayer
local C = require(script.Parent.Components)
local rank = require(game.ReplicatedStorage.shared.RankData)
local mark = require(script.Parent.RankInsignia)
local offset = UDim2.fromOffset
local rgb = Color3.fromHex
return function(parent: Instance, ctx: any, categories: { string }, current: string)
	local page = parent:FindFirstChild("SettingsPage") :: Frame
	local tabs = page:FindFirstChild("SettingsTabs") :: ScrollingFrame
	local title = page:FindFirstChild("SettingsTitle") :: TextLabel
	local pad = title.Position.X.Offset
	local h = title.Size.Y.Offset
	local active = table.find(categories, current) or 1
	local compact = ctx.layout.width < 790 or ctx.layout.height < 390
	local large = ctx.layout.height >= 830
	local padInput = input.PreferredInput == Enum.PreferredInput.Gamepad
	local touch = input.PreferredInput == Enum.PreferredInput.Touch
	local ground = C.Frame(page, {
		name = "Atmosphere",
		size = UDim2.new(1, 270, 1, 260),
		position = offset(-135, -150),
		color = "030609",
		zIndex = 0,
	})
	local light = Instance.new("UIGradient")
	ground.BackgroundColor3 = Color3.new(1, 1, 1)
	light.Color = ColorSequence.new(rgb("040608"), rgb("11181E"))
	light.Rotation = 70
	light.Parent = ground
	for i, layer in
		{
			{ 0.38, 0.92, 0.72, 1.08, 0.64, 0 },
			{ 0.54, 0.98, 0.59, 0.89, 0.76, 170 },
			{ 0.19, 0.83, 0.6, 1, 0.90, 215 },
		}
	do
		if ctx.lowGraphics and i > 1 then
			break
		end
		local mist = Instance.new("ImageLabel")
		mist.Name = "Mist"
		mist.BackgroundTransparency = 1
		mist.AnchorPoint = Vector2.one / 2
		mist.Position = UDim2.fromScale(layer[1], layer[2])
		mist.Size = UDim2.fromScale(layer[3], layer[4])
		mist.Image = "rbxasset://textures/particles/smoke_main.dds"
		mist.ImageTransparency = layer[5]
		mist.Rotation = layer[6]
		mist.ImageColor3 = rgb("9AA5B4")
		mist.Parent = ground
	end
	title.FontFace = C.Face(Enum.FontWeight.Heavy)
	local rule = C.Frame(page, { size = UDim2.new(0.45, 0, 0, 1), position = offset(pad, h - 1), color = "464B51" })
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(0, 1)
	fade.Parent = rule
	local profile = ctx.profile()
	local band = rank.Resolve(profile.level, profile.xp).rank
	local size = math.clamp(h - 10, 26, 52)
	local emblem = C.Frame(page, {
		name = "Identity",
		size = offset(size, size),
		position = UDim2.new(1, -pad - size, 0, math.floor((h - size) / 2)),
		transparency = 1,
	})
	mark(emblem, band.index, true)
	local name = C.Label(page, {
		text = player.DisplayName,
		size = offset(136, math.floor(h * 0.47)),
		position = UDim2.new(1, -pad - size - 142, 0, math.floor(h * 0.08)),
		textSize = if compact then 12 elseif large then 20 else 16,
		align = Enum.TextXAlignment.Right,
		truncate = Enum.TextTruncate.AtEnd,
	})
	name.FontFace = C.Face(Enum.FontWeight.Bold)
	C.Label(page, {
		text = band.name .. "    LV " .. profile.level,
		size = offset(136, math.ceil(h * 0.40)),
		position = UDim2.new(1, -pad - size - 142, 0, math.floor(h * 0.51)),
		textSize = if compact then 10 elseif large then 16 else 13,
		color = band.accent,
		align = Enum.TextXAlignment.Right,
	})
	if ctx.layout.width >= 640 then
		local members = ctx.party().members
		C.Label(page, {
			text = "PARTY    " .. tostring(#members),
			size = offset(94, h),
			position = UDim2.new(1, -pad - size - 250, 0, 0),
			textSize = if compact then 11 elseif large then 18 else 14,
			color = "BFC7CE",
			align = Enum.TextXAlignment.Right,
		})
	end
	local function key(host: Instance, text: string, x: number, y: number, width: number)
		local label = C.Label(host, {
			text = text,
			position = offset(x, y),
			size = offset(width, 22),
			color = "F0F1F3",
			align = Enum.TextXAlignment.Center,
			textSize = if large then 15 else 12,
		})
		label.BackgroundColor3 = rgb("32363A")
		label.BackgroundTransparency = 0.28
		label.FontFace = C.Face(Enum.FontWeight.Bold)
	end
	local function unbox(b: TextButton)
		b.BackgroundTransparency = 1
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = 1
		end
	end
	for i, id in { "PreviousCategory", "NextCategory" } do
		local dir = if i == 1 then -1 else 1
		local x = if i == 1 then pad else tabs.Position.X.Offset + tabs.Size.X.Offset + 2
		local b = C.Button(page, {
			name = id,
			text = "",
			size = offset(24, 44),
			position = offset(x, tabs.Position.Y.Offset),
			onActivate = function()
				local dest = categories[(active - 1 + dir) % #categories + 1]
				C.Invoke(tabs:FindFirstChild("SettingsTab_" .. dest) :: TextButton)
			end,
		})
		unbox(b)
		b.Selectable = false
		b.Visible = not touch and not padInput
		if b.Visible then
			key(b, if i == 1 then "Q" else "E", 0, 11, 22)
		end
	end
	for i, id in { "SettingsBack", "SettingsReset" } do
		local button = page:FindFirstChild(id) :: TextButton
		unbox(button)
		button.TextSize = if compact then 13 elseif large then 18 else 15
		button.Text = if i == 1 then "BACK" else "RESET TAB"
		if not touch then
			button.TextXAlignment = Enum.TextXAlignment.Right
			if i == 1 then
				key(button, if padInput then "B" else "BKSP", 0, 11, 38)
			elseif not padInput then
				key(button, "R", 4, 11, 26)
			end
		end
	end
end
