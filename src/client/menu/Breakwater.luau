--!strict
-- Breakwater, original Vanta lobby score. One 64-second cycle.
-- Each voice receives (pool lane, playback ratio, gain). No per-tick tables.
local step = 60 / (120 * 4)
local length = 32 * 16
local pitch: { [number]: number } = {}
for midi = 26, 88 do
	pitch[midi] = 2 ^ ((midi - 67) / 12) -- measured G4 centre of volume_slider
end

-- Bass, fifth, third, extension. The two turnarounds resolve differently.
local harmony = {
	{ 38, 57, 66, 76 },
	{ 45, 64, 73, 71 },
	{ 47, 66, 74, 73 },
	{ 43, 62, 71, 69 },
	{ 38, 57, 66, 71 },
	{ 42, 61, 69, 76 },
	{ 43, 62, 71, 78 },
	{ 45, 64, 74, 71 },
}
local hook: { { [number]: number } } = {
	{ [2] = 69, [5] = 74, [7] = 76, [10] = 78, [14] = 73 },
	{ [1] = 76, [6] = 73, [9] = 69 },
	{ [3] = 66, [6] = 71, [8] = 73, [11] = 74, [14] = 78 },
	{ [1] = 76, [4] = 74, [10] = 71 },
	{ [2] = 69, [5] = 74, [8] = 78, [11] = 81, [15] = 78 },
	{ [2] = 76, [5] = 73, [9] = 69, [12] = 73 },
	{ [1] = 71, [4] = 74, [7] = 78, [12] = 76 },
	{ [0] = 73, [3] = 71, [6] = 69, [13] = 64, [15] = 69 },
}
type Emit = (string, number, number) -> ()
local function play(tick: number, emit: Emit)
	local slot = tick % length
	local bar, t = slot // 16, slot % 16
	local i = bar % 8 + 1
	local chord = harmony[i]
	local open = bar < 4
	local lift = bar >= 16 and bar < 28
	local breakBar = bar == 15 or bar == 31
	if breakBar and t >= 12 then
		if t == 14 then
			emit("Pickup", pitch[69], 0.21)
		end
		return
	end
	if t == 0 or t == 10 or (not open and t == 6 and i % 2 == 0) or (lift and t == 14) then
		emit("Kick", 0.99, if t == 0 then 1.44 else 1.15)
		emit("Sub", pitch[35], if t == 0 then 0.59 else 0.44)
	end
	if t == 0 or t == 7 or (t == 11 and i % 2 == 1) or (t == 14 and i % 2 == 0) then
		local tone = if t == 7 then chord[1] + 12 elseif t == 14 then harmony[i % 8 + 1][1] else chord[1]
		emit("Bass", pitch[tone], if t == 0 then 0.74 else 0.54)
	end
	if t == 0 or t == 6 or (t == 12 and lift) then
		local weight = if t == 0 then 1 else 0.65
		emit("Fifth", pitch[chord[2]], 0.22 * weight)
		emit("Third", pitch[chord[3] - 12], 0.235 * weight)
		if t == 0 then
			emit("Colour", pitch[chord[4] - 12], 0.19)
		end
	end
	if (t == 4 or t == 12) and (not open or t == 12) then
		emit("Clap", if t == 4 then 1.28 else 1.17, 1.01)
		emit("Rim", 0.82, 0.36)
	end
	if t % 4 == 2 or (lift and (t == 5 or t == 13 or t == 15)) or (breakBar and t % 2 == 0) then
		emit("Hat", if t % 4 == 2 then 1.84 else 2.28, if t % 4 == 2 then 0.15 else 0.076)
	end
	local note = hook[i][t]
	if note and (bar < 8 or lift or (bar >= 12 and i % 2 == 1)) then
		emit(if t % 2 == 0 then "Keys" else "Answer", pitch[note], 0.29)
		if lift and t % 3 == 1 then
			emit("Pickup", pitch[note - 12], 0.17)
		end
	end
end

return table.freeze({ Step = step, Length = length, Play = play })
