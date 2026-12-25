--!strict
-- Official Vanta Front launch map rotation and voting helper.
-- Pure Luau: no Roblox services required, testable in Lune.

export type MapEntry = {
	id: string,
	name: string,
	description: string,
	environment: string,
	atmosphere: string,
}

local MapRotationConfig = {}

local MAPS: { MapEntry } = {
	{
		id = "DeadHarbor",
		name = "Dead Harbor",
		description = "Rain-slick cargo lanes, West Cut underpass and a freighter offshore",
		environment = "Maritime Port",
		atmosphere = "Night Rain",
	},
	{
		id = "Gridshift",
		name = "Gridshift",
		description = "Underground exchange, concentric optical core and linked rack aisles",
		environment = "Data Facility",
		atmosphere = "Night Interior",
	},
	{
		id = "SectorZero",
		name = "Sector Zero",
		description = "Storm radar, exposed fire lanes and two walk-in signal bunkers",
		environment = "Radar Outpost",
		atmosphere = "Exterior Rain",
	},
	{
		id = "TheGrid",
		name = "The Grid",
		description = "Financial district, elevated commuter train and plaza crossings",
		environment = "Financial Plaza",
		atmosphere = "Wet Asphalt",
	},
	{
		id = "BlackoutPier",
		name = "Blackout Pier",
		description = "Enclosed repair warehouse, suspended submersible and four connected workshops",
		environment = "Submersible Dry Dock",
		atmosphere = "Emergency Power",
	},
}

local BY_ID: { [string]: MapEntry } = {}
for _, entry in MAPS do
	BY_ID[entry.id] = entry
end

function MapRotationConfig.List(): { MapEntry }
	return MAPS
end

function MapRotationConfig.Get(id: string?): MapEntry?
	if typeof(id) ~= "string" then
		return nil
	end
	return BY_ID[id]
end

-- Picks the winning voted map, or advances to the next map in the official rotation.
function MapRotationConfig.Next(currentId: string?, votes: { [string]: number }?): MapEntry
	if votes then
		local winner: MapEntry? = nil
		local bestVotes = 0
		for _, entry in MAPS do
			local count = votes[entry.id] or 0
			if count > bestVotes then
				bestVotes = count
				winner = entry
			end
		end
		if winner then
			return winner
		end
	end
	local currentIndex = 0
	for i, entry in MAPS do
		if entry.id == currentId then
			currentIndex = i
			break
		end
	end
	return MAPS[currentIndex % #MAPS + 1]
end

return table.freeze(MapRotationConfig)
