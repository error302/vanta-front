--!strict
-- Stable project identifiers. Gameplay IDs stay stable even if display names,
-- models, or branding change.

export type Ids = {
	ProjectKey: string,
	ConfigVersion: number,
	RemoteRegistryVersion: number,
	DevDiagnosticsServiceName: string,
}

local Ids: Ids = {
	ProjectKey = "vf",
	ConfigVersion = 1,
	RemoteRegistryVersion = 1,
	DevDiagnosticsServiceName = "DevDiagnostics",
}

return Ids
