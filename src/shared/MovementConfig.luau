--!strict
-- Studs, seconds, degrees. Fast-paced omnimovement baseline tuned for snappy chaining.
-- Feel pass: near-instant tac-sprint, aggressive slide burst, fast cancel recovery.
return table.freeze({
	Walk = 18,
	Sprint = 26,
	Tactical = 31,
	-- Keyboard/gamepad reach tactical sprint nearly immediately; touch stick may auto-run.
	TacticalDelay = 0.04,
	-- Gamepad left-stick sprint gate. Enter needs a deliberate forward push.
	-- Release allows some easing and stick drift without flicker.
	StickSprintEnter = 0.8,
	StickSprintRelease = 0.5,
	StickForwardEnter = 0.55,
	StickForwardRelease = 0.3,
	Crouch = 11,
	Prone = 6,
	Focus = 13,
	SlideMin = 9,
	SlideBoost = 6,
	SlideCap = 37,
	SlideTime = 0.56,
	SlideCooldown = 0.35,
	-- Early release keeps slide chaining crisp without dead lockout time.
	CancelCooldown = 0.14,
	DiveTime = 0.62,
	RollTime = 0.5,
	RollProneTime = 0.55,
	ProneRollSpeed = 20,
	DiveSpeed = 29,
	RollSpeed = 24,
	Recovery = 0.16,
	DodgeCooldown = 0.22,
	-- One-way grace for a slide or dive press that arrives just before it is legal.
	Buffer = 0.2,
	MantleTime = 0.52,
	Turn = 34,
	Brake = 36,
	AirSteer = 11,
	SlideTurn = 4.2,
	Acceleration = 34,
	Deceleration = 38,
	FirstFov = 88,
	SprintFov = 8,
	TacticalFov = 13,
})
