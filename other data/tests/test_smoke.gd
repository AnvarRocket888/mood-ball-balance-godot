extends RefCounted


func run(t) -> void:
	t.eq(1 + 1, 2, "arithmetic")
	t.ok("Mood".length() == 4, "string length")
