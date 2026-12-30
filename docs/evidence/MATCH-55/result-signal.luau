-- Studio test client only. Temporarily simulate arrival of replicated attributes. No saves or remote calls.
local p = game.Players.LocalPlayer
local rs = game.ReplicatedStorage
local screen = p.PlayerGui:FindFirstChild("VF_MatchDebrief")
local function read(n)
	return screen:FindFirstChild(n, true).Text
end
local prev = {}
for _, k in { "VFMatchMode", "VFMatchClock", "VFMatchPhase", "VFPvP", "VFMatchWinner", "VFScoreVanta", "VFScoreLumen" } do
	prev[k] = rs:GetAttribute(k)
end
local attrs = {
	VFTeam = "Vanta",
	VFLastAwardId = "match_screen55",
	VFLastAwardMode = "DOMINATION",
	VFLastAwardResult = "Win",
	VFLastAwardCompletionXP = 60,
	VFLastAwardParticipationXP = 105,
	VFLastAwardObjectiveXP = 40,
	VFLastAwardOutcomeXP = 25,
	VFLastAwardXP = 230,
	VFXP = 650,
	VFLastAwardSaveState = "Pending",
}
local old = {}
for key in attrs do
	old[key] = p:GetAttribute(key)
end
local out = {}
local ok, err = pcall(function()
	rs:SetAttribute("VFMatchMode", "DOMINATION")
	rs:SetAttribute("VFPvP", true)
	rs:SetAttribute("VFMatchPhase", "Active")
	task.wait(0.45)
	rs:SetAttribute("VFScoreVanta", 200)
	rs:SetAttribute("VFScoreLumen", 167)
	rs:SetAttribute("VFMatchClock", 9)
	rs:SetAttribute("VFMatchWinner", "Vanta")
	rs:SetAttribute("VFMatchPhase", "Results")
	task.wait(0.3)
	out.enabled = screen.Enabled
	out.pending = read("EarnedXP")
	for key, value in attrs do
		p:SetAttribute(key, value)
	end
	task.wait(0.65)
	out.verdict = read("Outcome")
	out.earned = read("EarnedXP")
	out.save = read("PersistenceStatus")
	p:SetAttribute("VFLastAwardSaveState", "Saved")
	task.wait(0.3)
	out.confirmed = read("PersistenceStatus")
	rs:SetAttribute("VFMatchPhase", "ReturnLobby")
	task.wait(0.2)
	out.closed = not screen.Enabled
end)
for k in attrs do
	p:SetAttribute(k, old[k])
end
for _, k in { "VFMatchMode", "VFMatchClock", "VFMatchPhase", "VFPvP", "VFMatchWinner", "VFScoreVanta", "VFScoreLumen" } do
	rs:SetAttribute(k, prev[k])
end
return if ok then game.HttpService:JSONEncode(out) else tostring(err)
