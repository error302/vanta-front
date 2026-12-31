-- Exercise the shipped callbacks and directional links without simulating a Roblox renderer.
local rb = require("@lune/roblox")
local load = require("@lune/luau").load
local fs = require("@lune/fs")
local modes = require("../src/shared/GameModeConfig")
local theme = require("../src/shared/Config/MenuTheme")
local function attributes(data)
	function data:GetAttribute(key)
		return self[key]
	end
	return data
end
local user = attributes({ DisplayName = "One", VFQuickModes = 7, VFQueue = "queued" })
local peer = attributes({ DisplayName = "Two" })
local store = attributes({ shared = { GameModeConfig = modes, Config = { MenuTheme = theme } } })
local buttons, labels, crests = {}, {}, {}
local function frame(_, options)
	return { Position = options.position, Size = options.size }
end
local components = {
	Frame = frame,
	Button = function(parent, options)
		local button = frame(parent, options)
		button.click = options.onActivate
		buttons[options.name] = button
		return button
	end,
	Label = function(parent, options)
		local view = frame(parent, options)
		table.insert(labels, view)
		return view
	end,
	Stroke = function() end,
	Face = function() end,
}
local quick = load(fs.readFile("src/client/menu/QuickPlay.luau"), {
	injectGlobals = true,
	environment = {
		game = {
			GetService = function(_, key)
				return if key == "Players" then { LocalPlayer = user } else store
			end,
		},
		script = {
			Parent = {
				Components = components,
				Parent = {
					ModeEmblem = function(_, id)
						table.insert(crests, id)
						return {}
					end,
				},
			},
		},
		require = function(value)
			return value
		end,
		Color3 = rb.Color3,
		UDim = rb.UDim,
		UDim2 = rb.UDim2,
		Enum = rb.Enum,
	},
})()
for _, viewport in { { 542, 374 }, { 677, 338 }, { 1024, 768 }, { 1920, 1080 } } do
	local request, choice, votes
	table.clear(buttons)
	table.clear(crests)
	table.clear(labels)
	local ctx = {
		layout = { height = viewport[2] },
		party = function()
			return { members = { user, peer } }
		end,
		actions = {
			queue = function(action, mask)
				request, choice = action, mask
			end,
			vote = function(id, map)
				votes = { id, map }
			end,
		},
	}
	local width = math.clamp(math.floor(viewport[1] * 0.375), 186, 480)
	local plan = quick.Layout(width, viewport[2] - 96, theme.TextScale.Default)
	assert(plan.scale == 1 and quick.Layout(width, 900, 130).scale == 1.3, "menu percentage to text multiplier")
	assert(plan.window >= 44 and plan.row >= 44 and plan.footer >= 44, "reachable touch controls")
	quick.Mount({}, ctx, width, {}, plan)
	local first, find, clear, all = buttons.Filter_TDM, buttons.FindMatch, buttons.ClearModes, buttons.AllModes
	assert(
		#crests == 6 and find.NextSelectionUp == buttons["Filter_FREE FOR ALL"] and first.NextSelectionUp == clear,
		"initial focus links"
	)
	find.click()
	assert(request == "queue" and choice == 7, "saved three-mode filter")
	clear.click()
	find.click()
	assert(
		request == "filter" and choice == 0 and not find.Selectable and not find.Interactable,
		"empty filter blocked"
	)
	assert(
		first.NextSelectionUp == clear and clear.NextSelectionLeft == all and all.NextSelectionDown == first,
		"empty filter escape"
	)
	first.click()
	buttons.Filter_DOMINATION.click()
	buttons.Filter_RELAY.click()
	find.click()
	assert(
		request == "queue" and choice == 7 and buttons["Filter_FREE FOR ALL"].NextSelectionDown == find,
		"reselect three"
	)
	all.click()
	assert(choice == modes.All and find.Selectable and all.NextSelectionRight == clear, "select all")
	local prior = clear
	for i, key in modes.Order do
		local row = buttons["Filter_" .. key]
		assert(
			crests[i] == key
				and row.Size.Y.Offset >= 44
				and prior.NextSelectionDown == row
				and row.NextSelectionUp == prior,
			"mode row " .. key
		)
		prior = row
	end
	table.clear(labels)
	store.VFVotePlayers, store.VFVoteMask, store.VFVoteMode = 1, 7, "TDM"
	peer.VFQueue = "idle"
	local refresh = quick.Ballot({}, ctx, width, "TDM", 34)
	assert(labels[4].Text == "Two  /  WAITING", "waiting party member")
	buttons.VoteRandom.click()
	assert(votes[1] == 34 and votes[2] == "Random", "random vote bound to ballot")
	peer.VFQueue, store.VFVotePlayers, store.VFVoteMode = "queued", 2, "DOMINATION"
	refresh()
	assert(labels[4].Text == "Two  /  READY" and crests[#crests] == "DOMINATION", "party and emblem refresh")
end
print("Quick Play callbacks and focus links passed at four landscape sizes")
