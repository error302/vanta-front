--!strict
local song = require("../src/client/menu/Breakwater")
local allowed = {
	Kick = true,
	Sub = true,
	Clap = true,
	Rim = true,
	Hat = true,
	Fifth = true,
	Third = true,
	Colour = true,
	Keys = true,
	Answer = true,
	Pickup = true,
	Bass = true,
}
local seen, distinct = {}, {}
local count, peak = 0, 0
local function frame(index: number)
	local out = {}
	song.Play(index, function(key: string, speed: number, gain: number)
		assert(allowed[key] and not out[key], "unknown or stolen channel")
		assert(speed >= 0.12 and speed < 3 and gain > 0 and gain <= 1.5, "pitch or level outside usable range")
		out[key] = tostring(speed) .. "/" .. tostring(gain)
		seen[key] = true
	end)
	return out
end
assert(song.Step * song.Length == 64, "wrong loop duration")
for index = 0, song.Length - 1 do
	local a, b = frame(index), frame(index + song.Length)
	local n = 0
	for k, v in a do
		assert(b[k] == v, "repeat changed")
		n += 1
	end
	count += n
	peak = math.max(peak, n)
	if index % 16 == 0 then
		assert(a.Kick and a.Bass and a.Colour, "downbeat lost")
		distinct[a.Bass] = true
	end
end
for key in allowed do
	assert(seen[key], key)
end
local roots = 0
for _ in distinct do
	roots += 1
end
assert(peak <= 9 and roots >= 5 and count > 600, "arrangement collapsed")
print("Breakwater 512 steps, 32 bars, 12 voices, events", count, "peak simultaneous starts", peak)
