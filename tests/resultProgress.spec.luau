-- Pure receipt interpretation and actual ResultReceipt layout through a mocked GUI.
local fs, luau, rb = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local progress = require("../src/shared/ResultProgress")
local count = 0
local function check(condition, why)
	assert(condition, why)
	count += 1
end
local a = {}
local function read(k)
	return a[k]
end
check(not progress.Read(read, "TDM", "Win"), "no invented receipt")
a = {
	VFLastAwardId = "match_receipt-1",
	VFLastAwardMode = "TDM",
	VFLastAwardResult = "Win",
	VFLastAwardXP = 135,
	VFLastAwardCompletionXP = 60,
	VFLastAwardParticipationXP = 20,
	VFLastAwardObjectiveXP = 30,
	VFLastAwardOutcomeXP = 25,
	VFXP = 1100,
	VFLastAwardSaveState = "Pending",
}
local function receipt()
	return progress.Read(read, "TDM", "Win")
end
check(not progress.Read(read, "TDM", nil), "unresolved outcome")
check(
	not progress.Read(read, "RELAY", "Win") and not progress.Read(read, "TDM", "Loss"),
	"different mode/outcome cannot reuse receipt"
)
local r = receipt()
check(
	r and r.total == 135 and r.rankText == "LV 2  /  CONTENDER" and r.nextText == "900 XP TO RUNNER",
	"real rank and next rank"
)
check(r.progress.fraction == 0.1 and table.concat(r.values, ",") == "60,20,30,25", "actual decomposition and progress")
for state, expected in
	{
		Pending = "SAVE PENDING",
		Saved = "SAVED TO CAREER",
		Unconfirmed = "SAVE UNCONFIRMED",
		SessionOnly = "SESSION ONLY / NOT SAVED",
		Unsupported = "SAVE STATUS UNKNOWN",
	}
do
	a.VFLastAwardSaveState = state
	local result = receipt()
	check(result.status == expected and result.saved == (state == "Saved"), "truthful status " .. state)
end
a.VFLastAwardSaveState = nil
check(receipt().status == "SAVE STATUS UNKNOWN", "missing status not saved")
a.VFXP = 5135
check(
	receipt().rankText == "LV 6  /  MERIDIAN" and receipt().nextText == "865 XP TO NEXT LEVEL",
	"rank bands cap without fake prestige"
)
a.VFXP = 0
check(not receipt(), "XP not replicated yet")
a.VFXP = 1100
a.VFLastAwardParticipationXP = 21
check(not receipt(), "reject mismatched sum")
a.VFLastAwardParticipationXP = 20
a.VFLastAwardXP = math.huge
check(not receipt(), "reject nonfinite receipt")
a.VFLastAwardXP = 135
local reads = 0
check(not progress.Read(function(k)
	if k == "VFLastAwardId" then
		reads += 1
		if reads > 1 then
			return "match_changed"
		end
	end
	return a[k]
end, "TDM", "Win"), "commit marker changed during snapshot")

-- Every passive result footprint is in safe area before and during the 5% pop.
for _, size in { { 1920, 1080 }, { 1280, 720 }, { 844, 390 }, { 2340, 1080 }, { 320, 568 }, { 360, 640 }, { 390, 844 } } do
	local l = progress.Layout(size[1], size[2])
	check(l.width * l.scale * 1.05 <= size[1] - 24 + 1e-6, "safe horizontal result")
	check(l.height * l.scale * 1.05 <= size[2] - 54 + 1e-6, "safe vertical result")
	local r = l.receipt
	check(r.x >= 0 and r.y >= 0 and r.x + r.w <= l.width and r.y + r.h <= l.height, "receipt inside result")
	for _, t in l.teams do
		check(t.x >= 0 and t.y >= 0 and t.x + 352 <= l.width and t.y + l.teamHeight <= l.height, "team inside result")
		check(
			r.x + r.w <= t.x or t.x + 352 <= r.x or r.y + r.h <= t.y or t.y + l.teamHeight <= r.y,
			"receipt never covers roster"
		)
		check(l.rowTop + 6 * l.rowHeight - 1 <= l.teamHeight, "six scoreboard rows fit")
	end
end

local all = {}
local function gui(parent, x, y, w, h)
	local v =
		{ Parent = parent, Position = rb.UDim2.fromOffset(x, y), Size = rb.UDim2.fromOffset(w, h), Visible = true }
	table.insert(all, v)
	return v
end
local A = {
	box = gui,
	label = function(p, x, y, w, h)
		return gui(p, x, y, w, h)
	end,
	ink = "ink",
	muted = "muted",
	white = "white",
	cyan = "cyan",
	amber = "amber",
	edge = "edge",
}
local mount = luau.load(fs.readFile("src/client/ResultReceipt.luau"), {
	environment = {
		game = { ReplicatedStorage = { shared = { ResultProgress = progress } } },
		script = { Parent = { HudArt = A } },
		require = function(m)
			return m
		end,
		UDim2 = rb.UDim2,
		Enum = rb.Enum,
		Instance = {
			new = function(name)
				assert(name == "UITextSizeConstraint")
				return {}
			end,
		},
	},
	injectGlobals = true,
})()
local ui = mount({})
local function named(n)
	for _, v in all do
		if v.Name == n then
			return v
		end
	end
	error(n)
end
local function player()
	return {
		GetAttribute = function(_, k)
			return a[k]
		end,
	}
end
check(ui.root.Selectable == false and ui.root.Active == false, "passive receipt cannot capture controller focus")
for _, shape in { { 256, 276, false }, { 352, 146, true } } do
	for _, scale in { 100, 115, 130 } do
		ui.layout(shape[1], shape[2], shape[3], scale)
		ui.update(player(), "TDM", "Win")
		check(named("EarnedXP").Text == "+135 XP", "actual mounted receipt total")
		check(
			named("PARTICIPATIONValue").Text == "+20" and named("OUTCOMEValue").Text == "+25",
			"actual mounted breakdown"
		)
		-- The earlier compact two-column screenshot crowded +35PARTICIP.
		-- Prove actual mounted bounds reserve spacing without shrinking fonts.
		local function gap(left, right)
			return right.Position.X.Offset - (left.Position.X.Offset + left.Size.X.Offset)
		end
		local expectedNames = if shape[3]
			then { "COMPLETE", "PARTICIP.", "OBJECTIVE", "OUTCOME" }
			else { "COMPLETION", "PARTICIPATION", "OBJECTIVE", "OUTCOME" }
		for i, key in { "COMPLETION", "PARTICIPATION", "OBJECTIVE", "OUTCOME" } do
			local title, value = named(key), named(key .. "Value")
			check(
				title.Text == expectedNames[i] and gap(title, value) >= 5,
				"label/value readable gutter at " .. scale .. "%"
			)
			check(value.Text == "+" .. ({ 60, 20, 30, 25 })[i], "receipt value preserved")
		end
		if shape[3] then
			check(gap(named("EarnedXP"), named("COMPLETION")) >= 8, "total has its own clearance")
			check(gap(named("COMPLETIONValue"), named("PARTICIPATION")) >= 14, "top row inter-column gutter")
			check(gap(named("OBJECTIVEValue"), named("OUTCOME")) >= 14, "bottom row inter-column gutter")
			check(
				named("COMPLETION").TextSize >= 13 and named("COMPLETIONValue").TextSize >= 14,
				"font targets retained"
			)
		end
		for _, node in all do
			if node.Parent == ui.root then
				local x, y, w, h =
					node.Position.X.Offset, node.Position.Y.Offset, node.Size.X.Offset, node.Size.Y.Offset
				check(x >= 0 and y >= 0 and x + w <= shape[1] and y + h <= shape[2], "receipt child bounded")
				if node.TextSize then
					check(
						node.TextSize < h and node.TextScaled and not node.Selectable and not node.Active,
						"bounded passive fitted text"
					)
				end
			end
		end
	end
end
ui.update(player(), "TDM", "Loss")
check(
	named("EarnedXP").Text == "XP --" and not named("Rank").Visible and not named("PARTICIPATIONValue").Visible,
	"missing/stale receipt never shows rank or components"
)
-- Actual solo receipt is the same UI and doesn't claim win on timeout.
a.VFLastAwardMode, a.VFLastAwardResult = "SOLO RELAY", "Expired"
a.VFLastAwardXP, a.VFLastAwardCompletionXP, a.VFLastAwardParticipationXP, a.VFLastAwardObjectiveXP, a.VFLastAwardOutcomeXP =
	0, 0, 0, 0, 0
a.VFXP = 0
ui.update(player(), "SOLO RELAY", "Expired")
check(
	named("EarnedXP").Text == "+0 XP" and named("OUTCOMEValue").Text == "+0",
	"zero award is a real receipt, not missing"
)
check(
	fs.readFile("src/client/MatchOverlay.luau"):find("receipt.update(player, mode, outcome)", 1, true),
	"PvP entrypoint wired"
)
check(
	fs.readFile("src/client/RelayDisplay.luau"):find('receipt.update(player, "SOLO RELAY"', 1, true),
	"solo entrypoint wired"
)
print("Result receipt checks", count)
