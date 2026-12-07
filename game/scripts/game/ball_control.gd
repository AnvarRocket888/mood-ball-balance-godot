class_name BallControl

const MAX_SPEED := 1050.0
const ACCEL := 4200.0


static func horizontal_velocity(current_x: float, direction: int, delta: float) -> float:
	var dir := clampi(direction, -1, 1)
	return move_toward(current_x, float(dir) * MAX_SPEED, ACCEL * delta)
