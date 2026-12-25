--!strict
-- Studs, seconds, degrees. Keep the measured range baseline until device tuning.
-- Feel pass: response rates are tuned for ~35-50 ms perceived input latency.
return table.freeze({
	Walk = 14,
	Sprint = 22,
	Tactical = 26,
	-- Keyboard/gamepad reach this only while Sprint is held. Touch stick may auto-run.
	TacticalDelay = 0.125,
	Crouch = 9,
	Prone = 5,
	Focus = 10,
	SlideMin = 11,
	SlideBoost = 3,
	SlideCap = 28,
	SlideTime = 0.65,
	SlideCooldown = 1.25,
	-- Early release should not lock the next slide for half a second.
	CancelCooldown = 0.38,
	DiveTime = 0.78,
	RollTime = 0.61,
	RollProneTime = 0.7,
	ProneRollSpeed = 15.5,
	DiveSpeed = 23,
	RollSpeed = 18,
	Recovery = 0.22,
	DodgeCooldown = 0.38,
	-- One-way grace for a slide or dive press that arrives just before it is legal.
	Buffer = 0.18,
	MantleTime = 0.63,
	Turn = 25,
	Brake = 26,
	AirSteer = 7.5,
	SlideTurn = 2.4,
	Acceleration = 24,
	Deceleration = 25,
	FirstFov = 80,
	SprintFov = 5,
	TacticalFov = 8,
})
