--!strict
-- Server-side movement reconciliation: deviation math, tolerance
-- constants and the ShouldCorrect predicate.
local roblox = require("@lune/roblox")
local MovementReconcile = require("../src/shared/MovementReconcile")
local v = roblox.Vector3.new

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

-- Tolerances exist and are sane.
check(MovementReconcile.PositionTolerance > 0, "position tolerance is positive")
check(
	MovementReconcile.AimTolerance > 0 and MovementReconcile.AimTolerance <= math.pi,
	"aim tolerance is within a half turn"
)
check(MovementReconcile.LatencyTolerance > 0, "latency tolerance is positive")

-- Position distance.
local zero = v(0, 0, 0)
local diag = v(3, 4, 0)
check(MovementReconcile.Distance(zero, zero) == 0, "same position has zero distance")
local distance = MovementReconcile.Distance(zero, diag)
check(distance ~= nil and math.abs(distance - 5) < 1e-9, "diagonal distance is five studs")
check(MovementReconcile.Distance(zero, nil) == nil, "missing second position fails closed")
check(MovementReconcile.Distance(nil, zero) == nil, "missing first position fails closed")
local nan = v(0 / 0, 0, 0)
check(MovementReconcile.Distance(zero, nan) == nil, "NaN position fails closed")
check(MovementReconcile.Distance(1, zero) == nil, "non-vector fails closed")

-- Angle between look directions.
local xAxis = v(1, 0, 0)
local yAxis = v(0, 1, 0)
local parallel = MovementReconcile.Angle(xAxis, xAxis)
check(parallel ~= nil and math.abs(parallel) < 1e-9, "parallel directions have zero angle")
local perpendicular = MovementReconcile.Angle(xAxis, yAxis)
check(
	perpendicular ~= nil and math.abs(perpendicular - math.pi / 2) < 1e-9,
	"perpendicular directions are a quarter turn"
)
local opposite = MovementReconcile.Angle(xAxis, -xAxis)
check(opposite ~= nil and math.abs(opposite - math.pi) < 1e-9, "opposite directions are a half turn")
check(MovementReconcile.Angle(zero, xAxis) == nil, "zero-length direction fails closed")
check(MovementReconcile.Angle(xAxis, nil) == nil, "missing direction fails closed")
check(MovementReconcile.Angle(xAxis, nan) == nil, "NaN direction fails closed")

-- Heading angle difference.
check(MovementReconcile.YawAngle(0, 0) == 0, "same heading has zero angle")
local quarter = MovementReconcile.YawAngle(0, math.pi / 2)
check(quarter ~= nil and math.abs(quarter - math.pi / 2) < 1e-9, "quarter turn heading")
local half = MovementReconcile.YawAngle(0, math.pi)
check(half ~= nil and math.abs(half - math.pi) < 1e-9, "half turn heading")
local wrapped = MovementReconcile.YawAngle(0, 2 * math.pi - 0.1)
check(wrapped ~= nil and math.abs(wrapped - 0.1) < 1e-9, "wrapped headings are close")
check(MovementReconcile.YawAngle(0, 0 / 0) == nil, "NaN heading fails closed")
check(MovementReconcile.YawAngle(0, nil) == nil, "missing heading fails closed")

-- Horizontal position distance ignores vertical fall.
check(MovementReconcile.HorizontalDistance(v(0, 0, 0), v(3, 99, 4)) == 5, "horizontal distance ignores vertical delta")
check(MovementReconcile.HorizontalDistance(v(0, 5, 0), v(0, 100, 0)) == 0, "pure vertical move is zero horizontal")
check(MovementReconcile.HorizontalDistance(nil, v(0, 0, 0)) == nil, "horizontal distance fails closed on nil")
check(
	MovementReconcile.HorizontalDistance(v(0 / 0, 0, 0), v(0, 0, 0)) == nil,
	"horizontal distance fails closed on NaN"
)

-- Max horizontal displacement: speed cap * dt + tolerance + latency budget.
local cap = 24
local dt = 1 / 30
local allowed = MovementReconcile.MaxHorizontalDisplacement(cap, dt)
check(allowed ~= nil and allowed > 0, "allowed displacement is positive")
local expected = (cap + MovementReconcile.SpeedMargin) * dt
	+ MovementReconcile.PositionTolerance
	+ (cap + MovementReconcile.SpeedMargin) * MovementReconcile.LatencyTolerance
check(allowed ~= nil and math.abs(allowed - expected) < 1e-9, "allowed displacement matches formula")
check(MovementReconcile.MaxHorizontalDisplacement(nil, dt) == nil, "nil speed cap fails closed")
check(MovementReconcile.MaxHorizontalDisplacement(cap, nil) == nil, "nil dt fails closed")
check(MovementReconcile.MaxHorizontalDisplacement(cap, -1) == nil, "negative dt fails closed")
check(MovementReconcile.MaxHorizontalDisplacement(-1, dt) == nil, "negative speed cap fails closed")
check(MovementReconcile.MaxHorizontalDisplacement(0 / 0, dt) == nil, "NaN speed cap fails closed")

-- ShouldCorrect for position: normal movement inside budget does not correct.
local normalMove = (cap - 2) * dt
check(
	not MovementReconcile.ShouldCorrect(normalMove, MovementReconcile.MaxHorizontalDisplacement(cap, dt)),
	"normal movement inside speed budget does not correct"
)
local teleport = 40
check(
	MovementReconcile.ShouldCorrect(teleport, MovementReconcile.MaxHorizontalDisplacement(cap, dt)),
	"teleport-scale horizontal move corrects"
)

-- ShouldCorrect: only a deviation beyond the tolerance corrects.
check(not MovementReconcile.ShouldCorrect(0, MovementReconcile.AimTolerance), "zero deviation never corrects")
check(
	not MovementReconcile.ShouldCorrect(MovementReconcile.AimTolerance, MovementReconcile.AimTolerance),
	"deviation equal to tolerance does not correct"
)
check(
	not MovementReconcile.ShouldCorrect(MovementReconcile.AimTolerance * 0.5, MovementReconcile.AimTolerance),
	"latency jitter inside tolerance does not correct"
)
check(
	MovementReconcile.ShouldCorrect(MovementReconcile.AimTolerance * 2, MovementReconcile.AimTolerance),
	"deviation beyond tolerance corrects"
)
check(not MovementReconcile.ShouldCorrect(nil, 1), "nil deviation fails closed")
check(not MovementReconcile.ShouldCorrect(0.5, nil), "nil tolerance fails closed")
check(not MovementReconcile.ShouldCorrect(0 / 0, 1), "NaN deviation fails closed")
check(not MovementReconcile.ShouldCorrect(0.5, 0 / 0), "NaN tolerance fails closed")
check(not MovementReconcile.ShouldCorrect(0.5, -1), "negative tolerance fails closed")
local jitter = MovementReconcile.YawAngle(0, MovementReconcile.AimTolerance / 2)
check(
	not MovementReconcile.ShouldCorrect(jitter, MovementReconcile.AimTolerance),
	"yaw jitter inside tolerance is tolerated"
)

print(`movement_reconcile.spec.luau: {count} checks passed`)
