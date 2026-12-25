--!strict
-- Curated harbor lobby environment. The owner-approved GLB was imported
-- privately as Roblox Model 112379228547797 and parked in
-- Workspace.VF_CuratedHarborAssets_DEV_ONLY (never in the playable map).
-- Set Enabled = false to restore the procedural lobby with no other change.
local LobbyEnvironment = {
	AssetId = 112379228547797,
	Enabled = true,
	-- Derived harbor model is ~90x12x93 studs at scale 1. Runtime plants ZERO
	-- on HarborFloor_Asphalt rather than assuming the plane lands at Y=420.
	Scale = 1.55,
	OffsetX = 5,
	OffsetY = 8.46,
	-- PLAY camera sits near the operator. Scale 1.55 and OffsetZ -6 keep the
	-- asphalt under the camera so the foreground is deck, not empty void.
	OffsetZ = -6,
	-- LOBBY-04: hide the green container corridor and stage a terminal interior.
	-- Set InteriorGallery = false to restore the LOBBY-03 harbor backdrop.
	InteriorGallery = true,
	Attribution = "Harbor: VertexForge, Lex713, JakeBradley, BB ARTS (CC BY 4.0); textures Poly Haven (CC0).",
}

return table.freeze(LobbyEnvironment)
