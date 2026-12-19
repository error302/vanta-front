--!strict
local Training = require(script.Parent.Training)
local trial: RBXScriptConnection? = nil
local lab: Model? = nil
local active: Model? = nil
local art: Model? = nil
return {
	Name = "Training",
	Start = function()
		if game.ReplicatedStorage:GetAttribute("VFMap") == "DeadHarbor" then
			local harbor = workspace:FindFirstChild("VF_Training")
			assert(harbor and harbor:GetAttribute("MapId") == "DeadHarbor", "Missing local harbor layout")
			trial = require(script.Parent.HarborRelay)(harbor)
			return
		end
		if game:GetService("RunService"):IsStudio() and not workspace:FindFirstChild("VF_MovementLab") then
			lab = require(script.Parent.MovementLab)()
		end
		local preview = workspace:FindFirstChild("VF_Training")
		local pad = workspace:FindFirstChild("SpawnLocation")
		if pad then
			assert(
				pad:IsA("SpawnLocation")
					and pad.Neutral
					and pad.Enabled
					and (pad.Position - Vector3.new(0, 0.5, 0)).Magnitude < 0.1,
				"Unexpected training spawn"
			)
		end
		if not workspace:FindFirstChild("VF_Foundry") then
			local build = require(script.Parent.Foundry)
			local set = build()
			set.Parent = workspace
			art = set
		end
		if preview then
			assert(pad and preview:IsA("Model") and preview:GetAttribute("VFPreview") == 1, "Unexpected training model")
			trial = require(script.Parent.TimeTrial)()
			-- Studio owns this copy. Leave it intact on shutdown.
			return
		end
		local map = Training.build(pad ~= nil)
		map.Parent = workspace
		active = map
		trial = require(script.Parent.TimeTrial)()
	end,
	Stop = function()
		if lab then
			lab:Destroy()
			lab = nil
		end
		if trial then
			trial:Disconnect()
			trial = nil
		end
		if art then
			art:Destroy()
			art = nil
		end
		if active then
			active:Destroy()
		end
		active = nil
	end,
}
