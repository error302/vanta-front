--!strict
-- MENU-01 design tokens. Pure data and layout math so Lune can test it.
-- Colours are hex strings; the client converts them with Color3.fromHex.
export type Insets = { top: number?, bottom: number?, left: number?, right: number? }
export type Layout = {
	width: number,
	height: number,
	scale: number,
	compact: boolean,
	topBar: number,
	navWidth: number,
	padding: number,
	columns: number,
}

local MenuTheme = {}

MenuTheme.Version = 1

-- Palette. Deep graphite base, amber action accent, cyan instrument accent.
MenuTheme.Color = table.freeze({
	Void = "0C1016",
	Backdrop = "12161B",
	Panel = "202833",
	Raised = "20262E",
	Steel = "87929D",
	Line = "414954",
	Signal = "E53946",
	Ink = "05080E",
	Text = "EEF1F5",
	Muted = "9FB1C6",
	-- Dim is still text (hints, briefs), so it clears 4.5:1 on Panel and Raised.
	Dim = "7C90A5",
	Amber = "F1B65C",
	AmberDeep = "7A4A12",
	Cyan = "40B8C8",
	CyanDeep = "124B5A",
	Red = "FF5D5D",
	Green = "5FE3A1",
	Lumen = "F1B65C",
	Vanta = "40B8C8",
})

-- Status is never carried by colour alone: every use pairs one of these with a
-- text label (ACTIVE, EQUIPPED, LOCKED, x / y). The alternate palette keeps the
-- labels and swaps the hues that collapse under common colour-vision
-- deficiencies: green becomes cyan and red becomes white. Amber and the
-- neutral dim are unchanged because they stay readable in both palettes.
function MenuTheme.StatusColor(kind: string, colorblind: boolean?): string
	if kind == "Positive" then
		return if colorblind then MenuTheme.Color.Cyan else MenuTheme.Color.Green
	elseif kind == "Warning" then
		return MenuTheme.Color.Amber
	elseif kind == "Negative" then
		return if colorblind then MenuTheme.Color.Text else MenuTheme.Color.Red
	end
	return MenuTheme.Color.Dim
end

-- Typography scale at 1920x1080 reference. Multiply by Layout.scale.
MenuTheme.Font = table.freeze({
	Display = "GothamBlack",
	Heading = "GothamBold",
	Body = "Gotham",
	Mono = "Code",
})

MenuTheme.FontSize = table.freeze({
	Display = 40,
	Title = 24,
	Heading = 15,
	Body = 13,
	Caption = 10,
	Nav = 14,
	Button = 12,
})

-- Accessibility text scale in percent. Session-only until the persistence
-- service (M7-01) stores settings.
MenuTheme.TextScale = table.freeze({
	Default = 100,
	Min = 100,
	Max = 130,
	Step = 15,
	Options = table.freeze({ 100, 115, 130 }),
})

-- Menu text size for a reference size: layout scale (never below 0.76), then
-- the accessibility text scale, then a readable minimum. Pure so Lune tests it.
function MenuTheme.TextSize(base: number, layoutScale: number, textScale: number?, minimum: number?): number
	local level = math.clamp(textScale or MenuTheme.TextScale.Default, MenuTheme.TextScale.Min, MenuTheme.TextScale.Max)
		/ 100
	return math.max(minimum or 11, math.round(base * math.max(0.76, layoutScale) * level))
end

-- Spacing scale in reference pixels.
MenuTheme.Space = table.freeze({
	xs = 4,
	sm = 8,
	md = 12,
	lg = 18,
	xl = 26,
	xxl = 40,
})

MenuTheme.Radius = table.freeze({
	Button = 6,
	Panel = 10,
	Tile = 8,
	Pill = 999,
})

-- Motion durations in seconds. Reduced motion shortens or removes each one.
MenuTheme.Motion = table.freeze({
	Intro = 2.4,
	IntroReduced = 0.45,
	IntroFade = 0.4,
	LoadingFade = 0.5,
	ScreenSwitch = 0.18,
	Deploy = 0.12,
	IdleCycle = 7.5,
	InspectCycle = 7.5,
	CameraDrift = 26,
	CardRise = 0.24,
})

-- Loading timeouts in seconds. Deploy matches the MENU-07 8 s failure check.
MenuTheme.Timeout = table.freeze({
	Startup = 14,
	Deploy = 8,
})

-- Verified test viewports from the brief and the M1-04-H device captures.
MenuTheme.Viewports = table.freeze({
	Desktop = table.freeze({ width = 1920, height = 1080 }),
	Laptop = table.freeze({ width = 1366, height = 768 }),
	MobileLandscape = table.freeze({ width = 844, height = 390 }),
	NotchedLandscape = table.freeze({ width = 873, height = 401 }),
})

-- Reference canvas used by the scale factor.
MenuTheme.ReferenceWidth = 1600
MenuTheme.ReferenceHeight = 900

function MenuTheme.Layout(width: number, height: number, insets: Insets?): Layout
	local top = if insets and insets.top then insets.top else 0
	local bottom = if insets and insets.bottom then insets.bottom else 0
	local left = if insets and insets.left then insets.left else 0
	local right = if insets and insets.right then insets.right else 0
	local safeW = math.max(320, width - left - right)
	local safeH = math.max(200, height - top - bottom)
	local scale = math.clamp(math.min(safeW / MenuTheme.ReferenceWidth, safeH / MenuTheme.ReferenceHeight), 0.45, 1.25)
	local compact = safeW < 1100 or safeH < 520
	local topBar = math.max(40, math.round(52 * scale))
	local navWidth = if compact then 0 else math.round(226 * scale)
	return {
		width = safeW,
		height = safeH,
		scale = scale,
		compact = compact,
		topBar = topBar,
		navWidth = navWidth,
		padding = math.round((if compact then 14 else 26) * scale),
		columns = if compact then 2 else if safeW >= 1500 then 3 else 2,
	}
end

-- Alpha helper for staggered entrance. Returns 0..1, always 1 at or after duration.
function MenuTheme.Ease(elapsed: number, start: number, duration: number): number
	if duration <= 0 then
		return if elapsed >= start then 1 else 0
	end
	local u = math.clamp((elapsed - start) / duration, 0, 1)
	return u * u * (3 - 2 * u)
end

return table.freeze(MenuTheme)
