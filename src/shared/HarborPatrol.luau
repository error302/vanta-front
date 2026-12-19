--!strict
local patrol = {}
patrol.lanes = {
	{ id = "op_nova", x = 55, z = 22, span = 8, speed = 0.64 },
	{ id = "op_kifaru", x = 10, z = 3, span = 7, speed = 0.76 },
	{ id = "op_echo", x = 0, z = -61, span = 10, speed = 0.53 },
}
function patrol.position(i: number, t: number): (number, number)
	local lane = patrol.lanes[i]
	return lane.x + lane.span * math.sin(t * lane.speed), lane.z
end
return patrol
