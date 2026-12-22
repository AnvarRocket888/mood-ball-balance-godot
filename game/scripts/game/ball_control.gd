class_name BallControl

const MAX_SPEED := 1350.0
const ACCEL := 5200.0
const MAX_FALL_SPEED := 1050.0


static func direction(left_held: bool, right_held: bool) -> int:
	return int(right_held) - int(left_held)


static func unstuck_velocity(current: Vector2) -> Vector2:
	var x := current.x
	if absf(x) < 100.0:
		x = 220.0 if x >= 0.0 else -220.0
	return Vector2(x, maxf(current.y, 650.0))


static func horizontal_velocity(current_x: float, direction_value: int, delta: float) -> float:
	var dir := clampi(direction_value, -1, 1)
	return move_toward(current_x, float(dir) * MAX_SPEED, ACCEL * delta)


static func clamp_fall_speed(current_y: float) -> float:
	return minf(current_y, MAX_FALL_SPEED)
