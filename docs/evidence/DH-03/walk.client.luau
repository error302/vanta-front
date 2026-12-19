-- DEV_ONLY. Run once from the Studio Client during solo Play, before Deploy.
assert(game.PlaceId == 85291622942077 and game.GameId == 10787650062)
assert(game:GetService("RunService"):IsClient() and game:GetService("RunService"):IsRunning())
assert(game.ReplicatedStorage:GetAttribute("VFMap") == "DeadHarbor")
local p = game.Players.LocalPlayer
local r = game.ReplicatedStorage
assert(#game.Players:GetPlayers() == 1 and game:GetService("RunService"):IsStudio())
local g = p.PlayerGui.VF_Range
local m = g.RangeMap
local run = game:GetService("RunService")
local i = 1
local start = time()
local points = { { 55, 17, 1 }, { 55, 22 }, { 26, 22 }, { 26, 0 }, { 0, 0, 2 }, { 0, -55, 3 } }
local last = -1
local log = ""
run:BindToRenderStep("VF_WalkProbe", Enum.RenderPriority.Input.Value + 4, function()
	local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	local root = h and h.RootPart
	local stage = r:GetAttribute("RelayIndex")
	if stage ~= last then
		last = stage
		log ..= string.format(" %s@%.1fs hp%d", tostring(stage), time() - start, h and h.Health or 0)
		m:SetAttribute("Progress", log)
	end
	local point = points[i]
	if time() - start > 65 or stage == 0 or not point then
		run:UnbindFromRenderStep("VF_WalkProbe")
		m:SetAttribute("Finished", r:GetAttribute("RelayResult") or "timeout")
		return
	end
	if not root or h.Health <= 0 or p:GetAttribute("VFDeployReady") ~= "DeadHarbor" or p:GetAttribute("VFMenuOpen") then
		return
	end
	local d = Vector3.new(point[1], root.Position.Y, point[2]) - root.Position
	if point[3] and stage > point[3] or not point[3] and d.Magnitude < 1 then
		i += 1
	elseif d.Magnitude > 1 then
		h:Move(d.Unit, false)
	else
		h:Move(Vector3.zero, false)
	end
end)
return {
	g.MapTitle.Text,
	tostring(m.AbsolutePosition),
	tostring(g.MapTitle.AbsolutePosition),
	tostring(game.GuiService:GetGuiInset()),
	tostring(m.AbsoluteSize),
}
