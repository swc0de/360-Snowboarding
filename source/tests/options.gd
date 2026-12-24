extends SceneTree
## Options, controls and records, through real input events: from the title, and
## from a pause in the middle of a run.
## godot --headless --path . --fixed-fps 60 --script res://tests/options.gd

var _bad := 0
var menu: Setup
var sheet: Sheet


func _initialize() -> void:
	_run.call_deferred()


func _wait(t: float) -> void:
	for i in ceili(t * 60.0):
		await process_frame


func _check(label: String, ok: bool, note: Variant = "") -> void:
	_bad += 0 if ok else 1
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", label, note])


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _tap(code: Key, times := 1) -> void:
	for i in times:
		_key(code, true)
		await _wait(0.04)
		_key(code, false)
		await _wait(0.04)


func _press(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.04)


func _axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await _wait(0.04)


func _saved(section: String, key: String) -> Variant:
	var cfg := ConfigFile.new()
	cfg.load(Settings.PATH)
	return cfg.get_value(section, key, null)


func _music() -> Music:
	return root.get_node_or_null("Music") as Music


func _run() -> void:
	change_scene_to_file("res://src/ui/setup.tscn")
	await _wait(1.5)
	menu = current_scene
	sheet = menu.sheet
	_check("the hut has its own tune", _music() != null and _music()._names[_music()._on] == "hut" and _music()._decks[_music()._on].playing)
	await _sliders()
	await _remap()
	await _records()
	await _in_the_run()
	print("RESULT: ", "PASS" if _bad == 0 else "FAILED")
	quit(1 if _bad else 0)


func _sliders() -> void:
	print("Options")
	await _tap(KEY_D, 2)
	await _tap(KEY_SPACE)
	_check("options open from the title", sheet.page == "options" and not menu._page.visible, sheet.page)
	var bus := AudioServer.get_bus_index("Music")
	await _tap(KEY_LEFT, 12)
	_check("music goes down to silence and stops there", Settings.music == 0 and AudioServer.is_bus_mute(bus) and _saved("audio", "music") == 0)
	await _tap(KEY_RIGHT, 5)
	_check("and up again", Settings.music == 5 and not AudioServer.is_bus_mute(bus))
	await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT, 12)
	_check("sound stops at ten", Settings.sound == 10 and _saved("audio", "sound") == 10)
	await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT)
	_check("picture goes to HD at once", Settings.picture == 2 and menu._world.size.y == clampi(root.size.y, 520, 1080), menu._world.size)
	await _tap(KEY_LEFT)
	_check("and back to 520", menu._world.size.y == 520 and _saved("video", "picture") == 1)
	await _tap(KEY_DOWN, 2)
	await _tap(KEY_SPACE)
	_check("rumble switches off", not Settings.rumble and _saved("input", "rumble") == false)
	await _tap(KEY_SPACE)


func _remap() -> void:
	print("Keys")
	await _tap(KEY_DOWN)
	await _tap(KEY_SPACE)
	_check("player 1's keys", sheet.page == "keys0")
	await _tap(KEY_DOWN, 4)
	await _tap(KEY_SPACE)
	_check("waits for a key", sheet.listening)
	await _tap(KEY_F5)
	_check("refuses keys that have a job", sheet.listening and sheet.note != "")
	await _tap(KEY_ESCAPE)
	_check("esc leaves it alone", not sheet.listening and sheet.page == "keys0" and Bindings.first("jump", false) == "k:Space")
	await _tap(KEY_SPACE)
	await _tap(KEY_G)
	_check("jump moves to G", Bindings.codes("jump") == ["k:G", "b:0"] and _saved("bindings", "jump") == ["k:G", "b:0"], Bindings.codes("jump"))
	await _tap(KEY_SPACE)
	await _tap(KEY_D)
	_check("taking right's key swaps the two", Bindings.first("jump", false) == "k:D" and Bindings.first("steer_right", false) == "k:G", [Bindings.codes("jump"), Bindings.codes("steer_right")])
	await _tap(KEY_SPACE)
	await _tap(KEY_LEFT)
	_check("a spare key is simply taken over", Bindings.first("jump", false) == "k:Left" and not "k:Left" in Bindings.codes("steer_left"), Bindings.codes("steer_left"))
	for i in Bindings.KEY_ROWS.size():
		_check("  %s has a key" % Bindings.KEY_ROWS[i][0].to_lower(), Bindings.first(Bindings.KEY_ROWS[i][1], false) != "", Bindings.name_of(Bindings.KEY_ROWS[i][1]))
	await _tap(KEY_UP, 6)
	_check("the list wraps", sheet.at == sheet._rows.size() - 2, sheet._rows[sheet.at])
	await _tap(KEY_SPACE)
	var same := true
	for a: String in Bindings.DEFAULTS:
		var stock: Array = Bindings.DEFAULTS[a].duplicate()
		var now := Bindings.codes(a)
		stock.sort()
		now.sort()
		same = same and stock == now
	_check("reset brings every default back", same)
	await _tap(KEY_ESCAPE)
	_check("esc goes up one page", sheet.page == "options" and sheet.at == 5)
	await _tap(KEY_DOWN)
	await _tap(KEY_SPACE)
	await _tap(KEY_DOWN, 4)
	await _tap(KEY_SPACE)
	await _tap(KEY_W)
	_check("player 2 cannot take player 1's keys", sheet.page == "keys1" and sheet.listening and Bindings.first("p2_jump", false) == "k:N", sheet.note)
	await _tap(KEY_L)
	_check("but can have a free one", Bindings.first("p2_jump", false) == "k:L")
	await _tap(KEY_ESCAPE)
	print("Controller")
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_A)
	_check("a controller opens its own page", sheet.page == "pad" and sheet.pad)
	for i in 6:
		await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_A)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check("jump moves to RB, grab to A, for both players", Bindings.first("jump", true) == "b:10" and Bindings.first("grab_rear", true) == "b:0" and Bindings.first("p2_jump", true) == "b:10", [Bindings.codes("jump"), Bindings.codes("p2_jump")])
	_check("keys are untouched by that", Bindings.first("jump", false) == "k:Space" and Bindings.first("p2_jump", false) == "k:L")
	await _press(JOY_BUTTON_A)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 0.4)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_check("a trigger will do too", Bindings.first("jump", true) == "a:5+" and Bindings.first("tuck", true) == "b:10", [Bindings.codes("jump"), Bindings.codes("tuck"), sheet.listening, sheet.at])
	Bindings.reset(2)
	Bindings.reset(1)
	await _press(JOY_BUTTON_B)
	await _press(JOY_BUTTON_B)
	_check("B backs out to the title", sheet.page == "" and menu._page.visible and menu.station() == "title")
	# With arrows as player 1's keys, Versus must still leave them something.
	Bindings.rebind(0, 0, "k:Left")
	Bindings.install(2)
	_check("versus falls back when player 2 has the key", not InputMap.action_get_events("steer_left").is_empty(), InputMap.action_get_events("steer_left").size())
	Bindings.install(1)
	Bindings.reset(0)


func _records() -> void:
	print("Records")
	Records.submit("race", "emberwood", 75.5)
	Records.submit("tricks", "scrapyard", 9000, true)
	await _tap(KEY_A)
	await _tap(KEY_SPACE)
	_check("records open from the title", sheet.page == "records")
	_check("and show the results", sheet._best["emberwood"][1] == "1'15:50" and sheet._best["scrapyard"][4] == "9000", sheet._best["emberwood"])
	await _tap(KEY_RIGHT)
	await _tap(KEY_SPACE)
	_check("one press does not erase", Records.best("race", "emberwood") > 0.0)
	await _tap(KEY_LEFT)
	await _tap(KEY_RIGHT)
	await _tap(KEY_SPACE)
	_check("nor does one press after moving away", Records.best("race", "emberwood") > 0.0)
	await _tap(KEY_SPACE)
	_check("two in a row do", Records.best("race", "emberwood") == 0.0 and Records.best("tricks", "scrapyard") == 0.0)
	await _tap(KEY_ESCAPE)
	_check("back at the title", sheet.page == "" and menu.station() == "title")


func _in_the_run() -> void:
	print("In a run")
	Setup._been = true
	Session.mode = Session.Mode.TIME
	Session.course = "kilowatt"
	change_scene_to_file("res://src/core/main.tscn")
	await _wait(5.0)
	var game := current_scene
	sheet = game._sheet
	_check("its tune repeats from after the introduction", (_music()._decks[_music()._on].stream as AudioStreamOggVorbis).loop_offset > 0.0)
	_check("the course has its own tune", _music()._names[_music()._on] == "kilowatt")
	var other: AudioStreamPlayer = _music()._decks[1 - _music()._on]
	_check("and the hut's has faded out", not other.playing)
	await _tap(KEY_ESCAPE)
	_check("esc brings up the pause menu", sheet.page == "pause" and game._paused)
	await _tap(KEY_DOWN, 2)
	await _tap(KEY_SPACE)
	await _tap(KEY_DOWN, 2)
	await _tap(KEY_RIGHT)
	_check("the picture changes mid-run", game.seats[0].world.size.y == clampi(root.size.y, 520, 1080), game.seats[0].world.size)
	await _tap(KEY_LEFT)
	await _tap(KEY_DOWN, 3)
	await _tap(KEY_SPACE)
	await _tap(KEY_DOWN, 4)
	await _tap(KEY_SPACE)
	await _tap(KEY_M)
	_check("shortcut keys can be bound without setting them off", current_scene == game and Bindings.first("jump", false) == "k:M" and Bindings.first("menu", false) == "k:Space")
	await _tap(KEY_ESCAPE, 2)
	_check("esc climbs back to the pause menu", sheet.page == "pause" and game._paused, sheet.page)
	await _tap(KEY_ESCAPE)
	_check("and rides on", not game._paused and sheet.page == "")
	game.rider.place(90, 0, 14)
	_key(KEY_M, true)
	await _wait(0.4)
	_check("the new jump key works straight away", game.rider.charge > 0.3, game.rider.charge)
	_key(KEY_M, false)
	Bindings.reset(0)
	await _press(JOY_BUTTON_START)
	_check("start pauses", sheet.page == "pause")
	await _axis(JOY_AXIS_LEFT_Y, 1.0)
	await _axis(JOY_AXIS_LEFT_Y, 0.0)
	await _press(JOY_BUTTON_A)
	_check("restart with the stick and A", not game._paused and game.rider.locked)
	await _press(JOY_BUTTON_START)
	await _press(JOY_BUTTON_START)
	_check("start again rides on", not game._paused)
	await _tap(KEY_ESCAPE)
	var spot: Vector2 = sheet._out.position + Vector2(60, sheet._row_y(3) + 4) * sheet._out.size.y / 240.0
	var move := InputEventMouseMotion.new()
	move.position = spot
	game._input(move)
	_check("the mouse points at a row", sheet.at == 3, sheet.at)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = spot
	game._input(click)
	await _wait(1.0)
	_check("and a click on it leaves", current_scene is Setup and current_scene.station() == "mode")
	_check("with the hut's tune again", _music()._names[_music()._on] == "hut")
