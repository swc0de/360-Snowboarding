class_name Bindings
extends RefCounted
## Input actions and their default keyboard and controller bindings.
## Overrides are read from user://settings.cfg, ready for the options screen.

const PATH := "user://settings.cfg"

const LABELS := {
	steer_left = "Steer left", steer_right = "Steer right", lean_forward = "Nose down (air)",
	lean_back = "Nose up (air)", dig = "Dig edge / spin (air)",
	grab_rear = "Grab, back hand", grab_front = "Grab, front hand", tuck = "Tuck", brake = "Brake",
	jump = "Crouch / jump", restart = "Restart", pause = "Pause", picture = "Picture: 520 or 240 lines",
	course = "Next course", rivals = "Rivals on or off", fullscreen = "Fullscreen", telemetry = "Telemetry",
}

## "k:" key name, "b:" joypad button index, "a:" joypad axis and sign.
const DEFAULTS := {
	steer_left = ["k:A", "k:Left", "a:0-", "b:13"],
	steer_right = ["k:D", "k:Right", "a:0+", "b:14"],
	lean_forward = ["k:W", "k:Up", "a:1-", "b:11"],
	lean_back = ["k:S", "k:Down", "a:1+", "b:12"],
	dig = ["k:Shift", "b:2"],
	grab_rear = ["k:K", "k:E", "b:10"],
	grab_front = ["k:J", "k:Q", "b:9"],
	tuck = ["k:W", "k:Up", "a:5+"],
	brake = ["k:S", "k:Down", "a:4+"],
	jump = ["k:Space", "b:0"],
	restart = ["k:R", "b:4"],
	pause = ["k:Escape", "b:6"],
	picture = ["k:F2"],
	course = ["k:F3"],
	rivals = ["k:F4"],
	fullscreen = ["k:F11"],
	telemetry = ["k:F1", "b:8"],
}


static func install() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for action: String in DEFAULTS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.12)
		InputMap.action_erase_events(action)
		for code: String in cfg.get_value("bindings", action, DEFAULTS[action]):
			var ev := decode(code)
			if ev:
				InputMap.action_add_event(action, ev)


static func decode(code: String) -> InputEvent:
	var v := code.substr(2)
	match code.left(2):
		"k:":
			var k := InputEventKey.new()
			k.physical_keycode = OS.find_keycode_from_string(v)
			return k if k.physical_keycode != KEY_NONE else null
		"b:":
			var b := InputEventJoypadButton.new()
			b.button_index = v.to_int() as JoyButton
			b.device = -1
			return b
		"a:":
			var a := InputEventJoypadMotion.new()
			a.axis = v.left(-1).to_int() as JoyAxis
			a.axis_value = 1.0 if v.ends_with("+") else -1.0
			a.device = -1
			return a
	push_warning("Unknown binding " + code)
	return null
