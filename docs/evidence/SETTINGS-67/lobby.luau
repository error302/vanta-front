-- Arithmetic from the real PLAY rebuild. No Studio layout, rendering or measured insets.
local fs, load = require("@lune/fs"), require("@lune/luau").load
local dir = require("@lune/process").args[1] or "src/client/menu"
local theme = require("../../../src/shared/Config/MenuTheme")
local layout = require("../../../src/shared/MobileLayout")
local fit = require("../../../src/shared/DestinationLayout")
local data = require("../../../src/shared/MenuData")
local source = fs.readFile(dir .. "/Screens.luau"):gsub("\r", "")
local function chunk(a, b)
	local i = assert(source:find(a, 1, true), a)
	local j = assert(source:find(b, i + #a, true), b)
	return source:sub(i, j - 1)
end
local assemble = load(
	"return function(w,h,canvasH,compact,small,squadCount,replay,phoneLobby)\n"
		.. chunk("local stacked = w < 620", "local phoneLobby =")
		.. chunk("local panelTop = if phoneLobby", "local replay =")
		.. chunk("local deployH = if phoneLobby", "local fit = require(shared.DestinationLayout)")
		.. chunk("local dock = fit(w, h", "local briefingPhoto =")
		.. chunk("local rosterRoom = briefingY", "local social = Components.Frame(")
		.. chunk("local leftW = if w >= 900", "local challengeButton = Components.Button(")
		.. "return panelTop, socialH, briefingY, briefingH, h-marginB-deployH,deployH,challengeY,challengeH,inviteH end",
	{ environment = { fit = fit, MenuData = data } }
)()
local failed = 0
for _, size in
	{
		{ 479, 191, 58 },
		{ 542, 316, 58 },
		{ 677, 280, 58 },
		{ 677, 338, 36 },
		{ 844, 390, 58 },
		{ 1251, 484, 58 },
		{
			1920,
			1080,
			58,
		},
	}
do
	local w, h, inset = table.unpack(size)
	local lift = layout.lobbyLift(w, h, inset, w - 164)
	local chrome = theme.ChromeLayout(w, h)
	local canvas = theme.Layout(w, h, nil)
	local phone = canvas.height < 450
	local contentH = h - chrome.contentY + lift - (if phone then 8 else chrome.bottomSafe)
	local small = if canvas.height < 570 then 12 else math.max(15, theme.TextSize(13, canvas.scale, 100))
	local top, social, mapY, mapH, deployY, deployH, challengeY, challengeH, invite =
		assemble(w - 2 * chrome.margin, contentH, canvas.height, canvas.height < 570, small, 4, false, phone)
	print(
		string.format(
			"%dx%d lift %d content %d squad %d..%d map %d..%d deploy %d..%d challenges %d..%d invite %d",
			w,
			h,
			lift,
			contentH,
			top,
			top + social,
			mapY,
			mapY + mapH,
			deployY,
			deployY + deployH,
			challengeY,
			challengeY + challengeH,
			invite
		)
	)
	if mapY < top + social or deployY < mapY + mapH then
		failed += 1
	end
	if phone then
		assert(
			top == 2
				and challengeY == 2
				and challengeH <= 82
				and mapH >= 44
				and mapH <= 52
				and deployH == 44
				and invite >= 44,
			"compact layout"
		)
	end
end
assert(failed == 0, "right rail overlaps on " .. failed .. " layouts")
