--!strict
-- MENU rank badge. A compact header identity: procedural emblem, level, rank
-- name and a slim XP bar. Reads only session attributes passed by MenuApp and
-- pure ladder data from RankData. Theme tokens are read, never redefined in
-- MenuTheme: the rank accents live in RankData.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("shared")
local MenuTheme = require(shared:WaitForChild("Config"):WaitForChild("MenuTheme"))
local RankData = require(shared:WaitForChild("RankData"))
local Components = require(script.Parent.Components)

export type Handle = {
	frame: TextButton,
	width: number,
	detail: RankData.Detail,
	layout: (layout: MenuTheme.Layout) -> number,
	update: (level: number, xp: number) -> (),
	celebrate: (promoted: boolean, reduced: boolean) -> (),
}

local RankBadge = {}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

-- One procedural emblem layer: a rotated frame with a border stroke. No image
-- asset is uploaded or copied; every mark is drawn from UI primitives.
local function diamond(parent: Instance, filled: boolean): (Frame, UIStroke)
	local frame = Instance.new("Frame")
	frame.Name = "Diamond"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(10, 10)
	frame.Rotation = 45
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BackgroundTransparency = if filled then 0.15 else 1
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 1
	stroke.Transparency = if filled then 0 else 0.15
	stroke.Parent = frame
	frame.Parent = parent
	return frame, stroke
end

function RankBadge.Build(parent: Instance, layout: MenuTheme.Layout, onActivate: (() -> ())?): Handle
	local button = Instance.new("TextButton")
	button.Name = "RankBadge"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Text = ""
	button.AutoButtonColor = false
	button.AutoLocalize = false
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.Selectable = true
	button.Active = true
	button.ZIndex = 4
	local selection = Instance.new("Frame")
	selection.Name = "FocusTemplate"
	selection.BackgroundTransparency = 1
	selection.BorderSizePixel = 0
	selection.Size = UDim2.fromScale(1, 1)
	button.SelectionImageObject = selection
	button.Parent = parent

	local glow = Components.Frame(button, {
		size = UDim2.fromScale(1, 1),
		color = MenuTheme.Color.Amber,
		transparency = 1,
		radius = 6,
		zIndex = 0,
		name = "Glow",
	})
	local focusStroke = Components.Stroke(button, MenuTheme.Color.Amber, 1, 1)

	local emblem = Instance.new("Frame")
	emblem.Name = "Emblem"
	emblem.BackgroundTransparency = 1
	emblem.BorderSizePixel = 0
	emblem.Size = UDim2.fromOffset(24, 24)
	emblem.Parent = button
	local ring1, ring1Stroke = diamond(emblem, false)
	local ring2, ring2Stroke = diamond(emblem, false)
	local ring3, ring3Stroke = diamond(emblem, false)
	local core, _coreStroke = diamond(emblem, true)
	local pulse, pulseStroke = diamond(emblem, false)
	pulse.Name = "Pulse"
	pulse.Visible = false

	local levelLabel = Components.Label(button, {
		text = "LV 1",
		size = UDim2.fromOffset(30, 12),
		color = MenuTheme.Color.Amber,
		font = MenuTheme.Font.Heading,
		textSize = 10,
		name = "Level",
	})
	local rankLabel = Components.Label(button, {
		text = "RECRUIT",
		size = UDim2.fromOffset(80, 12),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Heading,
		textSize = 9,
		truncate = Enum.TextTruncate.AtEnd,
		name = "Rank",
	})
	local career = Components.Label(button, {
		text = "CAREER",
		name = "CareerLink",
		color = MenuTheme.Color.Amber,
		font = MenuTheme.Font.Heading,
		textSize = 10,
		size = UDim2.fromOffset(48, 12),
	})
	local xpLabel = Components.Label(button, {
		text = "0 / 1000 XP",
		size = UDim2.fromOffset(80, 10),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Mono,
		textSize = 8,
		align = Enum.TextXAlignment.Right,
		truncate = Enum.TextTruncate.AtEnd,
		name = "XP",
	})
	local rail, fill = Components.Bar(button, 80, 3, MenuTheme.Color.Amber, MenuTheme.Color.Line)
	rail.Name = "XPTrack"
	rail.BackgroundTransparency = 0.55
	fill.Name = "XPFill"

	local handle: Handle = {
		frame = button,
		width = 0,
		detail = "compact",
		layout = function(_layout: MenuTheme.Layout): number
			return 0
		end,
		update = function(_level: number, _xp: number) end,
		celebrate = function(_promoted: boolean, _reduced: boolean) end,
	}

	local lastLayout = layout
	local emblemSize = 24
	local markSize = 18
	local accent = hex(MenuTheme.Color.Amber)
	local hovered = false
	local focused = false
	local pinned = false

	local function xpVisible(): boolean
		if handle.detail == "full" then
			return true
		elseif handle.detail == "minimal" then
			return false
		end
		return pinned or hovered or focused
	end

	local function applyLayout(nextLayout: MenuTheme.Layout): number
		lastLayout = nextLayout
		handle.detail = RankData.Detail(nextLayout.width)
		local width = RankData.BadgeWidth(handle.detail, nextLayout.scale)
		handle.width = width
		local scale = nextLayout.scale
		local height = math.max(28, nextLayout.topBar - 8)
		button.Size = UDim2.fromOffset(width, height)
		-- (1, -16) addresses the badge's right edge because AnchorPoint is (1, 0).
		button.Position = UDim2.new(1, -16, 0, math.round((nextLayout.topBar - height) / 2))

		emblemSize = math.clamp(math.round(26 * math.max(0.8, scale)), 22, 32)
		emblem.Size = UDim2.fromOffset(emblemSize, emblemSize)
		local pad = math.max(4, math.round(4 * scale))
		emblem.Position = UDim2.fromOffset(pad, math.round((height - emblemSize) / 2))
		-- The mark is a rotated square: 0.72 keeps its diagonal inside the frame.
		markSize = math.max(6, math.round(emblemSize * 0.72))
		ring1.Size = UDim2.fromOffset(markSize, markSize)
		ring2.Size = UDim2.fromOffset(math.round(markSize * 0.7), math.round(markSize * 0.7))
		ring3.Size = UDim2.fromOffset(math.round(markSize * 0.44), math.round(markSize * 0.44))
		core.Size = UDim2.fromOffset(math.max(4, math.round(markSize * 0.22)), math.max(4, math.round(markSize * 0.22)))

		local columnX = pad + emblemSize + math.max(4, math.round(5 * scale))
		local columnWidth = math.max(20, width - columnX - pad)
		local rankSize = math.clamp(math.round(11 * scale), 11, 13)
		local levelSize = math.clamp(math.round(12 * scale), 11, 14)
		local xpSize = math.clamp(math.round(10 * scale), 10, 11)
		local rowHeight = math.max(rankSize, levelSize) + 2
		local rowY = math.max(1, math.round(2 * scale))
		local barHeight = math.max(3, math.round(3 * scale))
		local railY = height - barHeight - math.max(2, math.round(3 * scale))
		local levelWidth = math.clamp(math.round(30 * scale), 26, 34)

		levelLabel.TextSize = levelSize
		levelLabel.Size = UDim2.fromOffset(levelWidth, rowHeight)
		levelLabel.Position = UDim2.fromOffset(columnX, rowY)
		levelLabel.Visible = true

		rankLabel.TextSize = rankSize
		rankLabel.Visible = handle.detail ~= "minimal"
		rankLabel.Position = UDim2.fromOffset(columnX + levelWidth + 4, rowY)
		rankLabel.Size = UDim2.fromOffset(math.max(10, columnWidth - levelWidth - 4), rowHeight)

		xpLabel.TextSize = xpSize
		local linkWidth = math.min(columnWidth, 49)
		local showXP = xpVisible() and columnWidth >= 132
		career.Position = UDim2.fromOffset(columnX, math.max(rowY + rowHeight, railY - xpSize - 3))
		career.Size = UDim2.fromOffset(linkWidth, xpSize + 2)
		xpLabel.Size = UDim2.fromOffset(math.max(0, columnWidth - linkWidth), xpSize + 2)
		xpLabel.Visible = showXP
		xpLabel.Position = UDim2.fromOffset(columnX + linkWidth, math.max(rowY + rowHeight, railY - xpSize - 3))

		rail.Position = UDim2.fromOffset(columnX, railY)
		rail.Size = UDim2.fromOffset(columnWidth, barHeight)

		focusStroke.Transparency = if hovered or focused then 0.15 else 1
		return width
	end

	local function paint(progress: RankData.Progress)
		accent = hex(progress.rank.accent)
		levelLabel.TextColor3 = accent
		rankLabel.TextColor3 = hex(MenuTheme.Color.Text)
		levelLabel.Text = RankData.LevelLabel(progress.level)
		rankLabel.Text = progress.rank.name
		xpLabel.Text = RankData.FormatXP(progress.into, progress.span)
		rail.BackgroundColor3 = hex(MenuTheme.Color.Line)
		fill.BackgroundColor3 = accent
		fill.Size = UDim2.fromScale(progress.fraction, 1)
		glow.BackgroundColor3 = accent
		focusStroke.Color = accent
		ring1Stroke.Color = accent
		ring2Stroke.Color = accent
		ring3Stroke.Color = accent
		pulseStroke.Color = accent
		core.BackgroundColor3 = accent
		ring2.Visible = progress.rank.rings >= 2
		ring3.Visible = progress.rank.rings >= 3
	end

	handle.layout = applyLayout
	handle.update = function(level: number, xp: number)
		paint(RankData.Resolve(level, xp))
	end
	handle.celebrate = function(promoted: boolean, reduced: boolean)
		if reduced then
			glow.BackgroundTransparency = 0.72
			pulse.Visible = true
			pulse.Size = UDim2.fromOffset(markSize, markSize)
			pulseStroke.Transparency = 0.35
			task.delay(0.5, function()
				glow.BackgroundTransparency = 1
				pulse.Visible = false
			end)
			return
		end
		glow.BackgroundTransparency = 0.55
		TweenService:Create(glow, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		}):Play()
		pulse.Visible = true
		local start = math.max(6, math.round(markSize * 0.9))
		local target = math.max(12, math.round(markSize * (if promoted then 1.8 else 1.35)))
		pulse.Size = UDim2.fromOffset(start, start)
		pulseStroke.Transparency = 0.1
		TweenService:Create(
			pulse,
			TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(target, target) }
		):Play()
		TweenService:Create(pulseStroke, TweenInfo.new(0.55), { Transparency = 1 }):Play()
		task.delay(0.6, function()
			pulse.Visible = false
		end)
	end

	button.MouseEnter:Connect(function()
		hovered = true
		applyLayout(lastLayout)
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		applyLayout(lastLayout)
	end)
	button.SelectionGained:Connect(function()
		focused = true
		applyLayout(lastLayout)
	end)
	button.SelectionLost:Connect(function()
		focused = false
		applyLayout(lastLayout)
	end)
	-- Touch, mouse and keyboard/gamepad activation pin the XP readout.
	Components.Bind(button, function()
		if handle.detail ~= "minimal" then
			pinned = not pinned
		end
		applyLayout(lastLayout)
		if onActivate then
			onActivate()
		end
	end)

	applyLayout(layout)
	handle.update(1, 0)
	return handle
end

return RankBadge
