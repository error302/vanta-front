-- Exercise the production cosmetic builders with real Luau and Roblox data types.
local rb = require("@lune/roblox")
local fs, load = require("@lune/fs"), require("@lune/luau").load
local arc = require("../src/shared/ArcBuild")
local function module(name)
	local env = table.clone(rb)
	-- Factory fallback with no imported optic templates in the local fixture.
	env.game = {
		Players = { LocalPlayer = rb.Instance.new("Player") },
		ReplicatedStorage = {
			shared = { ArcBuild = arc },
			FindFirstChild = function(_, key)
				assert(key == "VF_ARC7_CleanVisual" or key == "VF_Optic_Art_01", key)
				return nil
			end,
		},
	}
	env.require = function(ref)
		assert(ref == arc, "unexpected dependency")
		return arc
	end
	return load(fs.readFile("src/client/" .. name .. ".luau"), { environment = env })()
end
local I, C = rb.Instance.new, rb.CFrame
local function safe(p)
	assert(p.Anchored and not p.CanTouch and not p.CanQuery and not p.CanCollide, p.Name)
end
local finish, socket, spark = module("ArcFinish"), module("ArcSockets"), module("SparkShell")
local glove, tone = module("FieldGloves"), module("SurfaceFinish")
local sample = I("MeshPart")
for name, material in { ARC7 = "Metal", RightHand = "Leather", LeftFoot = "Leather", UpperTorso = "Fabric" } do
	sample.Name = name
	sample.TextureID = "rbxassetid://89295409929553"
	tone(sample, nil)
	assert(
		sample.Material.Name == material and sample.TextureID == "rbxassetid://89295409929553",
		"legacy UV or material lost"
	)
end
local library = I("Folder")
local templates = I("Folder")
templates.Name, templates.Parent = "Finishes", library
local template = I("SurfaceAppearance")
template.Name, template.Parent = "CyberZero", templates
tone(sample, library)
assert(not sample:FindFirstChildOfClass("SurfaceAppearance"), "unapproved surface")
template:SetAttribute("VFApproved", true)
tone(sample, library)
local skin = sample:FindFirstChildOfClass("SurfaceAppearance")
tone(sample, library)
assert(
	skin and skin ~= template and #sample:GetChildren() == 1 and skin.Parent == sample,
	"surface was duplicated or replaced"
)
local field, preview = I("Model"), I("Model")
local mount = C.new(2, 3, 4) * C.Angles(0.64, 0.75, 0.12)
local names = { "Optic", "Barrel", "Muzzle", "Underbarrel", "Magazine", "Stock" }
for _, code in { 0, 1, 2, 3, 6, 9, 18, 27, 54, 81, 162, 243, 486, 364, 728 } do
	local one = socket(field, C.identity, 1, code)
	local two = socket(preview, mount, 1.32, code)
	local other = two:GetChildren()
	assert(#other == #one:GetChildren() and #other <= 22, "socket count mismatch")
	assert((one:FindFirstChild("SightLens") ~= nil) == (arc.choice(code, 1) > 0), "wrong lens state")
	for i, name in names do
		assert((one:FindFirstChild(name) ~= nil) == (i == 1 or arc.choice(code, i) > 0), name)
	end
	for i, p in one:GetChildren() do
		safe(p)
		assert(
			(p.CFrame.Position * 1.32 - mount:PointToObjectSpace(other[i].CFrame.Position)).Magnitude < 0.0001,
			"preview position mismatch"
		)
		assert((p.Size * 1.32 - other[i].Size).Magnitude < 0.0001, "preview size mismatch")
		local localEye = p.CFrame:PointToObjectSpace(rb.Vector3.new(0, 0.64, 0.19))
		assert(
			p.Name == "SightLens" or math.abs(localEye.X) > p.Size.X / 2 or math.abs(localEye.Y) > p.Size.Y / 2,
			p.Name
		)
	end
	one:Destroy()
	two:Destroy()
end
local pistol = spark(field)
assert(
	#pistol:GetChildren() <= 36 and pistol:FindFirstChild("Sight") and not pistol:FindFirstChild("SightLens"),
	"sidearm housing"
)
for _, p in pistol:GetChildren() do
	safe(p)
end
for _, side in { -1, 1 } do
	local hand = glove.make(side)
	assert(hand.PrimaryPart.Name == "Palm" and #hand:GetChildren() <= 15, "hand pivot")
	for _, p in hand:GetChildren() do
		safe(p)
		assert(p:FindFirstChildOfClass("SpecialMesh"), "missing contour")
	end
end
local portraitSource = I("Model")
local face = I("MeshPart")
face.Name, face.MeshId, face.TextureID, face.Parent =
	"Head", "rbxassetid://133357395561241", "rbxassetid://89295409929553", portraitSource
local actual = I("Model")
local faceParts, faceFrames, faceBones = {}, {}, {}
local portraitFace = module("ZeroShell")(faceParts, faceFrames, faceBones, portraitSource)
portraitFace.Parent = actual
module("ZeroGear")(actual, faceParts, faceFrames, faceBones)
assert(
	portraitFace ~= face and portraitFace:GetAttribute("VFCyberFace") and portraitFace.TextureID == face.TextureID,
	"imported ZERO face"
)
assert(not actual:FindFirstChild("Cushion") and not portraitFace:FindFirstChild("Cowl"), "helmet components overlap")
for i, part in faceParts do
	safe(part)
	assert(faceFrames[i] and faceBones[i], "head rig binding")
end
local rig = I("Model")
local parts, offsets, bones = {}, {}, {}
local head = module("ZeroShell")(parts, offsets, bones)
head.Parent = rig
assert(head:FindFirstChild("Visor") and #parts <= 33, tostring(#parts))
module("ZeroGear")(rig, parts, offsets, bones)
assert(#parts == #offsets and #parts == #bones and #parts < 142, "kit rig budget")
for i, p in parts do
	safe(p)
	assert(offsets[i].Position.Magnitude < 6.3 and bones[i] ~= "", "invalid bind offset")
	p.CFrame = offsets[i]
end
assert(rig.Harness.Material.Name == "Fabric" and rig.Cushion.Material.Name == "Rubber", "material roles")
print("ARC-7 sockets, Spark, glove pivots, ZERO layers, tint and approval gates passed", #parts)
if require("@lune/process").args[1] == "export" then
	local function pack(model)
		local list = {}
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				local mesh = p:FindFirstChildOfClass("SpecialMesh")
				local shape = if mesh then "Mesh" .. mesh.MeshType.Name else p.Shape.Name
				table.insert(list, {
					p.Name,
					{ p.Size.X, p.Size.Y, p.Size.Z },
					{ p.CFrame:GetComponents() },
					p.Color:ToHex(),
					p.Material.Name,
					shape,
				})
			end
		end
		return list
	end
	local rifle = I("Model")
	finish(rifle, C.identity, 1)
	socket(rifle, C.identity, 1, 1)
	local out = { CyberZero = pack(rig), ARC7 = pack(rifle), Spark = pack(pistol) }
	local folder = "local-work/ART-15"
	if not fs.isDir(folder) then
		fs.writeDir(folder)
	end
	fs.writeFile(folder .. "/parts.json", require("@lune/serde").encode("json", out))
end
