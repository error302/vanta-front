--!strict
-- DEV_ONLY visual variants reuse the local shell. None of these parts participate in queries.
local catalog = require(game.ReplicatedStorage.shared.TrialArsenal)
local finish = require(script.Parent.ArcFinish)
local sockets = require(script.Parent.ArcSockets)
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
	local optics: Folder? = nil
	local spark: Model? = nil
	local trim: Folder? = nil
	local pieces: { BasePart } = {}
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
		if (previous == id and previousCode == code) or not shell then
			return
		end
		previous, previousCode = id, code
		local w = catalog.get(id)
		if w.kind == "MELEE" then
			return
		end
		for _, p in pieces do
			p:Destroy()
		end
		table.clear(pieces)
		local function add(size: Vector3, offset: CFrame, color: string, round: boolean?)
			local p = metal(size, color)
			if round then
				p.Shape = Enum.PartType.Cylinder
			end
			p.CFrame = model:GetPivot() * offset
			p.Parent = model
			table.insert(pieces, p)
		end
		if trim then
			trim:Destroy()
			trim = nil
		end
		if id == "ar_01" then
			trim = finish(model, model:GetPivot(), 1)
		end
		local handgun = w.kind == "HANDGUN"
		if optics then
			optics:Destroy()
			optics = nil
		end
		if handgun then
			model:SetAttribute("SightStyle", nil)
		else
			optics = sockets(model, model:GetPivot(), 1, code)
		end
		shell.Transparency = if handgun then 1 else 0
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
		local length = if w.kind == "SMG" then 0.75 elseif w.kind == "SNIPER" then 1.16 else 1
		shell.Size = original * v(1, 1, length)
		local tip = if handgun then -0.91 else -0.1627 - 1.3873 * length
		local bore = if handgun then 0.34 else 0.065
		if w.kind == "LMG" then
			add(v(0.39, 0.52, 0.52), cf(0, -0.32, -0.45), "30383D", true)
		elseif w.kind == "SNIPER" then
			add(v(0.65, 0.28, 0.28), cf(0, 0.32, -0.22) * CFrame.Angles(0, math.pi / 2, 0), "212B32", true)
		elseif w.kind == "SHOTGUN" then
			for i = 1, 6 do
				add(v(0.27, 0.25, 0.055), cf(0, -0.08, -0.78 - i * 0.071), "34393A")
			end
		end
		if w.quiet then
			add(v(0.35, 0.16, 0.16), cf(0, bore, tip - 0.15) * CFrame.Angles(0, math.pi / 2, 0), "20262C", true)
			tip -= 0.325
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
