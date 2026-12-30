-- Run via Studio execute_luau on Client in a separate, owned Solo lobby test.
-- Synthetic input to a second private GUI only. No writes to player or server state.
local p = game.Players.LocalPlayer
local mount = require(p.PlayerScripts:FindFirstChild("SoloDebrief", true))
local host = Instance.new("ScreenGui")
host.Name = "DebriefLayoutTest"
host.Parent = p.PlayerGui
local existing = {}
for _, g in p.PlayerGui:GetChildren() do
	existing[g] = true
end
local ui = mount(host, 3)
local ok, result = pcall(function()
	local gui
	for _, g in p.PlayerGui:GetChildren() do
		if g.Name == "VF_SoloDebrief" and not existing[g] then
			gui = g
			break
		end
	end
	gui.DisplayOrder = -9
	local root = gui.SoloAccountResult
	local function named(key)
		return root:FindFirstChild(key, true)
	end
	local a = { VFLastAwardMode = "SOLO RELAY", VFLastAwardParticipationXP = 0, VFLastAwardSaveState = "SessionOnly" }
	local subject = {
		GetAttribute = function(_, k)
			return a[k]
		end,
	}
	local out = { cases = 0, samples = 0, overflow = {}, heights = {} }
	for _, s in
		{
			Vector2.new(390, 844),
			Vector2.new(844, 390),
			Vector2.new(320, 568),
			Vector2.new(1024, 768),
			Vector2.new(568, 320),
			Vector2.new(1920, 1080),
		}
	do
		root.Size = UDim2.fromOffset(s.X, s.Y)
		for links = 0, 3 do
			local won = links == 3
			local outcome = if won then "Complete" else "Expired"
			ui.observe(math.min(links, 2))
			a.VFLastAwardId = nil
			ui.update(subject, "SOLO RELAY", outcome, 5, 35, 35, true)
			assert(named("EarnedXP").Text == "XP PENDING" and not named("Career").Visible, "pending")
			a.VFLastAwardId = "match_preview" .. links
			a.VFLastAwardResult = outcome
			a.VFLastAwardCompletionXP = if links > 0 then 35 else 0
			a.VFLastAwardObjectiveXP = 30 * links
			a.VFLastAwardOutcomeXP = if won then 35 else 0
			a.VFLastAwardXP = a.VFLastAwardCompletionXP + a.VFLastAwardObjectiveXP + a.VFLastAwardOutcomeXP
			a.VFXP = 900 + a.VFLastAwardXP
			ui.update(subject, "SOLO RELAY", outcome, 4, 35, 35, true)
			task.wait(0.12)
			assert(named("EarnedXP").Text == "+" .. a.VFLastAwardXP .. " XP", "award total")
			assert(named("FirstLink").Visible == (links == 0), "zero guidance")
			assert(named("LevelLabel").Text == (if won then "LEVEL UP" else "LEVEL"), "level rollover")
			assert(named("OUTCOME").Visible == won, "victory row")
			out.cases += 1
			for _, l in root:GetDescendants() do
				if l:IsA("TextLabel") and l.Visible and l.Parent.Visible then
					out.samples += 1
					if
						not l.TextFits
						or l.TextBounds.Y > l.AbsoluteSize.Y + 1
						or l.TextBounds.X > l.AbsoluteSize.X + 1
					then
						table.insert(out.overflow, tostring(s) .. "/" .. links .. "/" .. l.Name)
					end
				end
			end
			if links == 1 then
				out.heights[tostring(s)] =
					{ xp = named("EarnedXP").TextBounds.Y, status = named("PersistenceStatus").TextBounds.Y }
			end
			ui.hide()
			assert(not gui.Enabled, "hide")
		end
	end
	return game.HttpService:JSONEncode(out)
end)
ui.destroy()
host:Destroy()
if not ok then
	error(result)
end
return result
