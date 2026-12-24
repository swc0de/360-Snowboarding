extends SceneTree
## Rides a whole course in the real game with nothing but key presses, or nothing
## but a controller, from the countdown to the results.
## godot --headless --path . --fixed-fps 60 --script res://tests/finish.gd -- <course> <keys|pad>

const LIMIT := 200.0

var _held := {}
var _axes := {}


func _initialize() -> void:
	_run.call_deferred()


func _key(code: Key, down: bool) -> void:
	if _held.get(code, false) == down:
		return
	_held[code] = down
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _button(b: JoyButton, down: bool) -> void:
	if _held.get("b%d" % b, false) == down:
		return
	_held["b%d" % b] = down
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)


func _axis(a: JoyAxis, v: float) -> void:
	if absf(_axes.get(a, 0.0) - v) < 0.01:
		return
	_axes[a] = v
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var keys := args[1] == "keys"
	Session.course = args[0]
	Session.mode = Session.Mode.TIME
	Session.alone = true
	change_scene_to_file("res://src/core/main.tscn")
	await process_frame
	await process_frame
	var game := current_scene
	var hand := Pilot.new()
	var want := RiderControls.new()
	var frames := 0
	var falls := [0]
	game.rider.crashed.connect(func(_i: float) -> void: falls[0] += 1)
	while game._hud.card != "finish" and frames < LIMIT * 60.0:
		hand.drive(game.rider, want)
		if keys:
			var now: float = game.seats[0].input.controls.steer
			_key(KEY_D, want.steer > now + 0.06 or want.steer > 0.70)
			_key(KEY_A, want.steer < now - 0.06 or want.steer < -0.70)
			_key(KEY_SHIFT, absf(want.steer) > 0.85 or want.spin)
			_key(KEY_W, want.tuck or want.lean > 0.35)
			_key(KEY_S, want.brake or want.lean < -0.35)
			_key(KEY_SPACE, want.charge)
		else:
			_axis(JOY_AXIS_LEFT_X, signf(want.steer) * pow(absf(want.steer), 0.8))
			_axis(JOY_AXIS_LEFT_Y, -want.lean)
			_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if want.tuck else 0.0)
			_axis(JOY_AXIS_TRIGGER_LEFT, 1.0 if want.brake else 0.0)
			_button(JOY_BUTTON_A, want.charge)
			_button(JOY_BUTTON_X, want.spin)
		await process_frame
		frames += 1
	var ok: bool = game._hud.card == "finish" and game._hud.pad != keys
	print("%s with %s: %s, %d falls" % [args[0], "the keyboard" if keys else "a controller", game._hud.headline if ok else "DID NOT FINISH at %d m" % game.rider.progress.x, falls[0]])
	print("RESULT: ", "PASS" if ok else "FAILED")
	quit(0 if ok else 1)
