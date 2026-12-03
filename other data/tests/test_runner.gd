extends SceneTree

## Headless-раннер тестов. Тесты лежат в "other data/tests" (вне res://),
## на время прогона копируются в res://tests. Каждый тест — RefCounted
## с методом run(t).

var passed := 0
var failed := 0
var _current := ""


func _initialize() -> void:
	var dir := DirAccess.open("res://tests")
	if dir == null:
		print("0 passed, 1 failed (res://tests not found)")
		quit(1)
		return

	var files: Array[String] = []
	for name in dir.get_files():
		if name.begins_with("test_") and name.ends_with(".gd") and name != "test_runner.gd":
			files.append("res://tests/" + name)
	files.sort()

	for path in files:
		var script = load(path)
		if not (script is GDScript) or not script.can_instantiate():
			_fail("cannot load " + path)
			continue
		var instance = script.new()
		if instance == null or not instance.has_method("run"):
			_fail("no run() in " + path)
			continue
		_current = path.get_file()
		instance.run(self)

	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		_fail("%s: expected %s, got %s" % [label, str(expected), str(actual)])


func ok(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		_fail(label)


func nearly(actual: float, expected: float, eps: float, label: String) -> void:
	if absf(actual - expected) <= eps:
		passed += 1
	else:
		_fail("%s: expected %s ± %s, got %s" % [label, str(expected), str(eps), str(actual)])


func _fail(message: String) -> void:
	failed += 1
	print("FAIL [%s] %s" % [_current, message])
