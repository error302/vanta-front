--!strict
-- Sci-Fi Rifle Concept by 3DWorkbench. CC BY 4.0. Local Blender render.
-- https://sketchfab.com/3d-models/sci-fi-rifle-concept-c1bcecfe842a4195bb8be5727f9cac36
-- Avoid a checkerboard on clients reporting IsLoaded for an inaccessible image.
local render = require(script.Parent.ModeEmblem)
return function(parent: Instance): boolean
	local art = render(parent, "AssaultProfile", 0)
	art.Name = "AssaultProfile"
	return true
end
