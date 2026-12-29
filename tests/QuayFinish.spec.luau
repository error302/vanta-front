-- Test the production async finish against late loads and failed image delivery.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local library = serde.decode("json", fs.readFile("src/shared/QuaySurfaces.model.json"))
local templates = {}
for _, item in library.Children do
	assert(item.ClassName == "MaterialVariant" and item.Properties.BaseMaterial == "Asphalt")
	templates[item.Name] = {
		IsA = function(_, name)
			return name == item.ClassName
		end,
		Clone = function()
			return {
				Name = item.Name,
				Destroy = function(self)
					self.Parent = nil
				end,
			}
		end,
	}
end
function library:FindFirstChild(name)
	return templates[name]
end
local tier, fail, loads = 1, "", 0
local jobs = {}
local scheduler = {
	spawn = function(fn)
		table.insert(jobs, fn)
	end,
}
local function resume()
	table.remove(jobs, 1)()
end
local services = {
	MaterialService = {
		FindFirstChild = function()
			return nil
		end,
	},
	ContentProvider = {
		PreloadAsync = function(_, probes, done)
			for _, probe in probes do
				loads += 1
				done(probe.Image, probe.Image ~= fail)
			end
		end,
	},
}
local game = {
	GetService = function(_, name)
		return services[name]
	end,
	ReplicatedStorage = { shared = {
		WaitForChild = function()
			return library
		end,
	} },
}
local factory = luau.load(
	"return function(game, script, require, task, Color3, Instance, Enum)\n"
		.. fs.readFile("src/client/QuayFinish.luau")
		.. "\nend"
)()
local bind = factory(
	game,
	{ Parent = {} },
	function()
		return {
			quayTier = function()
				return tier
			end,
		}
	end,
	scheduler,
	{
		fromRGB = function()
			return "tint"
		end,
	},
	{
		new = function()
			return { Destroy = function() end }
		end,
	},
	{ AssetFetchStatus = { Success = true } }
)
local deck = { Parent = true, Color = "base", MaterialVariant = "" }
local paint, dispose = bind(deck)
paint(false)
assert(#jobs == 0)
paint(true)
tier = 0
paint(true)
resume()
assert(loads == 0 and deck.Color == "base")
tier = 1
paint(true)
paint(true)
assert(#jobs == 1)
resume()
assert(deck.MaterialVariant == "VF_QuayWorn" and loads == 1)
tier = 2
fail = library.Children[2].Properties.NormalMap
paint(true)
resume()
assert(deck.MaterialVariant == "VF_QuayWorn" and loads == 3)
paint(true)
assert(#jobs == 0)
dispose()
assert(deck.MaterialVariant == "" and deck.Color == "base")
fail = library.Children[1].Properties.ColorMap
paint, dispose = bind(deck)
paint(true)
resume()
assert(deck.MaterialVariant == "" and deck.Color == "base")
fail = ""
paint, dispose = bind(deck)
paint(true)
resume()
assert(deck.MaterialVariant == "VF_QuayDetail")
paint(false)
assert(deck.Color == "base" and deck.MaterialVariant == "")
paint(true)
assert(#jobs == 0 and deck.MaterialVariant == "VF_QuayDetail")
dispose()
paint, dispose = bind(deck)
paint(true)
dispose()
resume()
assert(deck.MaterialVariant == "" and deck.Color == "base")
print("QuayFinish: tiers, fallback, reuse, cancellation and cleanup passed")
