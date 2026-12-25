--!strict
-- MENU map selector checks. Pure: catalog truth, staged-map parsing, lobby
-- access states and the deploy gate. The server remains authoritative.
local data = require("../src/shared/MenuData")

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

-- Catalog truth.
check(#data.Maps == 4, "four map entries")
local seen: { [string]: boolean } = {}
for _, map in data.Maps do
	check(not seen[map.id], "unique map " .. map.id)
	seen[map.id] = true
	check(map.name ~= "" and map.mode ~= "" and map.objective ~= "" and map.tip ~= "", "map facts complete " .. map.id)
	check(map.status ~= "" and map.accent ~= "", "map status and accent " .. map.id)
end
check(data.Map("TrainingFacility") ~= nil, "training facility is listed")
check(data.Map("DeadHarbor") ~= nil, "dead harbor is listed")
check(data.Map("SectorZero") ~= nil and data.Map("TheGrid") ~= nil, "planned maps are listed")
check(data.Map("missing") == nil, "unknown map returns nil")

-- InBuild stays the dedicated-package contract used by deployment.
check(data.InBuild("TrainingFacility", nil), "default package loads training")
check(data.InBuild("DeadHarbor", "DeadHarbor"), "harbor package loads dead harbor")
check(not data.InBuild("DeadHarbor", nil), "training package does not load dead harbor")
check(not data.InBuild("TrainingFacility", "DeadHarbor"), "harbor package does not load practice")

-- Staged pool parsing is exact, never a substring match.
local pool = "TrainingFacility,DeadHarbor"
check(data.IsStaged(pool, "TrainingFacility") and data.IsStaged(pool, "DeadHarbor"), "both maps staged")
check(not data.IsStaged(pool, "SectorZero"), "unlisted map is not staged")
check(not data.IsStaged(pool, "Dead"), "substring is not a staged map")
check(not data.IsStaged(nil, "DeadHarbor"), "missing pool stages nothing")
check(not data.IsStaged("", "DeadHarbor"), "empty pool stages nothing")
check(not data.IsStaged(" DeadHarbor", "DeadHarbor"), "pool entries are exact")

-- Access states: active, staged standby, unavailable and planned.
local training = data.Map("TrainingFacility")
local harbor = data.Map("DeadHarbor")
local sector = data.Map("SectorZero")
assert(training and harbor and sector, "map fixtures exist")
check(data.MapAccess(training, "TrainingFacility", pool) == "active", "active map is active")
check(data.MapAccess(harbor, "TrainingFacility", pool) == "standby", "staged map is standby")
check(data.MapAccess(harbor, "TrainingFacility", nil) == "unavailable", "unstaged map is unavailable")
check(data.MapAccess(sector, "TrainingFacility", pool) == "planned", "unbuilt map is planned")
check(data.MapAccess(harbor, "DeadHarbor", pool) == "active", "harbor can be the active map")

check(data.MapAccessLabel("active") == "ACTIVE", "active label")
check(data.MapAccessLabel("standby") == "STAGED", "standby label")
check(data.MapAccessLabel("unavailable") == "UNAVAILABLE", "unavailable label")
check(data.MapAccessLabel("planned") == "PLANNED", "planned label")

-- Hints are truthful and name the map the player would restart into.
check(data.MapAccessHint(training, "active", "TrainingFacility") == training.tip, "active hint is the map tip")
local standbyHint = data.MapAccessHint(harbor, "standby", "TrainingFacility")
check(standbyHint:find("DeadHarbor", 1, true) ~= nil, "standby hint names the requested map id")
check(standbyHint:find("Training Facility", 1, true) ~= nil, "standby hint names the running map")
check(data.MapAccessHint(harbor, "unavailable", nil) == "Not staged in this build.", "unavailable hint")
check(data.MapAccessHint(sector, "planned", nil) == sector.tip, "planned hint is the map tip")

-- Selection: playable maps can be inspected, planned maps never replace it.
check(data.SelectMap(nil, "TrainingFacility") == "TrainingFacility", "select training")
check(data.SelectMap(nil, "DeadHarbor") == "DeadHarbor", "select staged harbor for its details")
check(data.SelectMap("DeadHarbor", "SectorZero") == "DeadHarbor", "planned map cannot be selected")
check(data.SelectMap("DeadHarbor", "missing") == "DeadHarbor", "unknown map cannot be selected")
check(data.SelectMap(nil, "SectorZero") == nil, "planned map keeps an empty selection")

-- Deploy gate: only the active runtime map, never a standby or planned one.
check(data.CanDeploy("TrainingFacility", "TrainingFacility"), "active map deploys")
check(not data.CanDeploy("DeadHarbor", "TrainingFacility"), "standby map cannot deploy")
check(not data.CanDeploy("SectorZero", "TrainingFacility"), "planned map cannot deploy")
check(not data.CanDeploy(nil, "TrainingFacility"), "no selection cannot deploy")
check(data.CanDeploy("TrainingFacility", nil), "default active map is training")
check(not data.CanDeploy("DeadHarbor", nil), "harbor needs to be the active map")

print(`maps.spec.luau: {count} checks passed`)
