--!strict
-- Cosmetic only. The server slot decides which hand prop can be shown.
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local prop = {}

function prop.selected(slot: string?, stowed: boolean, mode: string): string?
	if not stowed or mode == "Mantle" or mode == "Dive" or mode == "Roll" then
		return nil
	end
	return if slot == "Knife" or slot == "Baton" then slot else nil
end

function prop.pose(hand: CFrame, first: boolean): CFrame
	return hand * (if first then rot(-0.96, 0.52, 0.04) else rot(-1.3, 0, 0))
end

function prop.create()
	local blade = Instance.new("Model")
	local function piece(size: Vector3, offset: CFrame, color: string, wedge: boolean?): BasePart
		local part = if wedge then Instance.new("WedgePart") else Instance.new("Part")
		part.Anchored, part.CanTouch, part.CanQuery, part.CanCollide, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.Metal
		part.Size, part.CFrame, part.Color = size, offset, Color3.fromHex(color)
		part.Parent = blade
		return part
	end
	local grip = piece(v(0.1, 0.56, 0.12), cf(), "202A34")
	grip.Material = Enum.Material.Rubber
	grip.Name = "Grip"
	blade.PrimaryPart = grip
	piece(v(0.14, 0.06, 0.29), cf(0, 0.27, 0), "3C515E")
	piece(v(0.11, 0.05, 0.15), cf(0, 0.225, 0), "D7873B")
	piece(v(0.12, 0.066, 0.144), cf(0, -0.27, 0), "536D79")
	local facet = piece(v(0.048, 0.474, 0.094), cf(0, 0.54, 0.024), "405467")
	local mark = piece(v(0.05, 0.181, 0.012), cf(0, 0.41, 0.031), "E6A855")
	local edge = piece(v(0.046, 0.48, 0.145), cf(0, 0.54, 0), "9DAFBA")
	local tip = piece(v(0.04, 0.22, 0.145), cf(0, 0.89, 0), "9DAFBA", true)
	tip.Name = "Tip"
	local current: string? = nil
	local function show(selected: string?, palm: CFrame?, first: boolean, parent: Instance)
		if not selected or not palm then
			blade.Parent = nil
			return
		end
		if current ~= selected then
			current = selected
			local baton = selected == "Baton"
			blade.Name = "VF_" .. selected
			tip.Transparency = if baton then 1 else 0
			facet.Transparency, mark.Transparency = tip.Transparency, tip.Transparency
			edge.CFrame = grip.CFrame * cf(0, if baton then 0.735 else 0.54, 0)
			edge.Size = if baton then v(0.135, 0.87, 0.135) else v(0.046, 0.48, 0.145)
			edge.Color = Color3.fromHex(if baton then "364B59" else "9DAFBA")
		end
		blade:PivotTo(prop.pose(palm, first))
		if blade.Parent ~= parent then
			blade.Parent = parent
		end
	end
	return { model = blade, show = show }
end
return prop
