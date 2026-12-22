--!strict
-- One non-replicated scene at a time. The server arena owns all gameplay geometry.
local shared = game:GetService("ReplicatedStorage").shared
local player = game:GetService("Players").LocalPlayer
local lighting = game:GetService("Lighting")
local quality = require(script.Parent.HarborQuality)
local build = require(shared.ArenaScenery)
local layout = require(shared.ArenaLayout)
local harbor = require(shared.DeadHarbor)
local presets: any = {
	DeadHarbor = { 18.48, "475973", "6685A6", "C5D8EB", 0.04 },
	Gridshift = { 1.3, "566D88", "5D7891", "ACDCFA", 0.20 },
	SectorZero = { 17.68, "7A8B9B", "99B4CA", "BFDAE1", 0.22 },
	TheGrid = { 18.68, "8395B0", "94ABC2", "B3C3E3", 0.36 },
	BlackoutPier = { 4.7, "526C76", "648695", "8FD1CD", 0.35 },
}
return function(air: Atmosphere, grade: ColorCorrectionEffect)
	local current = ""
	local shell: Folder? = nil
	local function update(): string
		local arena = workspace:FindFirstChild("VF_Arena")
		local id = if arena then arena:GetAttribute("MapId") or "DeadHarbor" else "DeadHarbor"
		local origin = if arena then arena:GetAttribute("ArenaOrigin") or Vector3.zero else Vector3.zero
		local deployed = player:GetAttribute("VFDeployReady")
		local tier = if quality.low() then 1 elseif quality.preset() == "High" then 3 else 2
		local key = if deployed == "DeadHarbor" and not quality.menuOpen() then id .. tier else ""
		if key ~= current then
			if shell then
				shell:Destroy()
				shell = nil
			end
			current = key
			if key ~= "" then
				local folder = Instance.new("Folder")
				folder.Name = "VF_Environment"
				build(id, layout, harbor, tier, folder, origin)
				folder.Parent = workspace
				if tier > 1 and id ~= "Gridshift" and id ~= "DeadHarbor" then
					local lights = {}
					for _, part in folder:GetChildren() do
						if
							part:IsA("BasePart")
							and part.Name == "Luminaire"
							and part.Position.Y > 4
							and part.Position.Y < 20
						then
							table.insert(lights, part)
						end
					end
					local half, depth = layout.dimensions(id)
					require(script.Parent.HarborReflections)(folder, lights, origin, half, depth)
				end
				shell = folder
			end
		end
		if not quality.menuOpen() then
			local p = presets[if key == "" then "DeadHarbor" else id]
			local practice = deployed == "TrainingFacility"
			lighting.ClockTime = if practice then 15.4 else p[1]
			local dockFill = tier == 1 and key ~= "" and id == "BlackoutPier"
			lighting.ExposureCompensation = if practice then 0.16 elseif dockFill then 0.68 else p[5]
			lighting.Ambient = if tier == 1 and key ~= ""
				then Color3.fromHex(p[2]):Lerp(Color3.fromHex("B7CCE0"), 0.44)
				else Color3.fromHex(p[2])
			if dockFill then
				lighting.Ambient = Color3.fromHex("C0D9E0")
			end
			lighting.OutdoorAmbient = if dockFill then Color3.fromHex("BED7DB") else Color3.fromHex(p[3])
			air.Color = Color3.fromHex(p[4])
			grade.TintColor = if key ~= "" and id == "Gridshift" then Color3.fromHex("DAF4FF") else Color3.new(1, 1, 1)
		end
		return if key == "" then "" else id
	end
	return update
end
