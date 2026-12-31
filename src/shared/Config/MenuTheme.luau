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
	-- Translucent charcoal surfaces shared by the lobby cards and overlays.
	Glass = "10161D",
	GlassDeep = "121920",
	Overlay = "0C1117",
})

-- Shared chrome for lobby cards, page sheets and the header. One layer so
-- PLAY, LOADOUT and SETTINGS do not invent their own panel weights.
MenuTheme.Chrome = table.freeze({
	CardTransparency = 0.18,
	DeepTransparency = 0.22,
	HeaderTransparency = 0.12,
	StrokeTransparency = 0.78,
	StrokeThickness = 1,
	Radius = 2,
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
	Condensed = "RobotoCondensed",
})

-- One asset path for the condensed display face. Screens and Armory read it via
-- Components.Face instead of repeating the font path.
MenuTheme.FontAsset = table.freeze({
	Condensed = "rbxasset://fonts/families/RobotoCondensed.json",
})

MenuTheme.FontSize = table.freeze({
	Display = 42,
	Title = 28,
	Heading = 16,
	Body = 14,
	Caption = 13,
	Nav = 16,
	Button = 14,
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

-- Shared page-title header height in pixels. Grows with the accessibility
-- text scale so the title and subtitle never clip.
function MenuTheme.HeaderHeight(titleSize: number, subtitleSize: number, minimum: number?, compact: boolean?): number
	local pad = if compact then 16 else 28
	return math.max(minimum or 0, titleSize + subtitleSize + pad)
end

-- Shared chrome metrics so MenuApp, page canvases and the lobby camera
-- reserve the same header, stacked nav, margins and footer band.
export type Chrome = {
	margin: number,
	topBar: number,
	navH: number,
	contentY: number,
	bottomSafe: number,
	wide: boolean,
	short: boolean,
	stackGap: number,
}

-- Form-factor flags so PLAY, LOADOUT, SETTINGS and OPERATORS share one
-- responsive policy instead of inventing a breakpoint per page.
export type Form = {
	width: number,
	height: number,
	portrait: boolean,
	phone: boolean,
	compact: boolean,
	wide: boolean,
	short: boolean,
	tall: boolean,
	laptop: boolean,
}

function MenuTheme.Form(width: number, height: number): Form
	return {
		width = width,
		height = height,
		portrait = width < height,
		phone = width < 700,
		compact = width < 1100 or height < 520,
		wide = width >= 760,
		short = height < 420,
		tall = height >= 640,
		laptop = width >= 1100 and height >= 600,
	}
end

function MenuTheme.ChromeLayout(width: number, height: number): Chrome
	local form = MenuTheme.Form(width, height)
	local margin = math.clamp(math.round(width * 0.024), 16, 32)
	local wide = form.wide
	-- Short safe heights keep a compact stacked nav so OPERATORS and PLAY
	-- still have a usable content band after the Roblox inset.
	local short = form.short
	local topBar = math.clamp(math.round(height * 0.10), 46, 88)
	local navH = if wide then math.min(topBar, 56) else 44
	local stackGap = if short and not wide then 6 elseif short then 10 else math.max(16, margin)
	local contentY = topBar + stackGap + (if wide then 0 else navH)
	local bottomSafe = if short
		then math.max(math.round(height * 0.06), 28)
		else math.max(math.round(height * 0.08), 44)
	return {
		margin = margin,
		topBar = topBar,
		navH = navH,
		contentY = contentY,
		bottomSafe = bottomSafe,
		wide = wide,
		short = short,
		stackGap = stackGap,
	}
end

-- Keep the category strip and primary action usable even on short screens.
-- Extra room goes to the model. Only very narrow screens need a second row.
function MenuTheme.SelectionLayout(width: number, height: number)
	local columns = if width >= 520 then 8 else 4
	local rows = 8 / columns
	local canvas = math.max(height, 250 + 48 * (rows - 1))
	local gap = math.clamp(math.round(canvas * 0.012), 4, 10)
	local target = math.clamp(math.round(canvas * 0.08), 44, 60)
	local listTop = (target + gap) * (rows + 1)
	local footer = canvas - target - gap
	local status = footer - math.max(20, math.round(canvas * 0.055))
	return {
		columns = columns,
		canvas = canvas,
		gap = gap / canvas,
		target = target / canvas,
		listTop = listTop / canvas,
		tile = math.clamp(math.round(canvas * 0.15), 44, 92) / canvas,
		footer = footer / canvas,
		status = status / canvas,
	}
end

-- The core safe area already excludes gestures. On short displays use the
-- whole remaining band for the roster, leaving room for focus outlines.
function MenuTheme.PageBand(width: number, height: number, lift: number): (number, number)
	local chrome = MenuTheme.ChromeLayout(width, height)
	local small = chrome.short and width >= height
	local top = chrome.contentY - lift + (if small then 5 else 0)
	local bottom = height - (if small then 9 else chrome.bottomSafe)
	return top, math.max(top, bottom)
end

-- Pixel height of the main menu content frame for a layout. Mirrors the
-- applyLayout math in MenuApp so screens can size scroll canvases.
function MenuTheme.ContentHeight(layout: Layout): number
	local chrome = MenuTheme.ChromeLayout(layout.width, layout.height)
	return layout.height - chrome.contentY - chrome.bottomSafe
end

-- Scroll canvas height: never smaller than the viewport, and it grows with the
-- accessibility text scale so compact pages scroll instead of crushing text.
function MenuTheme.PageBodyHeight(available: number, base: number, textScale: number?): number
	local level = math.clamp(textScale or MenuTheme.TextScale.Default, MenuTheme.TextScale.Min, MenuTheme.TextScale.Max)
		/ 100
	return math.max(available, math.round(base * level))
end

-- Spacing scale in reference pixels.
MenuTheme.Space = table.freeze({
	xs = 6,
	sm = 10,
	md = 16,
	lg = 22,
	xl = 32,
	xxl = 44,
})

MenuTheme.Radius = table.freeze({
	Button = 6,
	Panel = 10,
	Tile = 8,
	Pill = 999,
})

-- Motion durations in seconds. Reduced motion shortens or removes each one.
MenuTheme.Motion = table.freeze({
	Intro = 1.55,
	IntroReduced = 0.22,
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
	local chrome = MenuTheme.ChromeLayout(safeW, safeH)
	local navWidth = if compact then 0 else math.round(226 * scale)
	return {
		width = safeW,
		height = safeH,
		scale = scale,
		compact = compact,
		topBar = chrome.topBar,
		navWidth = navWidth,
		padding = math.max(chrome.margin, math.round((if compact then 16 else 28) * scale)),
		columns = if compact then 2 else if safeW >= 1500 then 3 else 2,
	}
end

-- Playlist selection view fit inside the persistent navbar content frame.
-- Pure math so compact, desktop and large viewports share one responsive cap.
export type PlaylistFit = {
	width: number,
	height: number,
	pad: number,
	headerHeight: number,
	backWidth: number,
	backHeight: number,
	bodyHeight: number,
	selectorHeight: number,
	locationWidth: number,
	locationHeight: number,
	locationGap: number,
	modeColumns: number,
	modeWidth: number,
	modeHeight: number,
	modeGap: number,
	galleryColumns: number,
	galleryGap: number,
	cardWidth: number,
	visualHeight: number,
	cardHeight: number,
	galleryHeight: number,
	gap: number,
	totalHeight: number,
	scrolls: boolean,
}

-- Leave room for the mode glyph and prioritise the action over repeating
-- the heading. Disabled and vote states always replace the objective.
function MenuTheme.ModeDetail(width: number, objective: string, short: string, disabled: boolean, vote: boolean): string
	if disabled then
		return "UNAVAILABLE"
	elseif vote then
		return "JOIN VOTE"
	elseif width >= 268 then
		return objective
	end
	return short
end

-- Compact selector + map gallery fit inside the persistent navbar content
-- frame. Pure math so the first screen shows every original map without
-- scrolling at 1251x484 and 873x484, and narrow viewports can scroll.
function MenuTheme.PlaylistLayout(width: number, height: number, mapCount: number?): PlaylistFit
	local w = math.max(1, math.floor(width))
	local h = math.max(1, math.floor(height))
	local pad = if w < 700 then 12 else 16
	local backHeight = 44
	local backWidth = 88
	local headerHeight = 50
	local innerW = math.max(1, w - 2 * pad - 4)
	local gap = 8
	local locationGap = 10
	local modeGap = 6
	local locationHeight = if w < 700 then 52 else 64
	local modeHeight = if w < 700 or h < 360 then 54 else math.clamp(math.floor(h * 0.20), 68, 108)
	local locationWidth = math.floor((innerW - locationGap) / 2)
	local modeColumns = if innerW >= 660 then 3 elseif innerW >= 280 then 2 else 1
	local modeWidth = math.floor((innerW - modeGap * (modeColumns - 1)) / modeColumns)
	local modeRows = math.ceil(6 / modeColumns)
	local selectorHeight = locationHeight + 30 + modeRows * modeHeight + (modeRows - 1) * modeGap
	local galleryGap = 10
	local count = math.max(1, mapCount or 5)
	local galleryColumns = math.min(count, if innerW >= 720 then 5 elseif innerW >= 480 then 3 elseif innerW >= 280 then 2 else 1)
	local cardWidth = math.max(96, math.floor((innerW - galleryGap * (galleryColumns - 1)) / galleryColumns))
	local visualHeight = math.clamp(math.floor((cardWidth - 2) * (if h > 460 and innerW > 800 then 0.88 else 9 / 16)), 48, 260)
	local cardHeight = visualHeight + 46
	local galleryRows = math.ceil(count / galleryColumns)
	local galleryHeight = galleryRows * cardHeight + (galleryRows - 1) * galleryGap
	local sectionHeight = 22
	local totalHeight = math.max(selectorHeight, sectionHeight + gap + galleryHeight)
	local bodyHeight = h - headerHeight
	return {
		width = w,
		height = h,
		pad = pad,
		headerHeight = headerHeight,
		backWidth = backWidth,
		backHeight = backHeight,
		bodyHeight = bodyHeight,
		selectorHeight = selectorHeight,
		locationWidth = locationWidth,
		locationHeight = locationHeight,
		locationGap = locationGap,
		modeColumns = modeColumns,
		modeWidth = modeWidth,
		modeHeight = modeHeight,
		modeGap = modeGap,
		galleryColumns = galleryColumns,
		galleryGap = galleryGap,
		cardWidth = cardWidth,
		visualHeight = visualHeight,
		cardHeight = cardHeight,
		galleryHeight = galleryHeight,
		gap = gap,
		totalHeight = totalHeight,
		scrolls = totalHeight + 16 > bodyHeight,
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
