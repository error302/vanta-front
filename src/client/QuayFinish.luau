--!strict
-- Pre-authored MaterialVariants keep plugin-only map properties out of gameplay.
-- The physical deck stays Asphalt. No world-wide material override or extra floor.
local materials = game:GetService("MaterialService")
local content = game:GetService("ContentProvider")
local quality = require(script.Parent.HarborQuality)
local layers = {
	{ name = "VF_QuayWorn", ids = { "102323940109177" } },
	{ name = "VF_QuayDetail", ids = { "87551549335768", "104655600639738" } },
}

local function preload(ids: { string }): boolean
	local probes: { Instance } = {}
	local pending: { [string]: boolean } = {}
	for _, id in ids do
		local probe = Instance.new("ImageLabel")
		probe.Image = "rbxassetid://" .. id
		pending[probe.Image] = true
		table.insert(probes, probe)
	end
	local ok = pcall(function()
		content:PreloadAsync(probes, function(uri: string, status: Enum.AssetFetchStatus)
			if status == Enum.AssetFetchStatus.Success then
				pending[uri] = nil
			end
		end)
	end)
	for _, probe in probes do
		probe:Destroy()
	end
	return ok and next(pending) == nil
end

return function(deck: BasePart)
	local original, tint = deck.MaterialVariant, deck.Color
	local installed: { MaterialVariant } = {}
	local busy = false
	local retryAt = 0
	local wanted = 0
	local function paint()
		local variant = installed[math.min(wanted, #installed)]
		deck.MaterialVariant = if variant then variant.Name else original
		deck.Color = if variant then Color3.fromRGB(225, 234, 246) else tint
	end
	local function dispose()
		wanted = 0
		paint()
		for _, item in installed do
			item:Destroy()
		end
		table.clear(installed)
	end
	return function(deployed: boolean)
		wanted = if deployed then quality.quayTier() else 0
		paint()
		if busy or #installed >= wanted or os.clock() < retryAt then
			return
		end
		busy = true
		task.spawn(function()
			local library = game.ReplicatedStorage.shared:WaitForChild("QuaySurfaces", 5)
			while library and deck.Parent and #installed < wanted do
				local layer = layers[#installed + 1]
				local template = library:FindFirstChild(layer.name)
				if not template or not template:IsA("MaterialVariant") or not preload(layer.ids) then
					retryAt = os.clock() + 30
					break
				end
				-- Preset, map or ownership may have changed during the yield.
				if not deck.Parent or #installed >= wanted or materials:FindFirstChild(layer.name) then
					break
				end
				local variant = template:Clone()
				variant.Parent = materials
				table.insert(installed, variant)
				paint()
			end
			busy = false
		end)
	end,
		dispose
end
