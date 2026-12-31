-- Offline callback regression. No DataModel, rendering, physical input or remote writes.
-- Supply the directory containing MenuApp and Screens. Run from the canonical root.
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local rb = require("@lune/roblox")
local dir = require("@lune/process").args[1] or "src/client/menu"
local theme = require("../../../src/shared/Config/MenuTheme")
local schema = require("../../../src/shared/ProfileSchema")
local menuState = require("../../../src/shared/MenuState")
local effects = require("../../../src/shared/EffectLevels")
local function source(name)
	local s = fs.readFile(dir .. "/" .. name .. ".luau"):gsub("\r", "")
	load(s)
	return s
end
local screens, app = source("Screens"), source("MenuApp")
local function block(s, first, last)
	local start = assert(s:find(first, 1, true), first)
	local stop = assert(s:find(last, start + #first, true), last)
	return s:sub(start, stop - 1)
end
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
		end,
	}
end
local function node(kind)
	local n = {
		kind = kind,
		Visible = true,
		Selectable = true,
		children = {},
		Activated = signal(),
		SelectionGained = signal(),
		MouseEnter = signal(),
		AbsolutePosition = rb.Vector2.zero,
		AbsoluteWindowSize = rb.Vector2.new(300, 150),
		CanvasPosition = rb.Vector2.zero,
	}
	function n:IsA(class)
		return self.kind == class or (class == "GuiButton" and self.kind == "TextButton")
	end
	function n:FindFirstChild(name, recursive)
		for _, c in self.children do
			if c.Name == name then
				return c
			end
			if recursive then
				local child = c:FindFirstChild(name, true)
				if child then
					return child
				end
			end
		end
		return nil
	end
	function n:FindFirstChildOfClass()
		return nil
	end
	function n:FindFirstAncestorOfClass(class)
		local p = self.Parent
		while p and not p:IsA(class) do
			p = p.Parent
		end
		return p
	end
	function n:IsDescendantOf(parent)
		return self.Parent ~= nil and (self.Parent == parent or self.Parent:IsDescendantOf(parent))
	end
	return setmetatable(n, {
		__newindex = function(self, k, v)
			if k == "Parent" and v then
				table.insert(v.children, self)
			end
			rawset(self, k, v)
		end,
	})
end
local function factory(kind)
	return function(parent, options)
		local c = node(kind)
		c.Parent, c.Name, c.Text = parent, options.name, options.text
		c.Size, c.Position, c.activate = options.size, options.position, options.onActivate
		return c
	end
end
local components = { Button = factory("TextButton"), Label = factory("TextLabel"), Frame = factory("Frame") }
function components.Bar(parent)
	local rail = components.Frame(parent, {})
	return rail, components.Frame(rail, {})
end
local function run(width, height, mode)
	local gui = node("ScreenGui")
	gui.Enabled = true
	local keyboard = mode == "KeyboardAndMouse"
	local focusRing = false
	function gui:GetAttribute()
		return focusRing
	end
	function gui:SetAttribute(_, value)
		focusRing = value
	end
	local content = components.Frame(gui, {})
	local nav = components.Frame(gui, {})
	local buttons = {}
	for _, id in { "play", "settings", "challenges" } do
		buttons[id] = components.Button(nav, { name = "Nav_" .. id })
	end
	local input = { PreferredInput = rb.Enum.PreferredInput[mode], InputBegan = signal() }
	function input:GetFocusedTextBox()
		return nil
	end
	local function key(code, processed)
		input.InputBegan.fire({
			UserInputType = if keyboard then rb.Enum.UserInputType.Keyboard else rb.Enum.UserInputType.Gamepad1,
			KeyCode = rb.Enum.KeyCode[code],
		}, processed)
	end
	local service = {}
	local values = table.clone(schema.DefaultSettings)
	local state = menuState.New()
	local deferred, actions, saves = {}, {}, {}
	local ctx = {
		layout = theme.Layout(width, height, nil),
		actions = actions,
		setting = function(id)
			return values[id]
		end,
		textScale = function()
			return values.VFTextScale
		end,
		bindings = function()
			return { Aim = "MouseButton2", View = "V" }
		end,
		gamepadBinding = function()
			return nil
		end,
	}
	local function find(name)
		return assert(content:FindFirstChild(name, true), name)
	end
	local env = table.clone(rb)
	local function silent() end
	local build
	local function rebuild()
		if content.children[1] then
			content.children[1].Parent = nil
		end
		content.children = {}
		nav.Visible = state.destination ~= "settings"
		service.SelectedObject = nil
		if not nav.Visible then
			build(ctx, content, rebuild)
		end
	end
	local function flush()
		for _, fn in deferred do
			fn()
		end
		table.clear(deferred)
	end
	local overrides = {
		MenuTheme = theme,
		MenuState = menuState,
		state = state,
		ProfileSchema = schema,
		DEFAULTS = schema.DefaultSettings,
		EffectLevels = effects,
		Components = components,
		player = {
			GetAttribute = function(_, id)
				return values[id]
			end,
			SetAttribute = function(_, id, value)
				values[id] = value
			end,
		},
		send = function(action, data)
			assert(action == "SaveSetting" and schema.Setting(data.id, data.value) ~= nil, "invalid save")
			table.insert(saves, data.id)
		end,
		say = silent,
		sound = silent,
		menuOpen = true,
		root = { Interactable = true },
		gui = gui,
		navButtons = buttons,
		navOrder = menuState.VisibleTabs(0),
		content = content,
		rebuild = rebuild,
		UserInputService = input,
		GuiService = service,
		Screens = {},
		task = {
			defer = function(fn)
				table.insert(deferred, fn)
			end,
		},
		Instance = { new = node },
		scroll = function(parent)
			return components.Frame(parent, {})
		end,
		game = {
			GetService = function(_, name)
				return if name == "GuiService" then service else input
			end,
		},
	}
	for k, v in overrides do
		env[k] = v
	end
	local code = block(screens, "local function fs(", "local function px(")
		.. block(screens, "type Row = {\n\tid: string,", "export type Screen =")
		.. block(app, "local function persistSetting(", "local closeMenu:")
		.. "local handlers = { "
		.. block(app, "resetSettings = function(", "toast = say,")
		.. "}\n"
		.. "local navigate\n"
		.. block(app, "local function focusDestination(", "local function selectOperator(")
		.. block(app, "local function moveFocus(", "-- Keep the character frozen")
		.. "return settingsScreen, setSetting, handlers.resetSettings, navigate, goBack"
	local navigate, back
	build, actions.setting, actions.resetSettings, navigate, back = load(code, { environment = env })()
	actions.back = back
	menuState.Select(state, "challenges")
	if keyboard then
		key("Six", false)
	else
		navigate("settings")
	end
	flush()
	local function focus()
		return if service.SelectedObject then service.SelectedObject.Name else "none"
	end
	local entry = focus()
	local function click(name)
		find(name).activate()
		flush()
	end
	local function tap(id, ratio)
		local track = assert(find("Setting_" .. id):FindFirstChild("SliderTrack", true), id)
		local w = track.Size.X.Offset
		track.AbsoluteSize = rb.Vector2.new(w, track.Size.Y.Offset)
		track.AbsolutePosition = rb.Vector2.new(210, 15)
		local pointer = if mode == "Touch" then rb.Enum.UserInputType.Touch else rb.Enum.UserInputType.MouseButton1
		track.Activated.fire({ UserInputType = pointer, Position = rb.Vector3.new(210 + w * ratio, 28, 0) })
		flush()
		return w
	end
	local trackWidth = tap("VFFieldView", 0)
	assert(values.VFFieldView == 65, "FOV minimum")
	tap("VFFieldView", 1)
	assert(values.VFFieldView == 90, "FOV maximum")
	click("Setting_VFFieldView_Prev")
	assert(values.VFFieldView == 85, "FOV step")
	click("SettingsTab_AUDIO")
	tap("VFVolumeMusic", 0.21)
	assert(values.VFVolumeMusic == 20, "music quantization")
	local count = #saves
	click("SettingsReset")
	assert(values.VFVolumeMusic == 70 and values.VFFieldView == 85 and #saves == count + 1, "tab-only reset")
	click("SettingsTab_HUD")
	click("Setting_VFTextScale_Next")
	click("Setting_VFTextScale_Next")
	assert(values.VFTextScale == 130, "repeated adjustments")
	local restored = focus()
	click("SettingsTab_CONTROLS")
	local tab, guide = find("SettingsTab_CONTROLS"), find("Binding_Keyboard_Aim")
	assert(not find("SettingsReset").Selectable and not find("SettingsReset").Visible, "hidden reset")
	assert(tab.NextSelectionDown == guide and guide.NextSelectionUp == tab, "guide entry")
	local last = find("Binding_Controller_Look")
	assert(
		last.NextSelectionDown == find("SettingsBack") and find("SettingsBack").NextSelectionUp == last,
		"guide exit"
	)
	if mode == "Touch" then
		click("SettingsBack")
	else
		local codeName = if keyboard then "Backspace" else "ButtonB"
		key(codeName, true)
		assert(state.destination == "settings", "consumed Back")
		key(codeName, false)
		flush()
	end
	assert(state.destination == "challenges", "Back history")
	local final = focus()
	print(width, height, mode, "track", trackWidth, "entry", entry, "adjust", restored, "back", final)
	local touch = mode == "Touch"
	local ok = entry == (if touch then "none" else "SettingsTab_CAMERA")
		and restored == (if touch then "none" else "Setting_VFTextScale_Next")
		and final == (if touch then "none" else "Nav_challenges")
	return ok and trackWidth >= 44
end
local failed = 0
for _, size in { { 320, 240 }, { 568, 320 }, { 640, 320 }, { 677, 338 }, { 844, 390 }, { 1251, 484 }, { 1920, 1080 } } do
	for _, mode in { "KeyboardAndMouse", "Gamepad", "Touch" } do
		if not run(size[1], size[2], mode) then
			failed += 1
		end
	end
end
assert(failed == 0, tostring(failed) .. " settings cases failed")
print("21 settings callback cases passed")
