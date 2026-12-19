--!strict
-- MENU-04 isolated 3D weapon preview. Uses an original procedural silhouette
-- until the approved ARC-7 mesh is available. Never touches gameplay state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MenuTheme = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme"))

local WeaponPreview = {}

export type Preview = {
	frame: ViewportFrame,
	model: Model,
	setWeapon: (weaponId: string) -> (),
	rotate: (deltaX: number, deltaY: number) -> (),
	setZoom: (delta: number) -> (),
	setLow: (low: boolean) -> (),
	tick: (dt: number) -> (),
}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local function part(parent: Instance, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- Procedural ARC-7 style shell: compact stock, receiver, barrel shroud, optic.
local function buildArc(parent: Instance)
	local body = Instance.new("Model")
	body.Name = "Proc_Arc7"
	local dark = hex("1B2432")
	local steel = hex("44556B")
	local accent = hex("4FD8E8")
	local amber = hex("FFB454")
	part(body, Vector3.new(0.34, 0.3, 1.55), dark, Enum.Material.Metal).CFrame = CFrame.new(0, 0, 0)
	part(body, Vector3.new(0.4, 0.44, 0.5), steel, Enum.Material.Metal).CFrame = CFrame.new(0, -0.04, -0.62)
	part(body, Vector3.new(0.24, 0.24, 1.05), steel, Enum.Material.Metal).CFrame = CFrame.new(0, 0.08, -1.28)
	part(body, Vector3.new(0.16, 0.16, 0.52), dark).CFrame = CFrame.new(0, 0.3, -0.28)
	part(body, Vector3.new(0.2, 0.05, 0.34), accent, Enum.Material.Neon).CFrame = CFrame.new(0, 0.4, -0.28)
	part(body, Vector3.new(0.28, 0.42, 0.42), steel, Enum.Material.Metal).CFrame = CFrame.new(0, 0.02, 0.86)
	part(body, Vector3.new(0.24, 0.5, 0.3), dark).CFrame = CFrame.new(0, -0.38, 0.28) * CFrame.Angles(-0.22, 0, 0)
	part(body, Vector3.new(0.2, 0.44, 0.26), dark).CFrame = CFrame.new(0, -0.36, -0.28) * CFrame.Angles(0.14, 0, 0)
	part(body, Vector3.new(0.12, 0.12, 0.62), accent, Enum.Material.Neon).CFrame = CFrame.new(0, -0.1, -1.84)
	part(body, Vector3.new(0.1, 0.1, 0.2), amber, Enum.Material.Neon).CFrame = CFrame.new(0, 0.12, 1.12)
	for _, side in { -1, 1 } do
		part(body, Vector3.new(0.06, 0.2, 0.34), steel, Enum.Material.Metal).CFrame =
			CFrame.new(side * 0.14, 0.1, -1.38)
	end
	body.Parent = parent
	return body
end

-- Procedural Spark sidearm shell. Clearly marked as a placeholder.
local function buildSpark(parent: Instance)
	local body = Instance.new("Model")
	body.Name = "Proc_Spark"
	local dark = hex("1B2432")
	local steel = hex("44556B")
	local amber = hex("FFB454")
	part(body, Vector3.new(0.3, 0.28, 1.05), dark, Enum.Material.Metal).CFrame = CFrame.new(0, 0.12, -0.2)
	part(body, Vector3.new(0.22, 0.2, 0.42), steel, Enum.Material.Metal).CFrame = CFrame.new(0, 0.1, -0.86)
	part(body, Vector3.new(0.24, 0.62, 0.3), steel).CFrame = CFrame.new(0, -0.3, 0.12) * CFrame.Angles(-0.24, 0, 0)
	part(body, Vector3.new(0.08, 0.08, 0.2), amber, Enum.Material.Neon).CFrame = CFrame.new(0, 0.22, 0.22)
	body.Parent = parent
	return body
end

function WeaponPreview.New(parent: Instance, size: UDim2): Preview
	local frame = Instance.new("ViewportFrame")
	frame.Name = "WeaponPreview"
	frame.Size = size
	frame.BackgroundColor3 = hex(MenuTheme.Color.Backdrop)
	frame.BorderSizePixel = 0
	frame.Ambient = Color3.fromRGB(150, 160, 175)
	frame.LightColor = Color3.fromRGB(255, 236, 210)
	frame.LightDirection = Vector3.new(-0.4, -0.8, -0.6)
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, MenuTheme.Radius.Tile)
	corner.Parent = frame
	local world = Instance.new("WorldModel")
	world.Name = "PreviewWorld"
	world.Parent = frame
	local camera = Instance.new("Camera")
	camera.Name = "PreviewCamera"
	camera.FieldOfView = 36
	camera.Parent = frame
	frame.CurrentCamera = camera
	local rig = Instance.new("Model")
	rig.Name = "Rig"
	rig.Parent = world
	local current: Model? = buildArc(rig)
	local yaw, pitch, distance = 0.55, -0.12, 4.2
	local auto = 0
	local low = false

	local function apply()
		if not current then
			return
		end
		local pivot = CFrame.new(0, 0, 0) * CFrame.Angles(pitch, yaw, 0)
		current:PivotTo(pivot)
		local eye = CFrame.new(0, 0.35, distance) * CFrame.Angles(-0.05, 0, 0)
		camera.CFrame = eye * CFrame.new(0, 0, 0)
	end

	local preview: Preview = {
		frame = frame,
		model = current :: Model,
		setWeapon = function(weaponId: string)
			if current then
				current:Destroy()
			end
			current = if weaponId == "side_01" then buildSpark(rig) else buildArc(rig)
			preview.model = current
			distance = if weaponId == "side_01" then 3.3 else 4.2
			auto = 0
			apply()
		end,
		rotate = function(deltaX: number, deltaY: number)
			yaw += deltaX * 0.012
			pitch = math.clamp(pitch + deltaY * 0.008, -0.75, 0.75)
			auto = 0
			apply()
		end,
		setZoom = function(delta: number)
			distance = math.clamp(distance + delta * 0.01, 2.4, 6.5)
			apply()
		end,
		setLow = function(state: boolean)
			low = state
			frame.Ambient = if low then Color3.fromRGB(190, 190, 190) else Color3.fromRGB(150, 160, 175)
		end,
	}
	apply()

	-- Pointer drag rotates the model. Touch drag works without stealing taps.
	local dragging = false
	local last = Vector2.zero
	frame.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			last = Vector2.new(input.Position.X, input.Position.Y)
			input.Changed:Connect(function()
				if
					input.UserInputState == Enum.UserInputState.End
					or input.UserInputState == Enum.UserInputState.Cancel
				then
					dragging = false
				end
			end)
		end
	end)
	frame.InputChanged:Connect(function(input: InputObject)
		local isPointer = input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		if not dragging or not isPointer then
			return
		end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		local delta = point - last
		last = point
		if delta.Magnitude > 0 then
			preview.rotate(delta.X, delta.Y)
		end
	end)
	frame.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)

	preview.tick = function(dt: number)
		if dragging or low then
			return
		end
		auto += dt
		if auto > 2.4 then
			yaw += dt * 0.35
			apply()
		end
	end
	return preview
end

return WeaponPreview
