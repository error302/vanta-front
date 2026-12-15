--!strict
-- Versioned remote contracts. This registry only describes remotes; creating
-- RemoteInstances and handling payloads belongs to the tickets that need them.
-- It is pure Luau (no Roblox APIs) so contracts can be tested with Lune.
--
-- Feature validation intentionally mirrors Config/FeatureFlags.Names; the
-- config spec asserts the two lists stay in sync. Consolidating them behind
-- an Instance/file dual require is deferred to avoid a Lune/Roblox require
-- mismatch in this foundation slice.

export type RemoteDirection = "ClientToServer" | "ServerToClient"
export type RemoteClassName = "RemoteEvent" | "RemoteFunction" | "UnreliableRemoteEvent"

export type RemoteDefinition = {
	Id: string,
	Name: string,
	Direction: RemoteDirection,
	ClassName: RemoteClassName,
	SchemaVersion: number,
	Feature: string?,
}

export type RemoteRegistry = {
	_byId: { [string]: RemoteDefinition },
	_byName: { [string]: RemoteDefinition },
	Register: (self: RemoteRegistry, definition: RemoteDefinition) -> (),
	GetById: (self: RemoteRegistry, id: string) -> RemoteDefinition?,
	GetByName: (self: RemoteRegistry, name: string) -> RemoteDefinition?,
	List: (self: RemoteRegistry) -> { RemoteDefinition },
	Count: (self: RemoteRegistry) -> number,
	Version: (self: RemoteRegistry) -> number,
}

local REGISTRY_VERSION = 1

local VALID_DIRECTIONS: { [string]: boolean } = {
	ClientToServer = true,
	ServerToClient = true,
}

local VALID_CLASSES: { [string]: boolean } = {
	RemoteEvent = true,
	RemoteFunction = true,
	UnreliableRemoteEvent = true,
}

local VALID_FEATURES: { [string]: boolean } = {
	CombatEnabled = true,
	MatchmakingEnabled = true,
	GridshiftEnabled = true,
	StoreEnabled = true,
	RankedEnabled = true,
	ExtractionEnabled = true,
}

local RemoteRegistry = {}
RemoteRegistry.__index = RemoteRegistry

function RemoteRegistry.new(definitions: { RemoteDefinition }?): RemoteRegistry
	local self = setmetatable({
		_byId = {},
		_byName = {},
	}, { __index = RemoteRegistry }) :: RemoteRegistry

	if definitions ~= nil then
		for _, definition in definitions do
			self:Register(definition)
		end
	end

	return self
end

local function isValidId(id: string): boolean
	return type(id) == "string" and string.match(id, "^[a-z][a-z0-9_%-]*$") ~= nil
end

local function isValidName(name: string): boolean
	return type(name) == "string" and string.match(name, "^[%a][%a%d_]*$") ~= nil
end

local function validate(definition: RemoteDefinition)
	if type(definition) ~= "table" then
		error("Remote definition must be a table", 3)
	end
	if not isValidId(definition.Id) then
		error(`Invalid remote Id: {tostring(definition.Id)}`, 3)
	end
	if not isValidName(definition.Name) then
		error(`Invalid remote Name: {tostring(definition.Name)}`, 3)
	end
	if not VALID_DIRECTIONS[definition.Direction] then
		error(`Invalid remote Direction for {definition.Id}: {tostring(definition.Direction)}`, 3)
	end
	if not VALID_CLASSES[definition.ClassName] then
		error(`Invalid remote ClassName for {definition.Id}: {tostring(definition.ClassName)}`, 3)
	end
	local schemaVersion = definition.SchemaVersion
	if type(schemaVersion) ~= "number" or schemaVersion < 1 or schemaVersion % 1 ~= 0 then
		error(`Invalid SchemaVersion for {definition.Id}: {tostring(schemaVersion)}`, 3)
	end
	if definition.Feature ~= nil and not VALID_FEATURES[definition.Feature] then
		error(`Unknown Feature for {definition.Id}: {tostring(definition.Feature)}`, 3)
	end
end

function RemoteRegistry.Register(self: RemoteRegistry, definition: RemoteDefinition)
	validate(definition)
	if self._byId[definition.Id] ~= nil then
		error(`Duplicate remote Id: {definition.Id}`, 2)
	end
	if self._byName[definition.Name] ~= nil then
		error(`Duplicate remote Name: {definition.Name}`, 2)
	end

	local copy = table.clone(definition)
	self._byId[copy.Id] = copy
	self._byName[copy.Name] = copy
end

function RemoteRegistry.GetById(self: RemoteRegistry, id: string): RemoteDefinition?
	local definition = self._byId[id]
	if definition == nil then
		return nil
	end
	return table.clone(definition)
end

function RemoteRegistry.GetByName(self: RemoteRegistry, name: string): RemoteDefinition?
	local definition = self._byName[name]
	if definition == nil then
		return nil
	end
	return table.clone(definition)
end

function RemoteRegistry.List(self: RemoteRegistry): { RemoteDefinition }
	local list: { RemoteDefinition } = {}
	for _, definition in self._byId do
		table.insert(list, table.clone(definition))
	end
	table.sort(list, function(a: RemoteDefinition, b: RemoteDefinition): boolean
		return a.Id < b.Id
	end)
	return list
end

function RemoteRegistry.Count(self: RemoteRegistry): number
	local count = 0
	for _ in self._byId do
		count += 1
	end
	return count
end

function RemoteRegistry.Version(_self: RemoteRegistry): number
	return REGISTRY_VERSION
end

return RemoteRegistry
