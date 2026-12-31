-- DEV_ONLY. Drive HarborQuality with a fake Players service so the throttle and
-- presets stay checkable without Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local source = fs.readFile("src/client/HarborQuality.luau")
local factory = luau.load("return function(game)\n" .. source .. "\nend")()
local player = { attributes = {} }
function player:GetAttribute(key)
	return self.attributes[key]
end
local players = { LocalPlayer = player }
local quality = factory({
	GetService = function(_, name)
		assert(name == "Players", "Unexpected service: " .. tostring(name))
		return players
	end,
})
local count = 0
local function check(ok, label)
	assert(ok, label)
	count += 1
end

check(quality.preset() == "Medium", "Missing preset must default to Medium")
check(not quality.low() and not quality.menuOpen() and not quality.reduced(), "Defaults must be neutral")
check(quality.rate(100) == 100, "High graphics must keep the full emission rate")
check(quality.lights(), "Decorative lights on by default")
for _, touch in { false, true } do
	local rate = quality.steamRate("DeadHarbor", touch)
	check(rate == (if touch then 2 else 4), "Wharf steam rate")
	check(4 * 4 * rate <= (if touch then 32 else 64), "Wharf particle budget")
	for _, map in { "", "SectorZero", "TrainingFacility", "SunwardDistrict" } do
		check(quality.steamRate(map, touch) == 0, "No steam outside Dead Harbor")
	end
	for _, key in { "VFMenuOpen", "VFReducedMotion", "VFGraphicsPreset" } do
		player.attributes[key] = if key == "VFGraphicsPreset" then "Low" else true
		check(quality.steamRate("DeadHarbor", touch) == 0, key)
		player.attributes[key] = nil
	end
	quality.setConstrained(true)
	check(quality.steamRate("DeadHarbor", touch) == 0, "Constrained weather")
	quality.setConstrained(false)
	check(quality.steamRate("DeadHarbor", touch) == rate, "Steam resumes")
end
for i, tier in { "Low", "Medium", "High" } do
	player.attributes.VFGraphicsPreset = tier
	check(quality.quayTier() == i - 1, "surface tier " .. tier)
	check(quality.showFilm(false, true) == (i > 1), "touch pools " .. tier)
	check(quality.showFilm(true, true) == (i == 3), "touch sheen " .. tier)
	check(quality.showFilm(true, false) == (i > 1), "desktop sheen " .. tier)
	quality.setConstrained(true)
	check(quality.quayTier() <= 1 and not quality.showFilm(false, false), "budget " .. tier)
	quality.setConstrained(false)
end
player.attributes.VFGraphicsPreset = nil

-- Solve cadence: every frame near, then 30, 24 and 20 Hz tiers, then offscreen.
check(quality.showGuards("DeadHarbor", false, false), "Solo guards return after deployment")
check(not quality.showGuards(nil, false, false), "No guards during handoff")
check(not quality.showGuards("DeadHarbor", true, false), "No lobby solves")
check(not quality.showGuards("DeadHarbor", false, true), "PvP uses peer rigs")
check(not quality.showGuards("BlackoutPier", false, false), "No guard leak on map switch")
check(quality.solveInterval(0, false) == 0, "Near subject solves every frame")
check(quality.solveInterval(70, false) == 0, "70 studs still solves every frame")
check(quality.solveInterval(70.5, false) == 1 / 30, "Past 70 studs defers to 30 Hz")
check(quality.solveInterval(90, false) == 1 / 30, "90 studs stays at 30 Hz")
check(quality.solveInterval(90.5, false) == 1 / 24, "Past 90 studs defers to 24 Hz")
check(quality.solveInterval(140, false) == 1 / 24, "140 studs stays at 24 Hz")
check(quality.solveInterval(140.5, false) == 0.05, "Past 140 studs defers to 20 Hz")
check(quality.solveInterval(5000, false) == 0.05, "Very far subject stays at 20 Hz")
check(quality.solveInterval(0, true) == 0.1, "Offscreen subject waits longest")
check(quality.solveInterval(5000, true) == 0.1, "Offscreen overrides the distance tier")
local prior = -1
for distance = 0, 400, 5 do
	local interval = quality.solveInterval(distance, false)
	check(interval >= prior, "Solve interval must not speed up with distance at " .. distance)
	prior = interval
end

for _, hz in { 20, 30, 40, 60, 90, 120, 144 } do
	for _, target in { 20, 24, 30 } do
		local credit, updates = 0, 0
		for _ = 1, hz * 3 do
			local due, rest = quality.solveDue(credit, 1 / hz, 1 / target)
			credit = rest
			if due then
				updates += 1
			end
		end
		check(updates == math.min(hz, target) * 3, "distant motion cadence")
	end
end
check(quality.solveDue(0, 0.01, 0), "near actors update on every draw")
check(quality.paintVisible(18, 14, 5, 18, 40), "visible sign")
check(not quality.paintVisible(-12, 15, 5, 24, 40), "back face")
check(not quality.paintVisible(6, -21, 5, 29, 35), "behind camera")
check(not quality.paintVisible(19, 20, 5, 60, 35), "beyond distance")
check(quality.paintVisible(-1, -4, 8, 16, 0), "margin on camera crossing")
local function view(x: number, y: number, z: number, radius: number): boolean
	return quality.inView(x, y, z, radius, 2, 1, math.sqrt(5), math.sqrt(2))
end
check(view(40, 20, 20, 0), "wide lens corner")
check(view(-42, 0, 20, 2), "overlapping edge")
check(not view(70, 0, 20, 3), "off right edge")
check(not view(0, -55, 20, 3), "below camera")
check(view(0, 0, -1, 3), "camera crossing a sign")
check(quality.foregroundEdge(91.67, -1, 85) == 1, "quay blocks rear camera")
check(quality.foregroundEdge(84.02, -1, 85) == 0, "operator remains inside")
check(quality.foregroundEdge(91.67, 1, 85) == 0, "outward view")
check(quality.foregroundEdge(-105, 0.7, 100) == -1, "west edge")
check(quality.foregroundEdge(-105, 0, 100) == 0, "parallel view")
check(quality.shadowWindow(0, 1.25, 69) == 1, "shadow grace")
check(quality.shadowWindow(2, 1.25, 73) == 0, "hold shadows after recovery")
check(quality.shadowWindow(2, 1.25, 67) == 3, "sustained pressure")
check(quality.shadowWindow(3, 1.25, 75) == 3, "no oscillation")

-- Presets and the lobby gate.
player.attributes.VFGraphicsPreset = "Low"
check(quality.low(), "Low preset must be detected")
check(quality.rate(100) == 45, "Low preset cuts decorative emission")
check(not quality.lights(), "Low preset drops decorative lights")
check(quality.solveInterval(10, false) == 0, "Solve cadence must not depend on the preset")
player.attributes.VFMenuOpen = true
check(quality.menuOpen(), "Open menu must be detected")
check(quality.rate(100) == 0, "Open menu must stop decorative emission")
check(not quality.lights(), "Open menu must drop decorative lights")
player.attributes.VFMenuOpen = false
player.attributes.VFGraphicsPreset = nil
player.attributes.VFReducedMotion = true
check(quality.reduced(), "Reduced motion must be detected")
check(quality.rate(100) == 0, "Reduced motion must stop decorative emission")
check(quality.lights(), "Reduced motion keeps lights")
player.attributes.VFReducedMotion = false

-- Minimap lens footprint.
local live = quality.sceneKey("DeadHarbor", "DeadHarbor", 2)
check(live ~= "", "deployment needs scenery")
check(quality.sceneKey("TrainingFacility", "DeadHarbor", 2) == "", "practice has separate scenery")
check(quality.sceneKey(nil, "DeadHarbor", 2) == "", "leaving destroys scenery")
check(quality.sceneKey("DeadHarbor", "SectorZero", 2) ~= live, "rotation replaces scenery")
check(quality.sceneKey("DeadHarbor", "DeadHarbor", 1) ~= live, "preset replaces scenery")
check(quality.weatherPressure(0, 1.26, 26) == 1, "one slow window keeps full weather")
check(quality.weatherPressure(1, 1.26, 26) == 2, "two slow windows shed volumetrics")
check(quality.weatherPressure(1, 1.26, 57) == 0, "a recovered GPU keeps volumetrics")
check(quality.weatherPressure(1, 1.5, 45) == 0, "30 FPS is within budget")
check(quality.skyWindow(0, 1.25, 69) == 1, "One medium window is provisional")
check(quality.skyWindow(1, 1.25, 73) == 0, "58 FPS or better cancels pressure")
check(quality.skyWindow(1, 1.25, 71) == 2, "medium sustained 57 FPS first drops sky and bloom")
check(quality.skyWindow(1, 1.25, 61) == 2, "Shed costly sky before disabling lamps")
check(quality.skyWindow(2, 1.25, 75) == 2, "Stable across a performance recovery")
check(quality.skyWindow(0, 1.25, 0) == 0, "No frames cannot justify a graphics change")
check(quality.detailWindow(0, 1.25, 66) == 1, "first slow detail interval")
check(quality.detailWindow(1, 1.25, 65) == 2, "second slow detail interval")
check(quality.detailWindow(2, 1.25, 73) == 0, "interrupted pressure never latches")
check(quality.detailWindow(2, 1.25, 70) == 3, "sustained 56 FPS still misses the target")
check(quality.detailWindow(2, 1.25, 68) == 3, "three sustained misses trim decorative layers")
check(quality.detailWindow(3, 1.25, 75) == 3, "no oscillation when frame times improve")
check(quality.detailWindow(1, 1.25, 0) == 0, "no samples cannot justify reduced detail")
local pressure, good = quality.weatherWindow(1, 0, 1.5, 30)
check(pressure == 2 and good == 0, "shed only after sustained misses")
quality.setConstrained(true)
check(not quality.lights() and quality.rate(220) == 0, "cosmetic work stops on overload")
for _ = 1, 3 do
	pressure, good = quality.weatherWindow(pressure, good, 1.5, 64)
	check(pressure == 2, "short recovery cannot oscillate effects")
end
pressure, good = quality.weatherWindow(pressure, good, 1.5, 51)
check(good == 0 and pressure == 2, "reset interrupted recovery")
for _ = 1, 4 do
	pressure, good = quality.weatherWindow(pressure, good, 1.5, 64)
end
check(pressure == 0 and good == 0, "stable performance restores effects")
quality.setConstrained(false)
check(not quality.mapMoved(0.12, 2 * math.pi, 190, 115.6), "jitter and angle wrap reuse the lens")
check(quality.mapMoved(0.31, 0, 190, 115.6), "horizontal travel refreshes")
check(quality.mapMoved(0, 0.01, 190, 115.6), "turning refreshes")
local radius = quality.mapViewRadius(550, 12)
check(radius > 80 and radius < 83, "550 studs up at 12 degrees sees just over 80 studs")
check(quality.mapViewRadius(0, 12) == 0, "Zero height sees nothing")
check(quality.mapViewRadius(550, 0) == 0, "Zero field of view sees nothing")
check(quality.mapViewRadius(1100, 12) > radius, "A higher camera sees more")
check(quality.mapViewRadius(550, 24) > radius, "A wider lens sees more")

players.LocalPlayer = nil
check(quality.preset() == "Medium" and not quality.menuOpen(), "Server without a local player stays neutral")
print(string.format("Harbor quality: %d checks across solve cadence, presets, lights and lens radius", count))
