class_name BallControl

const MAX_SPEED := 1050.0
const ACCEL := 4200.0


static func direction(left_held: bool, right_held: bool) -> int:
	return int(right_held) - int(left_held)


static func horizontal_velocity(current_x: float, direction_value: int, delta: float) -> float:
	var dir := clampi(direction_value, -1, 1)
	return move_toward(current_x, float(dir) * MAX_SPEED, ACCEL * delta)
