class_name TestCase
extends Node
## Base class for tests. Put scripts named `test_*.gd` under `res://tests`,
## extend TestCase, and write `test_*` methods. Each method runs on a fresh
## instance that is inside the scene tree, so tests can add children and await.

var failures: Array[String] = []
var assertions: int = 0


func check(condition: bool, message: String = "condition was false") -> void:
	assertions += 1
	if not condition:
		failures.append(message)


func eq(actual: Variant, expected: Variant, message: String = "") -> void:
	assertions += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append(_describe(message, "expected %s, got %s" % [expected, actual]))


func near(actual: float, expected: float, tolerance: float = 0.0001, message: String = "") -> void:
	assertions += 1
	if absf(actual - expected) > tolerance:
		var detail: String = "expected %s within %s, got %s" % [expected, tolerance, actual]
		failures.append(_describe(message, detail))


## Waits this many seconds by the clock on the wall, which is the clock the
## audio is mixed by. Not `get_tree().create_timer`: that counts the game's
## time, which runs ahead of the wall's after a slow frame while the game
## catches up (up to eight physics steps a frame): measured, a timer of
## 0.15 s started as the game boots was over in 13 ms, and one of 0.3 s
## started in the frame a test built the room in, in 110 to 230 ms.
func wall_seconds(seconds: float) -> void:
	var until: int = Time.get_ticks_usec() + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < until:
		await get_tree().process_frame


func _describe(message: String, detail: String) -> String:
	return detail if message.is_empty() else "%s: %s" % [message, detail]
