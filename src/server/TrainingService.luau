--!strict
local Training = require(script.Parent.Training)
local active: Model? = nil
return {
	Name = "Training",
	Start = function()
		assert(not workspace:FindFirstChild("VF_Training"), "Training map already mounted")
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
		local map = Training.build(pad ~= nil)
		map.Parent = workspace
		active = map
	end,
	Stop = function()
		if active then
			active:Destroy()
		end
		active = nil
	end,
}
