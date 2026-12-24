extends SceneTree
## Goes through the hut as a player would. `walk` visits every corner with the
## keyboard, a controller and the mouse; `modes` and `courses` start each one,
## ride for a moment and come back. Nothing may fail to load.
## godot --headless --path . --fixed-fps 60 --script res://tests/switch.gd -- [walk|modes|courses]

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


func _press(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.05)


func _push(axis: JoyAxis, to: float) -> void:
	for v: float in [to * 0.5, to, to * 0.8, 0.0]:    # past the threshold once
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = v
		Input.parse_input_event(e)
		await _wait(0.04)


func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = at
		current_scene._input(e)
		await _wait(0.05)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	change_scene_to_file("res://src/ui/setup.tscn")
	await _wait(0.2)
	_check("opens on the title", current_scene is Setup and current_scene.station() == "title")
	if args.is_empty() or "walk" in args:
		await _walk()
	await _tap(KEY_SPACE)
	if args.is_empty() or "modes" in args:
		for i in Session.MODES.size():
			await _play()
			await _tap(KEY_RIGHT)      # next mode
	if args.is_empty() or "courses" in args:
		while Session.mode != Session.Mode.TIME:
			await _tap(KEY_RIGHT)
		var seen := {}
		for i in Courses.NAMES.size():
			seen[Session.course] = true
			await _play()
			await _tap(KEY_SPACE)      # to the window
			await _tap(KEY_RIGHT)
		_check("every course came up", seen.size() == Courses.NAMES.size(), seen.keys())
	print("RESULT: ", "PASS" if _bad == 0 else "FAILED")
	quit(1 if _bad else 0)


## Round the hut and back again, three ways.
func _walk() -> void:
	var menu: Setup = current_scene
	var way := {
		"keyboard": [func() -> void: await _tap(KEY_SPACE), func() -> void: await _tap(KEY_D), func() -> void: await _tap(KEY_A), func() -> void: await _tap(KEY_ESCAPE)],
		"controller": [func() -> void: await _press(JOY_BUTTON_A), func() -> void: await _push(JOY_AXIS_LEFT_X, 1.0), func() -> void: await _push(JOY_AXIS_LEFT_X, -1.0), func() -> void: await _press(JOY_BUTTON_B)],
		"mouse": [func() -> void: await _click(menu._out.position + menu._out.size * 0.5), func() -> void: await _click(menu._out.position + menu._out.size * Vector2(0.96, 0.48)),
			func() -> void: await _click(menu._out.position + menu._out.size * Vector2(0.04, 0.48)), func() -> void: await _click(Vector2.ZERO, MOUSE_BUTTON_RIGHT)],
	}
	for who: String in way:
		var ok: Callable = way[who][0]
		var next: Callable = way[who][1]
		var last: Callable = way[who][2]
		var back: Callable = way[who][3]
		for mode: int in [Session.Mode.RACE, Session.Mode.VERSUS, Session.Mode.CHAMPIONSHIP]:
			Session.mode = mode as Session.Mode
			Session.duo = false
			menu._refresh()
			await ok.call()
			var trail: Array[String] = []
			var all_seen := true
			var returned := true
			while menu.station() != "ready" and trail.size() < 9:
				trail.append(menu.steps[menu.step])
				if menu.station() != "mode":    # another mode would change the way ahead
					var first: Variant = _chosen(menu)
					var seen := {}
					for i in menu.count():
						seen[_chosen(menu)] = true
						await next.call()
					all_seen = all_seen and seen.size() == menu.count() and _chosen(menu) == first
					await last.call()
					await next.call()
					returned = returned and _chosen(menu) == first
				await ok.call()
			trail.append(menu.steps[menu.step])
			await _wait(1.0)
			_check("%s goes round, %s" % [who, Session.MODES[mode].name], trail == menu.steps, " > ".join(trail))
			_check("  arrows reach every choice and wrap", all_seen and returned)
			for i in trail.size():
				await back.call()
			_check("  and all the way back", menu.station() == "title")
	Session.mode = Session.Mode.RACE
	menu._refresh()
	await _tap(KEY_SPACE)
	await _tap(KEY_S)
	_check("down moves to the lower notices", Session.mode == 3)
	await _tap(KEY_W)
	await _tap(KEY_A)
	_check("left of the first is the championship", Session.mode == Session.Mode.CHAMPIONSHIP)
	await _tap(KEY_S)
	_check("and down from there is versus", Session.mode == Session.Mode.VERSUS)
	await _tap(KEY_D)
	await _tap(KEY_D)
	await _tap(KEY_TAB)
	_check("tab skips to the door", menu.station() == "ready")
	for i in 5:
		await _tap(KEY_ESCAPE)
	await _press(JOY_BUTTON_START)
	await _press(JOY_BUTTON_START)
	_check("so does start", menu.station() == "ready")
	for i in 5:
		await _press(JOY_BUTTON_B)
	# Hammering the buttons must not lose the way.
	for i in 40:
		var e := InputEventKey.new()
		e.keycode = [KEY_SPACE, KEY_D, KEY_ESCAPE][i % 3]
		e.physical_keycode = e.keycode
		e.pressed = true
		menu._input(e)
	await _wait(0.5)
	_check("quick presses are safe", current_scene == menu and menu.leaving < 0.0, menu.station())
	while menu.step >= 0:
		await _tap(KEY_ESCAPE)


func _chosen(menu: Setup) -> Variant:
	match menu.station():
		"course": return Session.course
		"party": return Session.duo
		"rider": return Session.riders[menu.turn()]
		"board": return Session.boards[menu.turn()]
	return Session.mode


## Skip to the door, go, ride for a moment, pause, leave.
func _play() -> void:
	var want := "%s on %s" % [Session.MODES[Session.mode].name, Session.course]
	await _tap(KEY_TAB)
	await _tap(KEY_SPACE)
	await _wait(6.0)
	var game := current_scene
	var ok: bool = game != null and game.get("field") != null and game.rider.progress.x > game.field.course.start_s + 3.0
	_check(want, ok, "s=%d, %d on the hill" % [game.rider.progress.x, game.race.entries.size()] if ok else "")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_M)
	await _wait(0.2)
	_check("back at the notice board", current_scene is Setup and current_scene.station() == "mode")
