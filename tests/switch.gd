extends SceneTree
## F3 swaps course in the running game, twice, and each one loads and rides.
## godot --headless --path . --fixed-fps 60 --script res://tests/switch.gd

var _n := 0
var _bad := 0
var _was := ""


func _initialize() -> void:
	change_scene_to_file("res://src/core/boot.tscn")


func _process(_dt: float) -> bool:
	_n += 1
	if _n % 400 == 390:
		var game := current_scene
		var name: String = game.field.course.title
		var ok: bool = name != _was and game.rider.progress.x > game.field.course.start_s + 5.0
		_bad += 0 if ok else 1
		print("  %s %s loads and rides, s=%d" % ["ok  " if ok else "FAIL", name, game.rider.progress.x])
		_was = name
		var e := InputEventKey.new()
		e.physical_keycode = KEY_F3
		e.keycode = KEY_F3
		e.pressed = true
		Input.parse_input_event(e)
	elif _n % 400 == 395:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_F3
		e.keycode = KEY_F3
		Input.parse_input_event(e)
	if _n >= 1195:
		print("RESULT: ", "PASS" if _bad == 0 else "FAILED")
		quit(1 if _bad else 0)
	return false
