extends RefCounted


func run(t) -> void:
	var c := Vector2(540, 1200)
	t.nearly(PendulumModel.angle_deg(c, c + Vector2(0, -100)), 0.0, 0.01, "up")
	t.nearly(PendulumModel.angle_deg(c, c + Vector2(100, 0)), 90.0, 0.01, "right")
	t.nearly(PendulumModel.angle_deg(c, c + Vector2(-100, 0)), -90.0, 0.01, "left")
	t.nearly(PendulumModel.angle_deg(c, c + Vector2(100, 100)), 45.0, 0.01, "below")
	t.nearly(PendulumModel.fraction(c, c + Vector2(0, -50), 200.0), 0.25, 0.001, "fraction")
	t.nearly(PendulumModel.fraction(c, c + Vector2(0, -500), 200.0), 1.0, 0.001, "clamped")
	t.nearly(PendulumModel.fraction(c, c + Vector2(0, -50), 200.0, 32.0), (50.0 - 32.0) / (200.0 - 32.0), 0.001, "min radius")
	t.ok(not PendulumModel.is_commit(0.11), "below")
	t.ok(PendulumModel.is_commit(0.12), "at threshold")
	t.eq(PendulumModel.emotion_for(-11.25), "sadness", "sadness")
	t.eq(PendulumModel.emotion_for(80.0), "gratitude", "gratitude")
