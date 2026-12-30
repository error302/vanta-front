-- Studio client-only fixture. No server attributes, live players or awards are modified.
local p = game.Players.LocalPlayer
local mount = require(p.PlayerScripts:FindFirstChild("MatchDebrief", true))
local host = Instance.new("ScreenGui")
host.Name = "MatchLayoutTest"
host.Parent = p.PlayerGui
local old = {}
for _, g in p.PlayerGui:GetChildren() do
	old[g] = true
end
local names = {
	"SOLACE",
	"LUX",
	"NOVA",
	"ECHO",
	"LONG_OPERATOR_NAME_1",
	"WRAITH",
	"EMBER",
	"CINDER",
	"AZURE",
	"SABLE",
	"FORGE",
	"SPECTRE",
}
local roster = {}
for i, name in names do
	local attrs = { VFTeam = if i <= 6 then "Vanta" else "Lumen", VFRoundKills = 32 - i * 2, VFRoundDeaths = 4 + i }
	roster[i] = {
		UserId = i,
		DisplayName = name,
		GetAttribute = function(_, k)
			return attrs[k]
		end,
		attrs = attrs,
	}
end
local actor = roster[2]
local a = actor.attrs
local board = { map = "DeadHarbor", roster = roster, clock = 8, scores = { Vanta = 200, Lumen = 167 } }
local ui = mount(host, function()
	return table.clone(board)
end)
local gui
for _, g in p.PlayerGui:GetChildren() do
	if g.Name == "VF_MatchDebrief" and not old[g] then
		gui = g
		break
	end
end
gui.Name = "Preview55"
gui.DisplayOrder = 130
local root = gui.RoundResults
local function named(key)
	return root:FindFirstChild(key, true)
end
local function draw(outcome)
	a.VFLastAwardMode = "DOMINATION"
	a.VFLastAwardResult = outcome
	a.VFLastAwardCompletionXP = 60
	a.VFLastAwardParticipationXP = 105
	a.VFLastAwardObjectiveXP = 40
	a.VFLastAwardOutcomeXP = if outcome == "Win" then 25 else 0
	a.VFLastAwardXP = 205 + a.VFLastAwardOutcomeXP
	a.VFXP = 420 + a.VFLastAwardXP
	a.VFLastAwardSaveState = "SessionOnly"
	a.VFLastAwardId = if outcome then "match_test" .. outcome else nil
	ui.update(actor, "DOMINATION", outcome)
end
ui.observe()
draw("Win")
task.wait(0.65)
local snapshot = {
	xp = named("EarnedXP").Text,
	level = named("Level").Text,
	nextRank = named("NextRank").Text,
	highlight = named("Vanta").Row2.Local.Visible,
	loaded = root.MapVista.IsLoaded,
}
local result = { cases = 0, overflows = {}, checks = 0 }
local function checkSizes()
	for _, size in
		{
			Vector2.new(390, 844),
			Vector2.new(844, 390),
			Vector2.new(320, 568),
			Vector2.new(1024, 768),
			Vector2.new(568, 320),
			Vector2.new(1920, 1080),
		}
	do
		root.Size = UDim2.fromOffset(size.X, size.Y)
		task.wait(0.08)
		for _, key in { "Win", "Draw", "Loss", "Pending" } do
			draw(if key == "Pending" then nil else key)
			task.wait(0.09)
			result.cases += 1
			for _, l in root:GetDescendants() do
				if l:IsA("TextLabel") and l.Visible and l.Parent.Visible and l.Name ~= "NameLabel" then
					result.checks += 1
					if
						not l.TextFits
						or l.TextBounds.Y > l.AbsoluteSize.Y + 1
						or l.TextBounds.X > l.AbsoluteSize.X + 1
					then
						table.insert(result.overflows, tostring(size) .. "/" .. key .. "/" .. l.Name)
					end
				end
			end
		end
	end
end
checkSizes()
snapshot.matrix = result
ui.destroy()
host:Destroy()
return game.HttpService:JSONEncode(snapshot)
