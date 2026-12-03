class_name StarPath

## 4-луч (или N-луч) звезда как полигон.


static func build(center: Vector2, radius: float, points: int = 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var inner := radius * 0.45
	for i in points * 2:
		var angle := -PI / 2.0 + i * PI / float(points)
		var r := radius if i % 2 == 0 else inner
		out.append(center + Vector2(cos(angle), sin(angle)) * r)
	return out
