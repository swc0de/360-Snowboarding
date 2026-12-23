extends SceneTree
## Goes through the setup screen with the keyboard: every mode, then every
## course, starts, rides and comes back. Nothing may fail to load.
## godot --headless --path . --fixed-fps 60 --script res://tests/switch.gd -- [modes|courses]

var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(t: float) -> void:
	for i in int(t * 60.0):
		await process_frame


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.05)


func _check(label: String, ok: bool, note: Variant = "") -> void:
	_bad += 0 if ok else 1
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", label, note])


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	change_scene_to_file("res://src/ui/setup.tscn")
	await _wait(0.2)
	if args.is_empty() or "modes" in args:
		for i in Session.MODES.size():
			await _play()
			await _tap(KEY_RIGHT)      # next mode
	if args.is_empty() or "courses" in args:
		while Session.mode != Session.Mode.TIME:
			await _tap(KEY_RIGHT)
		await _tap(KEY_DOWN)
		var seen := {}
		for i in Courses.NAMES.size():
			seen[Session.course] = true
			await _play()
			await _tap(KEY_DOWN)
			await _tap(KEY_RIGHT)
		_check("every course came up", seen.size() == Courses.NAMES.size(), seen.keys())
	print("RESULT: ", "PASS" if _bad == 0 else "FAILED")
	quit(1 if _bad else 0)


## Start, ride for a moment, pause, leave.
func _play() -> void:
	var want := "%s on %s" % [Session.MODES[Session.mode].name, Session.course]
	await _tap(KEY_SPACE)
	await _wait(4.5)
	var game := current_scene
	var ok: bool = game != null and game.get("field") != null and game.rider.progress.x > game.field.course.start_s + 3.0
	_check(want, ok, "s=%d, %d on the hill" % [game.rider.progress.x, game.race.entries.size()] if ok else "")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_M)
	await _wait(0.2)
	_check("back at the menu", current_scene is Setup)
