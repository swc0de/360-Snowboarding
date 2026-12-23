extends SceneTree
## F3 swaps course in the running game and F4 turns rivals off and on again.
## Every time it has to load and ride.
## godot --headless --path . --fixed-fps 60 --script res://tests/switch.gd

var _n := 0
var _bad := 0
var _mine := FileAccess.get_file_as_bytes(Bindings.PATH)   # put back at the end


func _initialize() -> void:
	change_scene_to_file("res://src/core/boot.tscn")


const STEPS := [[KEY_F3, "EMBERWOOD", 4], [KEY_F3, "PROVING GROUND", 1], [KEY_F4, "EMBERWOOD", 4], [KEY_F4, "EMBERWOOD", 1], [0, "EMBERWOOD", 4]]
const EACH := 360


func _process(_dt: float) -> bool:
	_n += 1
	var i := _n / EACH
	if _n % EACH == EACH - 20:
		var game := current_scene
		var name: String = game.field.course.title
		var riders: int = game.race.entries.size()
		var ok: bool = name == STEPS[i][1] and riders == STEPS[i][2] and game.rider.progress.x > game.field.course.start_s + 5.0
		_bad += 0 if ok else 1
		print("  %s %s loads and rides with %d on the hill, s=%d" % ["ok  " if ok else "FAIL", name, riders, game.rider.progress.x])
		if STEPS[i][0]:
			_press(STEPS[i][0], true)
	elif _n % EACH == EACH - 15 and STEPS[i][0]:
		_press(STEPS[i][0], false)
	if i == STEPS.size() - 1 and _n % EACH == EACH - 10:
		if _mine.size():
			FileAccess.open(Bindings.PATH, FileAccess.WRITE).store_buffer(_mine)
		print("RESULT: ", "PASS" if _bad == 0 else "FAILED")
		quit(1 if _bad else 0)
	return false


func _press(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
