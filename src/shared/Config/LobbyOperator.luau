--!strict
-- Lobby-only cosmetic ZERO. The owner-approved human model was imported
-- privately as Roblox Model 117912996699104. Gameplay rigs stay on VF_Cyber.
-- Set Enabled = false to restore the existing lobby preview with no other change.
local LobbyOperator = {
	AssetId = 117912996699104,
	Enabled = true,
	-- Visible MeshPart height after ignoring the transparent RootPart.
	-- 5.6 keeps adult lobby scale once the boots are planted on the harbor deck.
	TargetHeight = 5.6,
	Attribution = "ZERO human lobby preview: owner-approved private import of ZERO_Dot_Atlas.glb.",
}

return table.freeze(LobbyOperator)
