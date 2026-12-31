-- DEV_ONLY. Execute on the canonical Studio client after the layout settles.
-- Read-only. No account names, label text, profile data, listeners or UI changes.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning(), "Requires isolated Studio Play client")
assert(game.PlaceId == 85291622942077 and game.GameId == 10787650062, "Wrong place")
local p = game:GetService("Players").LocalPlayer
local gui = p:FindFirstChildOfClass("PlayerGui")
assert(gui, "PlayerGui unavailable")
local menu = gui:FindFirstChild("VF_Menu")
local touch = gui:FindFirstChild("VF_TrainingControls")
local selected = game:GetService("GuiService").SelectedObject
local function visible(item)
	local child = item
	while child and child ~= gui do
		if (child:IsA("GuiObject") and not child.Visible) or (child:IsA("ScreenGui") and not child.Enabled) then
			return false
		end
		child = child.Parent
	end
	return child == gui
end
local function rect(item)
	local a, b = item.AbsolutePosition, item.AbsoluteSize
	return { math.round(a.X), math.round(a.Y), math.round(b.X), math.round(b.Y) }
end
local function overlap(a, b)
	local w = math.min(a[1] + a[3], b[1] + b[3]) - math.max(a[1], b[1])
	local h = math.min(a[2] + a[4], b[2] + b[4]) - math.max(a[2], b[2])
	if w > 1 and h > 1 then
		return { w, h }
	end
	return nil
end
local out = {
	viewport = tostring(workspace.CurrentCamera.ViewportSize),
	version = game.PlaceVersion,
	input = game:GetService("UserInputService").PreferredInput.Name,
	menu = menu and menu.Enabled or false,
	focusVisible = selected ~= nil and visible(selected),
	focus = "none",
	rects = {},
	small = {},
	clippedText = {},
	overlaps = {},
	objectives = 0,
}
local function key(item)
	if item.Name == "SliderTrack" then
		return item.Parent.Parent.Name .. "_Track"
	end
	return item.Name
end
local function measure(item)
	local name = key(item)
	local box = rect(item)
	out.rects[name] = box
	if item:IsA("GuiButton") and (box[3] < 44 or box[4] < 44) then
		table.insert(out.small, name)
	end
	if selected == item then
		out.focus = name
	end
end
if menu and menu.Enabled then
	local page = menu:FindFirstChild("SettingsPage", true)
	local content = menu:FindFirstChild("Content", true)
	if content then
		out.rects.Content = rect(content)
	end
	if page then
		for _, item in page:GetDescendants() do
			if not visible(item) then
				continue
			end
			if item:IsA("GuiButton") then
				measure(item)
			end
			if (item:IsA("TextLabel") or item:IsA("TextButton")) and item.Text ~= "" and not item.TextFits then
				local row = item:FindFirstAncestorWhichIsA("Frame")
				table.insert(out.clippedText, (if row then row.Name else "Page") .. "/" .. key(item))
			end
		end
		local list = page:FindFirstChild("SettingsRows")
		if list then
			out.scroll = { list.CanvasPosition.Y, list.AbsoluteWindowSize.Y, list.AbsoluteCanvasSize.Y }
			if selected and selected:IsDescendantOf(list) then
				local y = selected.AbsolutePosition.Y - list.AbsolutePosition.Y
				out.focusInList = y >= -1 and y + selected.AbsoluteSize.Y <= list.AbsoluteWindowSize.Y + 1
			end
		end
	else
		local targets = {}
		for _, name in
			{
				"Nav_play",
				"Nav_loadout",
				"Nav_operators",
				"Nav_challenges",
				"Nav_store",
				"Nav_settings",
				"LobbyChallenges",
				"FriendsInvite",
				"OpenPlaylist",
				"Btn_DEPLOY",
				"TopRightSocial",
			}
		do
			local item = menu:FindFirstChild(name, true)
			if item and visible(item) then
				measure(item)
				if item:IsA("GuiButton") then
					table.insert(targets, name)
				end
			end
		end
		for _, item in menu:GetDescendants() do
			if item.Name == "LobbyObjective" and visible(item) then
				out.objectives += 1
			end
		end
		for i, a in targets do
			for j = i + 1, #targets do
				local b = targets[j]
				out.overlaps[a .. "/" .. b] = overlap(out.rects[a], out.rects[b])
			end
		end
	end
end
if touch and touch.Enabled then
	for _, name in { "View", "FOCUS", "Reload", "Shoulder", "MENU", "Prone" } do
		local item = touch:FindFirstChild(name)
		if item and visible(item) then
			measure(item)
		end
	end
	if out.rects.View and out.rects.FOCUS then
		out.overlaps.ViewFocus = overlap(out.rects.View, out.rects.FOCUS)
	end
end
local vitals = gui:FindFirstChild("Vitals", true)
if vitals and visible(vitals) then
	for _, name in { "HP", "HealthBar" } do
		local part = vitals:FindFirstChild(name)
		if part then
			measure(part)
		end
	end
end
return game:GetService("HttpService"):JSONEncode(out)
