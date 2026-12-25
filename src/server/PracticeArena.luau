--!strict
-- Build an inert Play-only copy. Keep the original Studio models parked unmodified.
return function(parked: Instance?, training: any, foundry: () -> Model, lab: () -> Model): Model
	local origin = Vector3.new(1024, 0, 0)
	local arena = Instance.new("Model")
	arena.Name = "VF_Practice"
	arena:SetAttribute("Origin", origin)
	arena:SetAttribute("DEV_ONLY", true)
	arena.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local function mount(name: string, build: () -> Model)
		local source = parked and parked:FindFirstChild(name)
		local model = if source and source:IsA("Model") and source.Archivable then source:Clone() else build()
		model.Parent = arena
	end
	mount("VF_Training", function()
		return training.build(true)
	end)
	mount("VF_Foundry", foundry)
	mount("VF_MovementLab", lab)
	local pad = Instance.new("SpawnLocation")
	pad.Name = "SpawnLocation"
	pad.Anchored = true
	pad.Enabled = false
	pad.Position = Vector3.new(0, 0.5, 0)
	pad.Size = Vector3.new(12, 1, 12)
	pad.Transparency = 1
	pad.Parent = arena
	for _, item in arena:GetDescendants() do
		assert(not item:IsA("LuaSourceContainer"), "Practice models must be inert")
		if item:IsA("SpawnLocation") then
			item.Enabled = false
		end
		if item:IsA("BasePart") then
			assert(item.Anchored, "Unexpected loose practice part")
			item.CFrame += origin
		end
	end
	return arena
end
