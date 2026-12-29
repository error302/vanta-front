-- Exercise the existing cosmetic preview builder plus field adapter.
-- Roblox rendering and the live character pose remain Studio gates.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local catalog = require("../src/shared/TrialArsenal")
local I = rb.Instance.new
local storage = I("Folder")
storage.Name = "ReplicatedStorage"
local shared = I("Folder")
shared.Name, shared.Parent = "shared", storage
local config = I("Folder")
config.Name, config.Parent = "Config", shared
local menuTheme = I("ModuleScript")
menuTheme.Name, menuTheme.Parent = "MenuTheme", config
local trial = I("ModuleScript")
trial.Name, trial.Parent = "TrialArsenal", shared
local art = I("Folder")
art.Name, art.Parent = "VF_Cyber", storage
local arc = I("Folder")
arc.Name, arc.Parent = "CyberArc", art
local mesh = I("MeshPart")
mesh.Name, mesh.Parent = "ARC7", arc
mesh.Size = rb.Vector3.new(1, 1, 3)
local env = table.clone(rb)
local sharedProxy = {
	TrialArsenal = trial,
	WaitForChild = function(_, name)
		assert(name == "Config")
		return { WaitForChild = function(_, child) assert(child == "MenuTheme"); return menuTheme end }
	end,
}
local storageProxy = {
	shared = sharedProxy,
	WaitForChild = function(_, name) assert(name == "shared"); return sharedProxy end,
	FindFirstChild = function(_, name) return storage:FindFirstChild(name) end,
}
env.game = { GetService = function() return storageProxy end }
env.script = { Parent = { Parent = { SurfaceFinish = "SurfaceFinish", SparkShell = "SparkShell", ArcSockets = "ArcSockets" } } }
env.require = function(ref)
	if ref == trial then return catalog end
	if ref == menuTheme then return {} end
	if ref == "SurfaceFinish" then return function() end end
	if ref == "SparkShell" or ref == "ArcSockets" then return function() error("Unexpected helper use") end end
	error("Unexpected require")
end
local preview = load(fs.readFile("src/client/menu/WeaponPreview.luau"), { environment = env })()
local parent = I("Folder")
local counts = 0
for _, id in catalog.order do
	local w = catalog.get(id)
	if w.kind == "MELEE" or w.kind == "HANDGUN" or id == "ar_01" then continue end
	local model = preview.primary(parent, id, 0)
	assert(model:GetAttribute("WeaponId") == id)
	if w.kind == "SNIPER" then
		assert(not model:FindFirstChild("ARC7"), "Sniper must use existing Zenith art, not ARC mesh")
		assert(model:FindFirstChild("Optic"), "Selected preview has its own cosmetic optic")
	elseif w.kind == "LMG" then
		assert(model:FindFirstChild("Drum"))
	elseif w.kind == "SHOTGUN" then
		assert(model:FindFirstChild("Rib"))
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			assert(part.Anchored and not part.CanQuery and not part.CanTouch and not part.CanCollide)
		end
	end
	model:Destroy()
	counts += 1
end
-- Model methods are Studio-owned. Stub just the adapter boundary to verify
-- selection, art reuse, and visual mounting without pretending to render.
local called, last
local adapterEnv = { game = { ReplicatedStorage = { shared = { TrialArsenal = catalog } } }, script = { Parent = { menu = { WeaponPreview = "Preview" } } } }
adapterEnv.require = function(ref)
	if ref == catalog then return catalog end
	assert(ref == "Preview")
	return { primary = function(owner, id, code)
		called = { owner, id, code }
		last = {}
		function last:ScaleTo(scale) self.scale = scale end
		function last:PivotTo(pivot) self.pivot = pivot end
		return last
	end }
end
local adapter = load(fs.readFile("src/client/FieldPrimaryVisual.luau"), { environment = adapterEnv })()
for _, id in catalog.order do
	local w = catalog.get(id)
	local expected = id ~= "ar_01" and w.kind ~= "MELEE" and w.kind ~= "HANDGUN"
	assert(adapter.usesPreview(id) == expected)
	if expected then
		local pivot = rb.CFrame.new(0, 1, 2)
		assert(adapter.create(parent, id, pivot) == last)
		assert(called[1] == parent and called[2] == id and called[3] == 0)
		assert(last.Name == "VF_FieldPrimary" and last.pivot == pivot and last.scale == 1 / 1.32)
	end
end
assert(not adapter.usesPreview("invalid") and not adapter.usesPreview(nil))
print("Field primary visual: " .. counts .. " alternate primaries, correct art identity and cosmetic-only flags passed")
