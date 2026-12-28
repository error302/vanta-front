-- DEV_ONLY / temporary RECOVERY-03 Studio test fixture
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=85291622942077 then return end
local rs = game.ReplicatedStorage
local signal = rs:WaitForChild("DEV_RecoveryProbe",12)
if not signal then return end
local p = game.Players.LocalPlayer
local pg = p:WaitForChild("PlayerGui")
local menu = pg:WaitForChild("VF_Menu")
local r = rs:WaitForChild("VF_Menu")
local components = require(script.Parent.menu.Components)
local function activate(name)
	local b = menu:FindFirstChild(name,true)
	assert(b and components.Invoke(b),"missing "..name)
end
signal.OnClientEvent:Connect(function(stage)
	if stage=="join" and p:GetAttribute("VFQueue")~="queued" then
		activate("OpenPlaylist")
		task.wait(.25)
		activate("DOMINATION")
		repeat task.wait(.1) until p:GetAttribute("VFVoteId") and menu:FindFirstChild("Gallery_Gridshift",true)
		task.wait(.35)
		activate("Gallery_Gridshift")
		repeat task.wait(.2) until p:GetAttribute("VFDeployReady")=="DeadHarbor" and not menu.Enabled and pg:FindFirstChild("VF_Range")
		signal:FireServer("entered")
	elseif stage=="disconnect" then
		game:GetService("StudioTestService"):LeaveTest()
	elseif stage=="return" then
		r:FireServer("ReturnLobby")
		repeat task.wait(.2) until not p:GetAttribute("VFDeployReady") and menu.Enabled
		signal:FireServer("exited")
	end
end)
local lastReport = 0
repeat
	task.wait(.2)
	if os.clock() - lastReport > 8 then
		lastReport = os.clock()
		print("VF_TEST_READY", "queue", p:GetAttribute("VFQueue"), "picker", menu:FindFirstChild("OpenPlaylist",true) ~= nil, "enabled", menu.Enabled, "startup", pg:FindFirstChild("VF_Startup") ~= nil, "marker", pg:FindFirstChild("VF_MenuReady") ~= nil, "character", p.Character ~= nil)
	end
until p:GetAttribute("VFQueue")=="idle" and menu:FindFirstChild("OpenPlaylist",true) and menu.Enabled and not pg:FindFirstChild("VF_Startup")
signal:FireServer("ready")
