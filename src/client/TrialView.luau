--!strict
-- Cosmetic field variants reuse the existing menu art. No part participates in gameplay queries.
local catalog = require(game.ReplicatedStorage.shared.TrialArsenal)
local finish = require(script.Parent.ArcFinish)
local sockets = require(script.Parent.ArcSockets)
local primaryVisual = require(script.Parent.FieldPrimaryVisual)
local player = game:GetService("Players").LocalPlayer
local v = Vector3.new
local cf = CFrame.new
local function metal(size: Vector3, color: string)
	local p = Instance.new("Part")
	p.Size = size
	p.Material = Enum.Material.Metal
	p.Color = Color3.fromHex(color)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

return function(model: Model, core: BasePart)
	local shell = model:FindFirstChild("TrialShell") :: MeshPart?
	local original = if shell then shell.Size else Vector3.one
	local previous, previousCode = "", -1
	local previousOpticArt: any = nil
	local optics: Folder? = nil
	local spark: Model? = nil
	local alternate: Model? = nil
	local trim: Folder? = nil
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate = 0
	smoke.Lifetime = NumberRange.new(0.21, 0.37)
	smoke.Speed = NumberRange.new(0.45, 0.92)
	smoke.Acceleration = v(0.25, 2, 0)
	smoke.Transparency = NumberSequence.new(0.84, 1)
	smoke.Size = NumberSequence.new(0.08, 0.48)
	smoke.Parent = core
	local cases = {}
	for i = 1, 6 do
		local part = metal(v(0.055, 0.018, 0.018), "CB9955")
		part.Shape = Enum.PartType.Cylinder
		part.Name = "VF_Brass"
		cases[i] = { part = part, start = -1, origin = CFrame.identity }
	end
	local index = 0
	local last: CFrame? = nil
	local x, velocity = 0, 0
	local function variant(id: string)
		local code = if id == "ar_01" then player:GetAttribute("VFArcBuild") or 0 else 1
		local variantArt = if id == "ar_01" then player:GetAttribute("VFOpticArtVariant") else nil
		if (previous == id and previousCode == code and previousOpticArt == variantArt) or not shell then
			return
		end
		previous, previousCode, previousOpticArt = id, code, variantArt
		local w = catalog.get(id)
		if w.kind == "MELEE" then
			return
		end
		if trim then
			trim:Destroy()
			trim = nil
		end
		if id == "ar_01" then
			trim = finish(model, model:GetPivot(), 1)
		end
		local handgun = w.kind == "HANDGUN"
		local selectedArt = primaryVisual.usesPreview(id)
		if alternate then
			alternate:Destroy()
			alternate = nil
		end
		if optics then
			optics:Destroy()
			optics = nil
		end
		if handgun or w.kind == "SNIPER" then
			model:SetAttribute("SightStyle", nil)
		else
			optics = sockets(model, model:GetPivot(), 1, code, id == "ar_01")
		end
		shell.Transparency = if handgun
				or selectedArt
				or (optics and optics:GetAttribute("UsesCleanDisplay") == true)
			then 1
			else 0
		if selectedArt then
			alternate = primaryVisual.create(model, id, model:GetPivot())
		end
		if handgun then
			if not spark then
				spark = require(script.Parent.SparkShell)(model)
				assert(spark, "Missing Spark model")
				spark.WorldPivot = CFrame.identity
			end
			spark:PivotTo(model:GetPivot() * cf(0, 0.16, -0.05))
			spark.Parent = model
		elseif spark then
			spark.Parent = nil
		end
		shell.Size = original
		local tip = if handgun then -0.91 else -1.55
		local bore = if handgun then 0.34 else 0.065
		if alternate then
			-- Match the existing visual feedback to the authored cosmetic extent.
			local bounds, size = alternate:GetBoundingBox()
			local localCenter = model:GetPivot():PointToObjectSpace(bounds.Position)
			tip = localCenter.Z - size.Z * 0.5
		end
		core.CFrame = model:GetPivot() * cf(0, bore, tip)
	end
	local function reset()
		last = nil
		x, velocity = 0, 0
		for _, item in cases do
			item.start = -1
			item.part.Parent = nil
		end
		smoke:Clear()
	end
	local function step(cam: Camera, id: string, dt: number, reduced: boolean)
		variant(id)
		local now = os.clock()
		for _, item in cases do
			if item.start < 0 then
				continue
			end
			local t = now - item.start
			if reduced or t > 0.24 then
				item.part.Parent = nil
				item.start = -1
			else
				item.part.CFrame = item.origin
					* cf(t * 5.2, t * 3.1 - 19 * t * t, t * 1.1)
					* CFrame.Angles(t * 22, t * 30, t * 12)
			end
		end
		local delta = if last then last:ToObjectSpace(cam.CFrame).LookVector.X else 0
		last = cam.CFrame
		if reduced or dt > 0.08 then
			x, velocity = 0, 0
			return 0
		end
		velocity -= math.clamp(delta, -0.15, 0.15) * 4
		local decay = math.exp(-18 * dt)
		local k = velocity + 18 * x
		x = (x + k * dt) * decay
		velocity = (velocity - 18 * k * dt) * decay
		return math.clamp(x, -0.055, 0.055)
	end
	local function fire()
		if not model.Parent then
			return
		end
		index = index % #cases + 1
		local item = cases[index]
		item.start = os.clock()
		item.origin = model:GetPivot() * cf(0.16, 0.08, -0.21)
		item.part.CFrame = item.origin
		item.part.Parent = workspace
		smoke:Emit(1)
	end
	return { step = step, fire = fire, reset = reset }
end
