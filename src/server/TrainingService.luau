--!strict
local Training = require(script.Parent.Training)
local active: Model? = nil
local art: Model? = nil
return {
	Name = "Training",
	Start = function()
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
			-- Studio owns this copy. Leave it intact on shutdown.
			return
		end
		local map = Training.build(pad ~= nil)
		map.Parent = workspace
		active = map
	end,
	Stop = function()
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
