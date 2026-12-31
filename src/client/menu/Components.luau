--!strict
-- MENU-01 shared UI primitives built from MenuTheme tokens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local MenuTheme = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme"))

local Components = {}
-- Weak keys: destroyed screen buttons must not be kept alive by this table.
local handlers: { [TextButton]: () -> () } = setmetatable({}, { __mode = "k" }) :: any

-- Programmatic activation for keyboard Return on the focused button.
function Components.Invoke(button: GuiObject): boolean
	if not button:IsA("TextButton") then
		return false
	end
	local handler = handlers[button]
	if not handler then
		return false
	end
	handler()
	return true
end

-- Register a programmatic handler for a TextButton built outside this module.
function Components.Bind(button: TextButton, onActivate: () -> ())
	handlers[button] = onActivate
	button.Activated:Connect(onActivate)
end

export type LabelOptions = {
	text: string?,
	size: UDim2,
	position: UDim2?,
	anchor: Vector2?,
	color: string?,
	font: string?,
	textSize: number?,
	align: Enum.TextXAlignment?,
	wrap: boolean?,
	truncate: Enum.TextTruncate?,
	zIndex: number?,
	name: string?,
}

export type FrameOptions = {
	size: UDim2,
	position: UDim2?,
	anchor: Vector2?,
	color: string?,
	transparency: number?,
	zIndex: number?,
	name: string?,
	radius: number?,
}

export type ButtonOptions = {
	text: string,
	size: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	accent: string?,
	primary: boolean?,
	left: boolean?,
	textSize: number?,
	disabled: boolean?,
	transparent: boolean?,
	strokeOnlyHover: boolean?,
	name: string?,
	onActivate: (() -> ())?,
	onHover: (() -> ())?,
}

function Components.Hex(hex: string): Color3
	return Color3.fromHex(hex)
end

-- Shared condensed display face. Medium for lobby labels, Bold/Heavy for
-- titles and the primary action.
function Components.Face(weight: Enum.FontWeight?): Font
	return Font.new(MenuTheme.FontAsset.Condensed, weight or Enum.FontWeight.Medium)
end

function Components.Corner(parent: Instance, radius: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

function Components.Stroke(parent: Instance, color: string, transparency: number?, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex(color)
	stroke.Transparency = transparency or 0.4
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

function Components.Padding(parent: Instance, left: number, top: number?, right: number?, bottom: number?): UIPadding
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, left)
	pad.PaddingRight = UDim.new(0, right or left)
	pad.PaddingTop = UDim.new(0, top or left)
	pad.PaddingBottom = UDim.new(0, bottom or top or left)
	pad.Parent = parent
	return pad
end

function Components.List(parent: Instance, padding: number, direction: Enum.FillDirection?): UIListLayout
	local list = Instance.new("UIListLayout")
	list.FillDirection = direction or Enum.FillDirection.Vertical
	list.Padding = UDim.new(0, padding)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	list.Parent = parent
	return list
end

function Components.Grid(parent: Instance, cellSize: UDim2, padding: number): UIGridLayout
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = cellSize
	grid.CellPadding = UDim2.fromOffset(padding, padding)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
	grid.VerticalAlignment = Enum.VerticalAlignment.Top
	grid.Parent = parent
	return grid
end

function Components.Label(parent: Instance, opts: LabelOptions): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = opts.name or "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Size = opts.size
	label.Position = opts.position or UDim2.fromOffset(0, 0)
	label.AnchorPoint = opts.anchor or Vector2.zero
	if opts.font == MenuTheme.Font.Heading or opts.font == MenuTheme.Font.Display then
		label.FontFace = Components.Face(Enum.FontWeight.Bold)
	elseif opts.font == MenuTheme.Font.Mono then
		label.FontFace = Components.Face(Enum.FontWeight.Medium)
	else
		label.Font = (Enum.Font :: any)[opts.font or MenuTheme.Font.Body]
	end
	label.TextSize = opts.textSize or MenuTheme.FontSize.Body
	label.TextColor3 = Color3.fromHex(opts.color or MenuTheme.Color.Text)
	label.TextXAlignment = opts.align or Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextWrapped = opts.wrap == true
	label.TextTruncate = opts.truncate or Enum.TextTruncate.None
	label.Text = opts.text or ""
	label.RichText = false
	if opts.zIndex then
		label.ZIndex = opts.zIndex
	end
	label.Parent = parent
	return label
end

function Components.Frame(parent: Instance, opts: FrameOptions): Frame
	local frame = Instance.new("Frame")
	frame.Name = opts.name or "Frame"
	frame.BackgroundColor3 = Color3.fromHex(opts.color or MenuTheme.Color.Panel)
	frame.BackgroundTransparency = opts.transparency or 0
	frame.BorderSizePixel = 0
	frame.Size = opts.size
	frame.Position = opts.position or UDim2.fromOffset(0, 0)
	frame.AnchorPoint = opts.anchor or Vector2.zero
	if opts.zIndex then
		frame.ZIndex = opts.zIndex
	end
	if opts.radius then
		Components.Corner(frame, opts.radius)
	end
	frame.Parent = parent
	return frame
end

-- Apply to a frame or an empty button. Child labels keep their full contrast.
function Components.Fade(surface: GuiObject, color: string, reverse: boolean?, selected: boolean?)
	surface.BackgroundColor3 = Color3.fromHex(color)
	surface.BackgroundTransparency = if selected then 0.06 else 0.18
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = if reverse then 180 else 0
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.64, 0.14),
		NumberSequenceKeypoint.new(1, 0.86),
	})
	gradient.Parent = surface
end

-- Explicit Back controls can use a compact, familiar vector arrow without
-- reducing their hit area or removing the semantic button text/focus target.
function Components.DecorateBack(button: TextButton)
	if button:FindFirstChild("BackArrowIcon") then
		return
	end
	local restText = button.TextTransparency
	local restStroke = button.TextStrokeTransparency
	local icon = Instance.new("Frame")
	icon.Name = "BackArrowIcon"
	icon.Size = UDim2.fromOffset(18, 18)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.BackgroundTransparency = 1
	icon.Active = false
	icon.Selectable = false
	icon.Interactable = false
	icon.Parent = button
	local segments: { Frame } = {}
	local function segment(x: number, y: number, length: number, rotation: number)
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromOffset(x, y)
		line.Size = UDim2.fromOffset(length, 1.7)
		line.Rotation = rotation
		line.BorderSizePixel = 0
		line.Active = false
		line.Selectable = false
		line.Interactable = false
		line.Parent = icon
		table.insert(segments, line)
	end
	segment(9.5, 9, 13, 0)
	segment(5.5, 6.5, 7, -45)
	segment(5.5, 11.5, 7, 45)
	local function refresh()
		local back = string.upper(button.Text) == "BACK"
		icon.Visible = back
		button.TextTransparency = if back then 1 else restText
		button.TextStrokeTransparency = if back then 1 else restStroke
		icon.ZIndex = button.ZIndex + 1
		for _, line in segments do
			line.ZIndex = icon.ZIndex
			line.BackgroundColor3 = button.TextColor3
			line.BackgroundTransparency = restText
		end
	end
	button:GetPropertyChangedSignal("Text"):Connect(refresh)
	button:GetPropertyChangedSignal("TextColor3"):Connect(refresh)
	button:GetPropertyChangedSignal("ZIndex"):Connect(refresh)
	refresh()
end

-- A TextButton with a consistent accent, focus ring and hover feedback.
function Components.Button(parent: Instance, opts: ButtonOptions): TextButton
	local accent = opts.accent or (if opts.primary then MenuTheme.Color.Amber else MenuTheme.Color.Line)
	local base = if opts.primary then MenuTheme.Color.AmberDeep else MenuTheme.Color.Raised
	local button = Instance.new("TextButton")
	button.Name = opts.name or ("Btn_" .. opts.text:gsub("%s+", "_"))
	button.Size = opts.size or UDim2.fromOffset(180, 42)
	button.Position = opts.position or UDim2.fromOffset(0, 0)
	button.AnchorPoint = opts.anchor or Vector2.zero
	button.BackgroundColor3 = Color3.fromHex(if opts.transparent then MenuTheme.Color.Panel else base)
	button.BackgroundTransparency = if opts.transparent then 0.35 else 0.06
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Text = opts.text
	button.FontFace = Components.Face(Enum.FontWeight.Bold)
	button.TextSize = opts.textSize or MenuTheme.FontSize.Button
	button.TextColor3 = Color3.fromHex(if opts.primary then MenuTheme.Color.Amber else MenuTheme.Color.Text)
	button.TextXAlignment = if opts.left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	button.Selectable = true
	button.Active = not opts.disabled
	button.AutoLocalize = false
	button.TextTruncate = Enum.TextTruncate.AtEnd
	-- Empty focus template: focus feedback comes from the accent stroke.
	local selection = Instance.new("Frame")
	selection.BackgroundTransparency = 1
	selection.BorderSizePixel = 0
	selection.Size = UDim2.fromScale(1, 1)
	button.SelectionImageObject = selection
	if opts.left then
		Components.Padding(button, 14, 0, 8, 0)
	end
	Components.Corner(button, 1)
	local stroke = Components.Stroke(button, accent, if opts.primary then 0.18 else 0.88, 1)
	button.BackgroundColor3 = if opts.primary then Color3.fromHex(MenuTheme.Color.Amber) else button.BackgroundColor3
	button.TextColor3 = Color3.fromHex(if opts.primary then MenuTheme.Color.Ink else MenuTheme.Color.Text)

	if opts.disabled then
		button.Selectable = false
		stroke.Color = Color3.fromHex(MenuTheme.Color.Line)
		stroke.Transparency = 0.8
		button.BackgroundTransparency = 0.55
		button.TextTransparency = 0.5
	else
		stroke.Color = Color3.fromHex(accent)
		stroke.Transparency = if opts.primary then 0.05 else 0.55
	end

	-- Hover and focus share one stroke. Remember the resting look and only
	-- restore properties nobody else changed meanwhile, because the nav rail
	-- restyles its buttons on every rebuild.
	local restColor = stroke.Color
	local restTransparency = stroke.Transparency
	local restThickness = stroke.Thickness
	local restBackground = button.BackgroundColor3
	local hovered = false
	local focused = false
	local appliedBackground: Color3? = nil
	local appliedColor: Color3? = nil
	local appliedTransparency: number? = nil
	local appliedThickness: number? = nil

	local function rememberRest()
		if hovered or focused then
			return
		end
		restColor = stroke.Color
		restTransparency = stroke.Transparency
		restThickness = stroke.Thickness
		restBackground = button.BackgroundColor3
	end

	local function paint(background: Color3?, color: Color3, transparency: number, thickness: number)
		if background then
			button.BackgroundColor3 = background
			appliedBackground = background
		end
		stroke.Color = color
		stroke.Transparency = transparency
		stroke.Thickness = thickness
		appliedColor = color
		appliedTransparency = transparency
		appliedThickness = thickness
	end

	local function paintRest()
		if opts.disabled then
			return
		end
		if appliedBackground and button.BackgroundColor3 == appliedBackground then
			button.BackgroundColor3 = restBackground
		end
		if appliedColor and stroke.Color == appliedColor then
			stroke.Color = restColor
		end
		if appliedTransparency and stroke.Transparency == appliedTransparency then
			stroke.Transparency = restTransparency
		end
		if appliedThickness and stroke.Thickness == appliedThickness then
			stroke.Thickness = restThickness
		end
		appliedBackground = nil
		appliedColor = nil
		appliedTransparency = nil
		appliedThickness = nil
	end

	local function paintHover()
		paint(if opts.primary or opts.strokeOnlyHover then nil else Color3.fromHex(MenuTheme.Color.Line), Color3.fromHex(accent), 0, 1.5)
	end

	local function paintFocus()
		-- Ink keeps the ring visible on the amber primary fill; every other
		-- button rings in its own accent instead of a fixed amber.
		local focus = if opts.primary then MenuTheme.Color.Ink else accent
		paint(nil, Color3.fromHex(focus), 0, 2)
	end

	button.MouseEnter:Connect(function()
		if opts.disabled then
			return
		end
		rememberRest()
		hovered = true
		paintHover()
		if opts.onHover then
			opts.onHover()
		end
	end)
	button.MouseLeave:Connect(function()
		if opts.disabled then
			return
		end
		hovered = false
		if focused then
			paintFocus()
		else
			paintRest()
		end
	end)
	local function wantsFocusRing(): boolean
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			return true
		end
		local gui = button:FindFirstAncestorOfClass("ScreenGui")
		return gui ~= nil and gui:GetAttribute("VFFocusRing") == true
	end

	button.SelectionGained:Connect(function()
		if opts.disabled then
			return
		end
		rememberRest()
		focused = wantsFocusRing()
		if focused then
			paintFocus()
		end
	end)
	button.SelectionLost:Connect(function()
		if opts.disabled then
			return
		end
		focused = false
		if hovered then
			paintHover()
		else
			paintRest()
		end
	end)
	if not opts.disabled and opts.onActivate then
		Components.Bind(button, opts.onActivate)
	end
	button.Parent = parent
	if string.upper(opts.text) == "BACK" then
		Components.DecorateBack(button)
	end
	return button
end

export type PageHeaderOptions = {
	title: string,
	subtitle: string,
	titleSize: number,
	subtitleSize: number,
	backSize: number?,
	backWidth: number?,
	ruleWidth: number?,
	accent: string?,
	onBack: (() -> ())?,
	width: UDim2?,
	minHeight: number?,
	compact: boolean?,
	name: string?,
}

-- Shared page title block: uppercase display title, one-line subtitle, accent
-- rule and an optional BACK control. Every non-PLAY page uses this so titles,
-- spacing and the back action stay identical.
function Components.PageHeader(parent: Instance, opts: PageHeaderOptions): Frame
	local height = MenuTheme.HeaderHeight(opts.titleSize, opts.subtitleSize, opts.minHeight, opts.compact)
	local frame = Components.Frame(parent, {
		size = opts.width or UDim2.new(1, -10, 0, height),
		color = MenuTheme.Color.Panel,
		transparency = 1,
		name = opts.name or "Header",
	})
	local backSize = opts.backSize or opts.subtitleSize
	local backWidth = opts.backWidth or 86
	local textInset = if opts.onBack then -(backWidth + 16) else 0
	local titleHeight = opts.titleSize + 10
	Components.Label(frame, {
		text = string.upper(opts.title),
		size = UDim2.new(1, textInset, 0, titleHeight),
		position = UDim2.fromOffset(0, 0),
		color = MenuTheme.Color.Text,
		font = MenuTheme.Font.Display,
		textSize = opts.titleSize,
	})
	Components.Label(frame, {
		text = opts.subtitle,
		size = UDim2.new(1, textInset, 0, opts.subtitleSize + 8),
		position = UDim2.fromOffset(0, titleHeight),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Body,
		textSize = opts.subtitleSize,
	})
	local rule = Components.Frame(frame, {
		size = UDim2.fromOffset(math.min(46,opts.ruleWidth or 46), 2),
		position = UDim2.fromOffset(0, height - 2),
		color = opts.accent or MenuTheme.Color.Amber,
		name = "Rule",
	})
	rule.BackgroundTransparency = 0.1
	if opts.onBack then
		Components.Button(frame, {
			name = "Back",
			text = "BACK",
			size = UDim2.fromOffset(math.max(backWidth, 96), math.max(backSize + 20, 40)),
			position = UDim2.fromScale(1, 0),
			anchor = Vector2.new(1, 0),
			textSize = backSize,
			transparent = true,
			onActivate = opts.onBack,
		})
	end
	return frame
end

function Components.Bar(parent: Instance, width: number, height: number, color: string, track: string?): (Frame, Frame)
	local rail = Components.Frame(parent, {
		size = UDim2.fromOffset(width, height),
		color = track or MenuTheme.Color.Line,
		radius = height,
		name = "Bar",
	})
	rail.BackgroundTransparency = 0.25
	local fill = Components.Frame(rail, {
		size = UDim2.fromScale(0, 1),
		color = color,
		radius = height,
		name = "Fill",
	})
	return rail, fill
end

-- Section caption with an accent rule.
function Components.Section(parent: Instance, text: string, width: number, accent: string?): Frame
	local head = Components.Frame(parent, {
		size = UDim2.fromOffset(width, 26),
		color = MenuTheme.Color.Panel,
		transparency = 1,
		name = "Section_" .. text:gsub("%s+", "_"),
	})
	local rule = Components.Frame(head, {
		size = UDim2.fromOffset(3, 14),
		position = UDim2.fromOffset(0, 6),
		color = accent or MenuTheme.Color.Amber,
		name = "Rule",
	})
	rule.BackgroundTransparency = 0
	Components.Label(head, {
		text = string.upper(text),
		size = UDim2.new(1, -12, 1, 0),
		position = UDim2.fromOffset(12, 0),
		color = MenuTheme.Color.Muted,
		font = MenuTheme.Font.Heading,
		textSize = MenuTheme.FontSize.Caption,
	})
	return head
end

return Components
