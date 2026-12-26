--!strict
-- Desktop mouse-look. Keeps the cursor centered during third-person gameplay so
-- mouse movement turns the view and the operator without holding right-click.
-- Menus, settings, text entry and window changes release the cursor. Native
-- first-person owns the lock and turns the operator while AutoRotate is on.
local players = game:GetService("Players")
local user = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")
local player = players.LocalPlayer
local controls = require(script.Parent.ControlMath)

local MouseLook = {}
local active = false
-- Captured before any lock changes it, so a player who starts in FPS still gets
-- their own rotation setting back when the cursor is released (M1 fix).
local baseRotation: Enum.RotationType = settings.RotationType
local body: Humanoid? = nil
-- Cursor lock changes make the native camera process the warp delta. Silence
-- native mouse delta for a few frames so toggles and focus returns do not snap.
local deltaSaved: number? = nil
local deltaFrames = 0

local function suspendDelta()
	if deltaSaved == nil then
		deltaSaved = user.MouseDeltaSensitivity
	end
	user.MouseDeltaSensitivity = 0
	deltaFrames = 3
end

local function tickDelta()
	if deltaSaved == nil then
		return
	end
	deltaFrames -= 1
	if deltaFrames <= 0 then
		user.MouseDeltaSensitivity = deltaSaved
		deltaSaved = nil
	end
end

-- Catch focus and text changes before the next frame so the native camera does
-- not process the warp delta from the coming mouse lock change.
user.TextBoxFocused:Connect(suspendDelta)
user.TextBoxFocusReleased:Connect(suspendDelta)
user.WindowFocused:Connect(suspendDelta)
user.WindowFocusReleased:Connect(suspendDelta)

local function setIcon(shown: boolean)
	if user.TouchEnabled then
		return
	end
	if user.MouseIconEnabled ~= shown then
		user.MouseIconEnabled = shown
	end
end

local function lockCenter()
	if settings.RotationType ~= Enum.RotationType.CameraRelative then
		settings.RotationType = Enum.RotationType.CameraRelative
	end
	if user.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		user.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
	setIcon(false)
end

local function stop(releaseCursor: boolean)
	local humanoid = body
	body = nil
	active = false
	if humanoid and humanoid.Parent and humanoid.Health > 0 then
		humanoid.AutoRotate = true
	end
	if releaseCursor then
		setIcon(true)
		if settings.RotationType ~= baseRotation then
			settings.RotationType = baseRotation
		end
		if user.MouseBehavior ~= Enum.MouseBehavior.Default then
			user.MouseBehavior = Enum.MouseBehavior.Default
		end
	end
end

-- LockFirstPerson keeps the hardware cursor warped to the centre, so a free
-- cursor needs Classic mode. Keep the near camera distance to avoid a view jump.
local function releaseFirstCamera()
	if player.CameraMode == Enum.CameraMode.LockFirstPerson then
		player.CameraMode = Enum.CameraMode.Classic
	end
	if player.CameraMinZoomDistance ~= 0.5 then
		player.CameraMinZoomDistance = 0.5
	end
	if player.CameraMaxZoomDistance ~= 0.5 then
		player.CameraMaxZoomDistance = 0.5
	end
end

local function face(h: Humanoid, cam: Camera)
	local root = h.RootPart
	if not root then
		return
	end
	-- The server drives the root while mantling.
	if h:GetAttribute("VFMode") == "Mantle" or h:GetAttribute("VFMantle") ~= nil then
		return
	end
	local look = cam.CFrame.LookVector
	local yaw = controls.heading(look.X, look.Z)
	if yaw == nil then
		return
	end
	local current = root.CFrame
	local flat = current.LookVector * Vector3.new(1, 0, 1)
	if flat.Magnitude > 0.99 and flat.Unit:Dot(Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))) > 0.99999 then
		return
	end
	root.CFrame = CFrame.new(current.Position) * CFrame.Angles(0, yaw, 0)
end

function MouseLook.update(cam: Camera?, h: Humanoid?, allowed: boolean, gameplay: boolean?, wantFirst: boolean?)
	if wantFirst == nil then
		tickDelta()
		return
	end
	if user.PreferredInput == Enum.PreferredInput.Gamepad or user.PreferredInput == Enum.PreferredInput.Touch then
		-- A free cursor must not leave the operator facing the spawn bearing
		-- or the movement stick. Keep the same server-checked heading as desktop.
		if gameplay and cam and cam.CameraType == Enum.CameraType.Custom and h and h.Health > 0 and h.RootPart then
			if active or body ~= h then
				stop(true)
				body = h
			end
			if h.AutoRotate then
				h.AutoRotate = false
			end
			face(h, cam)
		else
			stop(true)
		end
		tickDelta()
		return
	end
	if wantFirst then
		if gameplay == true and cam and cam.CameraType == Enum.CameraType.Custom then
			local changing = player.CameraMode ~= Enum.CameraMode.LockFirstPerson
				or settings.RotationType ~= Enum.RotationType.CameraRelative
				or user.MouseBehavior ~= Enum.MouseBehavior.LockCenter
			if changing then
				suspendDelta()
			end
			stop(false)
			if player.CameraMode ~= Enum.CameraMode.LockFirstPerson then
				player.CameraMode = Enum.CameraMode.LockFirstPerson
			end
			lockCenter()
		else
			local changing = player.CameraMode ~= Enum.CameraMode.Classic
				or settings.RotationType ~= baseRotation
				or user.MouseBehavior ~= Enum.MouseBehavior.Default
			if changing then
				suspendDelta()
			end
			releaseFirstCamera()
			stop(true)
		end
		tickDelta()
		return
	end
	if
		not allowed
		or not cam
		or not h
		or h.Health <= 0
		or h.RootPart == nil
		or cam.CameraType ~= Enum.CameraType.Custom
	then
		local changing = active
			or settings.RotationType ~= baseRotation
			or user.MouseBehavior ~= Enum.MouseBehavior.Default
		if changing then
			suspendDelta()
		end
		stop(true)
		tickDelta()
		return
	end
	if not active then
		local changing = settings.RotationType ~= Enum.RotationType.CameraRelative
			or user.MouseBehavior ~= Enum.MouseBehavior.LockCenter
		if changing then
			suspendDelta()
		end
		active = true
		if settings.RotationType ~= Enum.RotationType.CameraRelative then
			baseRotation = settings.RotationType
		end
	end
	body = h
	lockCenter()
	if h.AutoRotate then
		h.AutoRotate = false
	end
	face(h, cam)
	tickDelta()
end

function MouseLook.beforeViewChange()
	-- Switching between two already centred views does not warp the cursor.
	if user.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		suspendDelta()
	end
end

function MouseLook.release()
	if user.PreferredInput ~= Enum.PreferredInput.Touch and player.CameraMode == Enum.CameraMode.LockFirstPerson then
		releaseFirstCamera()
	end
	stop(true)
	tickDelta()
end

return MouseLook
