-- Offline audit: real FriendsPanel + PartyRoster under Lune mocks.
-- No Roblox runtime, voice, network or invite delivery is exercised.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local Theme = require("../src/shared/Config/MenuTheme")

local panelPath = "src/client/menu/FriendsPanel.luau"

local passed, failures = 0, {}
local function check(cond, name)
	if cond then
		passed += 1
	else
		table.insert(failures, name)
		print("FAIL " .. name)
	end
end
local function eq(actual, expected, name)
	check(actual == expected, name .. " (got " .. tostring(actual) .. ", want " .. tostring(expected) .. ")")
end

local Enum = {
	TextTruncate = { AtEnd = "TextTruncate.AtEnd" },
	AutomaticSize = { Y = "AutomaticSize.Y" },
	ScrollingDirection = { Y = "ScrollingDirection.Y" },
}
local UDim2 = {
	fromOffset = function(x, y)
		return { X = { Scale = 0, Offset = x }, Y = { Scale = 0, Offset = y } }
	end,
	new = function(xs, xo, ys, yo)
		return { X = { Scale = xs, Offset = xo }, Y = { Scale = ys, Offset = yo } }
	end,
}
local Vector2 = {
	new = function(x, y)
		return { X = x, Y = y }
	end,
}
local Color3 = {
	fromHex = function(h)
		return { Hex = h }
	end,
}

local function instance(class)
	local o = {
		ClassName = class,
		Name = class,
		children = {},
		Destroyed = false,
		Visible = true,
		Text = "",
		TextSize = 0,
		LayoutOrder = 0,
	}
	function o:IsA(c)
		return c == class
	end
	function o:FindFirstChild(name, recursive)
		for _, child in self.children do
			if child.Name == name then
				return child
			elseif recursive then
				local found = child:FindFirstChild(name, true)
				if found then
					return found
				end
			end
		end
		return nil
	end
	function o:IsDescendantOf(root)
		local p = self.Parent
		while p do
			if p == root then
				return true
			end
			p = p.Parent
		end
		return false
	end
	function o:Destroy()
		self.Destroyed = true
		for _, child in table.clone(self.children) do
			child:Destroy()
		end
		self.children = {}
		self.Parent = nil
	end
	setmetatable(o, {
		__index = function(self, k)
			if k == "Parent" then
				return rawget(self, "_parent")
			end
			return nil
		end,
		__newindex = function(self, k, v)
			if k ~= "Parent" then
				return rawset(self, k, v)
			end
			local old = rawget(self, "_parent")
			if old and old.children then
				local i = table.find(old.children, self)
				if i then
					table.remove(old.children, i)
				end
			end
			rawset(self, "_parent", v)
			if v and v.children and not table.find(v.children, self) then
				table.insert(v.children, self)
			end
		end,
	})
	return o
end
local function attach(parent, o)
	o.Parent = parent
	return o
end
local function collect(root, name, out)
	for _, child in root.children do
		if child.Name == name then
			table.insert(out, child)
		end
		collect(child, name, out)
	end
	return out
end

local Components = {}
function Components.Frame(parent, o)
	local i = instance("Frame")
	i.Name, i.Size, i.Position = o.name, o.size, o.position
	return attach(parent, i)
end
function Components.Label(parent, o)
	local i = instance("Label")
	i.Name, i.Size, i.Position = o.name, o.size, o.position
	i.Text, i.TextSize, i.LayoutOrder = o.text or "", o.textSize, o.layoutOrder or 0
	i.Visible = o.visible ~= false
	return attach(parent, i)
end
function Components.Button(parent, o)
	local i = instance("Button")
	i.Name, i.Size, i.Position, i.Text, i.TextSize = o.name, o.size, o.position, o.text, o.textSize
	i.Activate = function()
		if not i.Destroyed and o.onActivate then
			o.onActivate()
		end
	end
	return attach(parent, i)
end
function Components.Stroke(parent)
	return attach(parent, instance("Stroke"))
end
function Components.List(parent, padding)
	parent.Padding = padding
end
function Components.Padding() end

local function node(children)
	children.WaitForChild = function(self, k)
		return assert(self[k], k)
	end
	children.FindFirstChild = function(self, k)
		return self[k]
	end
	return children
end

local calls, voiceMode, friendsMode, friendsReply, inviteMode, promptFails, queue =
	nil, "false", "ok", nil, "false", false, {}
local function reset()
	calls = { canSend = {}, prompt = {}, toast = {}, voice = {} }
	voiceMode, friendsMode, friendsReply, inviteMode, promptFails = "false", "ok", nil, "false", false
	queue = {}
end
local services = {}
services.Players = {
	LocalPlayer = nil,
	GetPlayerByUserId = function()
		return nil
	end,
}
services.VoiceChatService = {
	IsVoiceEnabledForUserIdAsync = function(_, id)
		table.insert(calls.voice or {}, id)
		if voiceMode == "throw" then
			error("voice unavailable")
		end
		return voiceMode == "true"
	end,
}
services.SocialService = {
	CanSendGameInviteAsync = function(_, _, userId)
		table.insert(calls.canSend, if userId then userId else "native")
		if inviteMode == "throw" then
			error("denied")
		end
		return inviteMode == "true"
	end,
	PromptGameInvite = function(_, _, options)
		table.insert(calls.prompt, if options and options.InviteUser then options.InviteUser else "native")
		if promptFails then
			error("prompt failed")
		end
	end,
}
services.GuiService = { SelectedObject = nil }
services.RunService = {
	IsStudio = function()
		return false
	end,
}
local shared = node({ Config = node({ MenuTheme = Theme }) })
local remote = {
	IsA = function(_, c)
		return c == "RemoteFunction"
	end,
	InvokeServer = function()
		return friendsReply
	end,
}
services.ReplicatedStorage = node({ shared = shared })
services.ReplicatedStorage.FindFirstChild = function(self, k)
	if k == "VF_LobbyPartyRoster" then
		return remote
	end
	return self[k]
end

local task = {
	spawn = function(fn)
		table.insert(queue, fn)
	end,
}
local game = {
	GetService = function(_, k)
		return assert(services[k], k)
	end,
}

local player = { UserId = 500, DisplayName = "Owner", attrs = {} }
function player:GetAttribute(k)
	return self.attrs[k]
end
function player:GetFriendsOnlineAsync()
	if friendsMode == "throw" then
		error("presence failed")
	end
	if friendsMode == "false" then
		return false
	end
	return friendsReply or {}
end
function player:IsDescendantOf()
	return false
end
services.Players.LocalPlayer = player

local function runQueued(n)
	local count = math.min(n or #queue, #queue)
	for _ = 1, count do
		local fn = table.remove(queue, 1)
		fn()
	end
end
local function toast(text)
	table.insert(calls.toast, text)
end
local squad = { player, {
	UserId = 501,
	DisplayName = "Ally",
	IsDescendantOf = function()
		return false
	end,
} }

local FriendsPanel = luau.load(
	"return function(game, require, script, task, Instance, Enum, UDim2, Vector2, Color3)\n"
		.. fs.readFile(panelPath)
		.. "\nend"
)()(
	game,
	function(m)
		return m
	end,
	{ Parent = { Components = Components } },
	task,
	{
		new = function(k)
			return instance(k)
		end,
	},
	Enum,
	UDim2,
	Vector2,
	Color3
)
local PartyRoster = luau.load(
	"return function(game, require, script)\n" .. fs.readFile("src/client/menu/PartyRoster.luau") .. "\nend"
)()(game, function(m)
	return m
end, {})

local function open(opts)
	reset()
	player.attrs.VFTextScale = opts.scale
	local host = instance("Frame")
	local trigger = attach(instance("Button"), instance("Frame"))
	attach(instance("Frame"), trigger)
	services.GuiService.SelectedObject = if opts.focus then trigger else nil
	FriendsPanel.Open(
		host,
		trigger,
		opts.width,
		toast,
		12,
		8,
		opts.maxHeight,
		opts.squad or squad,
		opts.partyKnown ~= false
	)
	local panel = assert(host:FindFirstChild("FriendsPanel"), "panel opened")
	return {
		host = host,
		panel = panel,
		trigger = trigger,
		labels = collect(panel, "Label", {}),
		rows = function()
			return collect(panel, "OnlineFriend", {})
		end,
	}
end
local function pixelY(udim, parent)
	return math.round(udim.Y.Scale * parent + udim.Y.Offset)
end
local function label(ctx, name)
	return ctx.panel:FindFirstChild(name, true)
end
local online = function()
	return {
		{ IsOnline = true, VisitorId = 9001, DisplayName = "Ada" },
		{ IsOnline = true, VisitorId = 9002, DisplayName = "", UserName = "bo" },
		{ IsOnline = false, VisitorId = 9003, DisplayName = "Off" },
		{ IsOnline = true, VisitorId = "x", DisplayName = "Bad" },
		{ IsOnline = true, VisitorId = 9001, DisplayName = "Ada2" },
		{ IsOnline = true, VisitorId = 9004, DisplayName = "" },
	}
end

-- 1. Load: placeholder copy, private party, no automatic invite send.
local ctx = open({ width = 320, maxHeight = 300, focus = true, scale = 100 })
eq(label(ctx, "FriendsHeading").Text, "SOCIAL", "heading")
eq(label(ctx, "FriendsStatus").Text, "Checking online friends...", "status placeholder")
eq(label(ctx, "AccountVoice").Text, "Checking voice...", "voice placeholder")
eq(label(ctx, "PartyHeading").Text, "PARTY", "party heading")
eq(#ctx.rows(), 0, "no friend rows before response")
eq(#calls.canSend + #calls.prompt, 0, "no invite call on load")
eq(#calls.toast, 0, "no toast on load")
eq(services.GuiService.SelectedObject.Name, "CloseFriends", "controller focus moves into drawer")
eq(ctx.panel:FindFirstChild("OnlineFriends").ScrollingDirection, "ScrollingDirection.Y", "vertical scrolling")
eq(ctx.panel:FindFirstChild("OnlineFriends").AutomaticCanvasSize, "AutomaticSize.Y", "canvas grows")
local h0 = ctx.panel.Size.Y.Offset
eq(pixelY(ctx.panel:FindFirstChild("OnlineFriends").Size, h0), h0 - 93, "list keeps a reachable height")
eq(pixelY(ctx.panel:FindFirstChild("NativeInvite").Position, h0), h0 - 34, "invite action stays inside panel")
check(pixelY(ctx.panel:FindFirstChild("NativeInvite").Position, h0) + 30 <= h0, "invite button reachable")
friendsReply = online()
runQueued(2)
eq(label(ctx, "AccountVoice").Text, "Account voice unavailable", "false voice is account-scoped")
eq(#ctx.rows(), 2, "only valid online ids, deduplicated")
eq(label(ctx, "FriendsStatus").Text, "2 online shown", "online count text")
check(
	label(ctx, "AccountVoice").Text:find("mic") == nil and label(ctx, "AccountVoice").Text:find("Ally") == nil,
	"voice copy names no other player"
)
label(ctx, "CloseFriends").Activate()
eq(services.GuiService.SelectedObject, ctx.trigger, "focus returns to trigger on dismiss")
check(ctx.panel.Destroyed, "dismiss destroys panel")

-- 2. Slow, rejected and false presence responses stay private and non-committal.
ctx = open({ width = 320, maxHeight = 300, scale = 100 })
friendsMode = "throw"
runQueued(2)
eq(label(ctx, "FriendsStatus").Text, "Online status unavailable.", "rejected presence")
eq(#ctx.rows(), 0, "rejected presence invents no friends")
ctx = open({ width = 320, maxHeight = 300, scale = 100 })
friendsMode = "false"
runQueued(2)
eq(label(ctx, "FriendsStatus").Text, "Online status unavailable.", "false presence treated as unknown")
local retry = open({ width = 320, maxHeight = 300, scale = 100 })
friendsMode = "ok"
friendsReply = online()
runQueued(2)
eq(#retry.rows(), 2, "fresh drawer renders recovered presence")
eq(#ctx.rows(), 0, "failed drawer invents no friends")

-- 3. Voice wording for unavailable and enabled accounts.
ctx = open({ width = 320, maxHeight = 300, scale = 100 })
voiceMode = "throw"
runQueued(1)
eq(label(ctx, "AccountVoice").Text, "Voice status unavailable", "voice rejection copy")
ctx = open({ width = 320, maxHeight = 300, scale = 100 })
voiceMode = "true"
runQueued(1)
eq(label(ctx, "AccountVoice").Text, "Account voice enabled", "voice enabled copy")
check(#calls.voice == 1 and calls.voice[1] == player.UserId, "voice probe targets only the local account")

-- 4. Explicit invite: denied stays denied, allowed opens native prompt only.
ctx = open({ width = 320, maxHeight = 300, scale = 100 })
friendsReply = online()
runQueued(2)
local inviteButton = ctx.rows()[1]:FindFirstChild("InviteOnlineFriend")
inviteButton.Activate()
inviteButton.Activate()
runQueued(1)
eq(#calls.canSend, 1, "one explicit availability check; busy blocks repeats")
eq(#calls.prompt, 0, "denied invite never prompts")
eq(label(ctx, "FriendsStatus").Text, "Invites unavailable in this session.", "denied copy")
check(not ctx.panel.Destroyed, "panel survives denial")
ctx = open({ width = 320, maxHeight = 300, scale = 100 })
friendsReply = online()
inviteMode = "true"
runQueued(2)
ctx.rows()[1]:FindFirstChild("InviteOnlineFriend").Activate()
runQueued(1)
eq(#calls.prompt, 1, "allowed invite opens native prompt once")
eq(calls.prompt[1], 9001, "invite targets the chosen friend only")
check(ctx.panel.Destroyed, "native prompt dismisses the drawer")
eq(#calls.toast, 0, "no success claim outside Studio")

-- 5. Stale dismissed responses cannot touch a reopened drawer.
reset()
local hostA = instance("Frame")
local triggerA = instance("Button")
FriendsPanel.Open(hostA, triggerA, 320, toast, 12, 8, 300, squad, true)
local panelA = hostA:FindFirstChild("FriendsPanel")
local aTasks = #queue
panelA:Destroy()
local hostB = instance("Frame")
local triggerB = instance("Button")
FriendsPanel.Open(hostB, triggerB, 320, toast, 12, 8, 300, squad, true)
local panelB = hostB:FindFirstChild("FriendsPanel")
friendsReply = online()
runQueued(aTasks)
eq(#collect(panelB, "OnlineFriend", {}), 0, "stale response adds no rows to reopened drawer")
eq(panelB:FindFirstChild("FriendsStatus", true).Text, "Checking online friends...", "reopened status untouched")
check(panelA.Destroyed and not panelB.Destroyed, "old panel stays dead")
queue = {}

-- 6. PartyRoster private state across slow, rejected and false responses.
local roster = PartyRoster.new(player)
eq(roster.get().status, "checking", "roster starts checking")
eq(#roster.get().members, 1, "roster invents no members")
friendsReply = "party"
check(roster.refresh(), "party change reported")
eq(roster.get().status, "unavailable", "malformed roster unavailable")
friendsReply = { status = "party", members = { 501, 501, "x", 0, player.UserId } }
check(roster.refresh(), "valid party change reported")
eq(#roster.get().members, 1, "unreachable ids are not invented")
friendsReply = { status = "party", members = { 501 } }
services.Players.GetPlayerByUserId = function(_, id)
	return if id == 501 then squad[2] else nil
end
roster.refresh()
eq(#roster.get().members, 2, "only resolvable party members shown")
eq(roster.get().status, "party", "party status private to owner")
check(not roster.refresh(), "unchanged roster is not rebuilt")

-- 7. Viewports and text scale: typography and rows must honour VFTextScale.
local function scaled(base, scale)
	return math.max(base, math.round(base * scale / 100))
end
for _, vp in { { 320, 596 }, { 807, 429 }, { 1251, 484 } } do
	for _, scale in { 100, 130 } do
		local maxH = math.max(132, math.min(340, vp[2] - 120))
		local c = open({ width = 230, maxHeight = maxH, scale = scale })
		local tag = string.format("%dx%d@%d", vp[1], vp[2], scale)
		eq(label(c, "FriendsHeading").TextSize, Theme.TextSize(16, 1, scale), tag .. " heading text")
		eq(label(c, "AccountVoice").TextSize, Theme.TextSize(12, 1, scale), tag .. " voice text")
		eq(label(c, "PartyMember").TextSize, Theme.TextSize(12, 1, scale), tag .. " party member text")
		eq(label(c, "PartyMember").Size.Y.Offset, scaled(19, scale), tag .. " party row height")
		eq(label(c, "AccountVoice").Size.Y.Offset, scaled(18, scale), tag .. " voice row height")
		local list = label(c, "OnlineFriends")
		local status = label(c, "FriendsStatus")
		local close = label(c, "CloseFriends")
		local footer = label(c, "NativeInvite")
		check(close.Position.Y.Offset + close.Size.Y.Offset <= status.Position.Y.Offset, tag .. " back clear of status")
		check(status.Position.Y.Offset + status.Size.Y.Offset <= list.Position.Y.Offset, tag .. " status clear of list")
		check(
			c.panel.Size.Y.Offset <= maxH and pixelY(list.Size, c.panel.Size.Y.Offset) >= scaled(36, scale),
			tag .. " scroll area fits a row"
		)
		friendsReply = online()
		runQueued(2)
		local rows = c.rows()
		eq(#rows, 2, tag .. " online rows rendered")
		eq(rows[1].Size.Y.Offset, scaled(36, scale), tag .. " friend row height")
		eq(rows[1]:FindFirstChild("FriendName").TextSize, Theme.TextSize(13, 1, scale), tag .. " friend name text")
		local height = c.panel.Size.Y.Offset
		check(
			list.Position.Y.Offset + pixelY(list.Size, height) <= pixelY(footer.Position, height),
			tag .. " list ends above invite"
		)
		check(pixelY(footer.Position, height) + footer.Size.Y.Offset <= height, tag .. " invite fits")
		local button = rows[1]:FindFirstChild("InviteOnlineFriend")
		check(
			button.Position.Y.Offset + pixelY(button.Size, rows[1].Size.Y.Offset) <= rows[1].Size.Y.Offset,
			tag .. " friend action fits"
		)
		check(c.panel.Size.Y.Offset <= maxH, tag .. " panel clamped to available height")
	end
end

print(string.format("friends36: %d checks, %d failed (source %s)", passed + #failures, #failures, panelPath))
if #failures > 0 then
	process.exit(1)
end
