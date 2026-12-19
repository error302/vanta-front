--!strict
-- MENU-01 shared UI primitives built from MenuTheme tokens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
	name: string?,
	onActivate: (() -> ())?,
	onHover: (() -> ())?,
}

function Components.Hex(hex: string): Color3
	return Color3.fromHex(hex)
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
	label.Font = (Enum.Font :: any)[opts.font or MenuTheme.Font.Body]
	label.TextSize = opts.textSize or MenuTheme.FontSize.Body
	label.TextColor3 = Color3.fromHex(opts.color or MenuTheme.Color.Text)
	label.TextXAlignment = opts.align or Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextWrapped = opts.wrap == true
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
	button.Font = (Enum.Font :: any)[MenuTheme.Font.Heading]
	button.TextSize = opts.textSize or MenuTheme.FontSize.Button
	button.TextColor3 = Color3.fromHex(if opts.primary then MenuTheme.Color.Amber else MenuTheme.Color.Text)
	button.TextXAlignment = if opts.left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	button.Selectable = true
	button.Active = not opts.disabled
	button.AutoLocalize = false
	-- Empty focus template: focus feedback comes from the accent stroke.
	local selection = Instance.new("Frame")
	selection.BackgroundTransparency = 1
	selection.BorderSizePixel = 0
	selection.Size = UDim2.fromScale(1, 1)
	button.SelectionImageObject = selection
	if opts.left then
		Components.Padding(button, 14, 0, 8, 0)
	end
	Components.Corner(button, MenuTheme.Radius.Button)
	local stroke = Components.Stroke(button, accent, if opts.primary then 0.15 else 0.55, 1)
	button.BackgroundColor3 = if opts.primary then Color3.fromHex(MenuTheme.Color.Amber) else button.BackgroundColor3
	button.TextColor3 = Color3.fromHex(if opts.primary then MenuTheme.Color.Ink else MenuTheme.Color.Text)
	local function restore()
		if opts.disabled then
			stroke.Color = Color3.fromHex(MenuTheme.Color.Line)
			stroke.Transparency = 0.8
			button.BackgroundTransparency = 0.55
			button.TextTransparency = 0.5
			return
		end
		stroke.Color = Color3.fromHex(accent)
		stroke.Transparency = if opts.primary then 0.05 else 0.55
		stroke.Thickness = 1
		button.TextTransparency = 0
	end
	restore()
	if opts.disabled then
		button.Selectable = false
	end
	button.MouseEnter:Connect(function()
		if opts.disabled then
			return
		end
		stroke.Color = Color3.fromHex(accent)
		stroke.Transparency = 0
		stroke.Thickness = 1.5
		if not opts.primary then
			button.BackgroundColor3 = Color3.fromHex(MenuTheme.Color.Line)
		end
		if opts.onHover then
			opts.onHover()
		end
	end)
	button.MouseLeave:Connect(restore)
	button.SelectionGained:Connect(function()
		if opts.disabled then
			return
		end
		stroke.Color = Color3.fromHex(MenuTheme.Color.Amber)
		stroke.Transparency = 0
		stroke.Thickness = 2
	end)
	button.SelectionLost:Connect(restore)
	if not opts.disabled and opts.onActivate then
		Components.Bind(button, opts.onActivate)
	end
	button.Parent = parent
	return button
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
