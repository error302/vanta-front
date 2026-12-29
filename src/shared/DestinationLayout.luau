--!strict
-- Coordinates inside PLAY's safe, scaled content frame, below navigation.
local function layout(w: number, h: number, bottom: number, deploy: number, replay: boolean, font: number)
	local x = math.floor(w * 0.02)
	local portrait = w < h and w < 620
	local receipt = if not replay then 0 elseif portrait then 128 + bottom else 70
	local room = h - receipt - deploy - bottom - 10
	local stack = room >= 90 and w >= 350
	local gap = if stack then 6 else 0
	local width = math.min(if stack then 320 else 296,
		math.max(math.min(172, math.floor(w * 0.46)), math.floor(w * (if portrait then 0.46 elseif w < 720 then 0.37 else 0.26))))
	local available = math.max(44, h - receipt - (if stack then deploy + bottom + gap else 4))
	local line = math.clamp(font, 11, if width < 210 then 13 else 17)
	local details = math.min(available, line * 3 + 18)
	local photo = math.min(available - details, math.round(width * 0.34))
	local height = details + photo
	return { x=x, width=width, height=height, photo=photo, line=line, stack=stack,
		y=if stack then h-bottom-deploy-gap-height-receipt else math.max(0, h-receipt-height-2) }
end
return layout
