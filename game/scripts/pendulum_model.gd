class_name PendulumModel

## Геометрия маятника без UI.

const COMMIT_THRESHOLD := 0.12


static func angle_deg(center: Vector2, point: Vector2) -> float:
	var dx := point.x - center.x
	var dy := maxf(point.y - center.y, 0.0)
	return rad_to_deg(clampf(atan2(dx, dy), -PI / 2.0, PI / 2.0))


static func fraction(center: Vector2, point: Vector2, radius: float, min_radius: float = 0.0) -> float:
	if radius <= min_radius:
		return 0.0
	return clampf((center.distance_to(point) - min_radius) / (radius - min_radius), 0.0, 1.0)


static func fraction_radius(value: float, radius: float, min_radius: float = 0.0) -> float:
	if radius <= min_radius:
		return 0.0
	return clampf((value - min_radius) / (radius - min_radius), 0.0, 1.0)


static func is_commit(fraction_value: float) -> bool:
	return fraction_value >= COMMIT_THRESHOLD


static func emotion_for(angle: float) -> String:
	return Emotion.from_angle(angle)
