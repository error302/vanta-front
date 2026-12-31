-- Compare the actual default View/Focus and Focus/Reload tap rectangles.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local dir = require("@lune/process").args[1] or "src/shared"
local layout = luau.load(fs.readFile(dir .. "/MobileLayout.luau"))()
local checks, crossed, maxOverlap = 0, 0, 0
for w = 479, 960 do
	for _, h in { 305, 320, 338, 374, 390, 429 } do
		local fit = layout.fit(w, h, false)
		local s = fit.scale
		local function rect(name)
			local x, y, d, wide = table.unpack(fit.controls[name])
			local height = if wide then math.max(42, math.ceil(44 / s)) else d
			if wide and layout.wideHeight then
				assert(layout.wideHeight(h, s) == height, "button height drift")
			end
			local midX = (if x < 0 then w else 0) + x * s
			local midY = (if y < 0 then h else 0) + y * s
			return midX - d * s / 2, midY - height * s / 2, midX + d * s / 2, midY + height * s / 2
		end
		local l, t, r, b = rect("FOCUS")
		for _, name in { "View", "Reload" } do
			local x, y, z, v = rect(name)
			local dx, dy = math.min(r, z) - math.max(l, x), math.min(b, v) - math.max(t, y)
			local area = math.max(0, dx) * math.max(0, dy)
			checks += 1
			if area > 0.0001 then
				crossed += 1
				maxOverlap = math.max(maxOverlap, area)
			end
			if name == "View" and w == 542 and h == 374 then
				print(string.format("542x374 signed intersection %.2f x %.2f px", dx, dy))
			end
		end
	end
end
print(string.format("%d pairs, %d overlaps, largest %.2f px^2", checks, crossed, maxOverlap))
assert(crossed == 0, "touch obstruction")
