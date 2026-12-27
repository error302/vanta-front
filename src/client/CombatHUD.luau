--!strict
local p = game.Players.LocalPlayer
local rs = game.ReplicatedStorage
return function(gui: ScreenGui, aimLayer: ScreenGui)
	task.spawn(function()
		for _ = 1, 8 do
			if pcall(function()
				game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			end) then
				break
			end
			task.wait(0.25)
		end
	end)
	local events = require(script.Parent.HudEvents)(gui, aimLayer)
	local map = require(script.Parent.RangeMap)(gui)
	local overlay = require(script.Parent.MatchOverlay)(gui, events)
	local kit = require(script.Parent.KitDisplay)(gui, events)
	return function(
		cam: Camera,
		mode: string,
		_hits: number,
		charge: number,
		stowed: boolean,
		loading: boolean,
		phase: number
	)
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if not c or not h then
			return
		end
		local now = os.clock()
		map(cam)
		events.update(h, c, now)
		kit(h, c, mode, charge, stowed, loading, phase, now)
		overlay(p:GetAttribute("VFDeployReady") == "DeadHarbor" and rs:GetAttribute("VFPvP") == true, cam, now)
	end
end
