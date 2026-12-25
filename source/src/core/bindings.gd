class_name Bindings
extends RefCounted
## Input actions, their default keyboard and controller bindings, and the
## player's own, which the options screen writes to user://settings.cfg.

const PATH := "user://settings.cfg"

## Rows of the controls screens: what the player sees, and the actions it sets.
## Up and down mean two things on the keyboard, on the ground and in the air.
const KEY_ROWS: Array[Array] = [
	["LEFT", "steer_left"], ["RIGHT", "steer_right"], ["TUCK, NOSE DOWN", "tuck", "lean_forward"], ["BRAKE, NOSE UP", "brake", "lean_back"],
	["JUMP", "jump"], ["DIG IN, SPIN", "dig"], ["GRAB, FRONT HAND", "grab_front"], ["GRAB, BACK HAND", "grab_rear"],
	["RESTART", "restart"], ["LEAVE, WHEN PAUSED", "menu"], ["SKIP A LESSON", "skip"],
]
const PAD_ROWS: Array[Array] = [
	["LEFT", "steer_left"], ["RIGHT", "steer_right"], ["TUCK", "tuck"], ["BRAKE", "brake"], ["NOSE DOWN", "lean_forward"], ["NOSE UP", "lean_back"],
	["JUMP", "jump"], ["DIG IN, SPIN", "dig"], ["GRAB, FRONT HAND", "grab_front"], ["GRAB, BACK HAND", "grab_rear"],
	["RESTART", "restart"], ["LEAVE, SKIP A LESSON", "menu", "skip"],
]
const BUTTONS := ["A", "B", "X", "Y", "VIEW", "GUIDE", "START", "L3", "R3", "LB", "RB", "D-PAD UP", "D-PAD DOWN", "D-PAD LEFT", "D-PAD RIGHT"]
const AXES := {"0-": "STICK LEFT", "0+": "STICK RIGHT", "1-": "STICK UP", "1+": "STICK DOWN", "2-": "R-STICK LEFT", "2+": "R-STICK RIGHT", "3-": "R-STICK UP", "3+": "R-STICK DOWN", "4+": "LT", "5+": "RT"}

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
	menu = ["k:M", "b:3"],
	skip = ["k:N", "b:3"],
	fullscreen = ["k:F11"],
	telemetry = ["k:F1", "b:8"],
}


## Actions each player has their own copy of.
const RIDING: Array[String] = ["steer_left", "steer_right", "lean_forward", "lean_back", "dig", "grab_rear", "grab_front", "tuck", "brake", "jump"]

## Second player on the same keyboard. Their copies of the actions start "p2_".
const SECOND := {
	p2_steer_left = ["k:Left", "a:0-", "b:13"], p2_steer_right = ["k:Right", "a:0+", "b:14"],
	p2_lean_forward = ["k:Up", "a:1-", "b:11"], p2_lean_back = ["k:Down", "a:1+", "b:12"],
	p2_tuck = ["k:Up", "a:5+"], p2_brake = ["k:Down", "a:4+"],
	p2_jump = ["k:N", "b:0"], p2_dig = ["k:B", "b:2"],
	p2_grab_front = ["k:Comma", "b:9"], p2_grab_rear = ["k:Period", "b:10"],
}


## Menus always answer to these, whatever the riding controls have become.
const MENU := {ui_accept = JOY_BUTTON_A, ui_cancel = JOY_BUTTON_B, ui_up = JOY_BUTTON_DPAD_UP, ui_down = JOY_BUTTON_DPAD_DOWN, ui_left = JOY_BUTTON_DPAD_LEFT, ui_right = JOY_BUTTON_DPAD_RIGHT}

static var _own := {}         ## Action -> codes, where the player has changed them.
static var _players := 1


## With two players the arrow keys go to the second. One controller also goes to
## the second player; with two, each has their own.
static func install(players := 1) -> void:
	_players = players
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	_own = {}
	for action: String in cfg.get_section_keys("bindings") if cfg.has_section("bindings") else PackedStringArray():
		var list: Variant = cfg.get_value("bindings", action)
		if list is Array or list is PackedStringArray:
			_own[action] = Array(list)
	var theirs := {}
	if players > 1:
		for action: String in SECOND:
			for code: String in codes(action):
				theirs[code] = true
	for action: String in MENU:
		var b := InputEventJoypadButton.new()
		b.button_index = MENU[action]
		b.device = -1
		if not InputMap.action_has_event(action, b):
			InputMap.action_add_event(action, b)
	var pads := Input.get_connected_joypads()
	for action: String in DEFAULTS.keys() + SECOND.keys():
		var second := action.begins_with("p2_")
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.12)
		InputMap.action_erase_events(action)
		if second and players < 2:
			continue
		var list := codes(action)
		if players > 1 and not second and action in RIDING and list.all(func(c: String) -> bool: return not c.begins_with("k:") or theirs.has(c)):
			list += DEFAULTS[action]      # player 2 has all of player 1's keys: fall back
		for code: String in list:
			var ev := decode(code)
			if ev == null:
				continue
			if players > 1 and (second or action in RIDING):
				if code.begins_with("k:"):
					if not second and theirs.has(code):
						continue
				elif second:
					ev.device = pads[mini(1, pads.size() - 1)] if pads.size() else 1
				elif pads.size() < 2:
					continue
				else:
					ev.device = pads[0]
			InputMap.action_add_event(action, ev)


## Everything bound to an action, first choice first.
static func codes(action: String) -> Array:
	return (_own.get(action, SECOND[action] if action.begins_with("p2_") else DEFAULTS[action]) as Array).duplicate()


static func _is_kind(code: String, pad: bool) -> bool:
	return code.begins_with("k:") != pad


## The first key or button of an action, as "k:Space", or "" if it has none.
static func first(action: String, pad: bool) -> String:
	for code: String in codes(action):
		if _is_kind(code, pad):
			return code
	return ""


## What is printed on that key or button.
static func name_of(action: String, pad := false) -> String:
	return label(first(action, pad))


static func label(code: String) -> String:
	var v := code.substr(2)
	match code.left(2):
		"k:":
			# The letter on this keyboard, not the one a US keyboard has there.
			var at := OS.find_keycode_from_string(v)
			var here := at
			if at >= KEY_A and at <= KEY_Z and DisplayServer.get_name() != "headless":
				here = Web.letter(at) if Web.here else DisplayServer.keyboard_get_keycode_from_physical(at)
			var text := OS.get_keycode_string(here if here > KEY_SPACE and here < KEY_SPECIAL else at).to_upper()
			return {"LEFT": "LEFT ARROW", "RIGHT": "RIGHT ARROW", "UP": "UP ARROW", "DOWN": "DOWN ARROW", "KP 0": "PAD 0"}.get(text, text)
		"b:":
			return BUTTONS[v.to_int()] if v.to_int() < BUTTONS.size() else "BUTTON %d" % v.to_int()
		"a:":
			return AXES.get(v, "AXIS " + v)
	return "NONE"


## The code for something just pressed, or "" if it cannot be used: Esc, Start
## and the F keys always keep their own jobs, so there is always a way out.
static func encode(e: InputEvent, pad: bool) -> String:
	if not pad and e is InputEventKey and e.pressed and not e.is_echo():
		var k: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
		if k == KEY_ESCAPE or k >= KEY_F1 and k <= KEY_F35 or k == KEY_META or k == KEY_NONE:
			return ""
		return "k:" + OS.get_keycode_string(k)
	if pad and e is InputEventJoypadButton and e.pressed and not e.button_index in [JOY_BUTTON_START, JOY_BUTTON_GUIDE]:
		return "b:%d" % e.button_index
	if pad and e is InputEventJoypadMotion and absf(e.axis_value) > 0.7:
		return "a:%d%s" % [e.axis, "+" if e.axis_value > 0.0 else "-"]
	return ""


## Gives `code` to one row of a controls screen. If another row had it, that one
## takes what this row gives up, so nothing is ever left without a key.
## `who` is 0 or 1, or 2 for controllers, which both players share.
static func rebind(who: int, row: int, code: String) -> void:
	var pad := who == 2
	var rows := rows_for(who)
	var old := first(_action(who, rows[row][1]), pad)
	if code == old:
		return
	for i in rows.size():
		for a: String in rows[i].slice(1):
			var action := _action(who, a)
			var list := codes(action)
			var mine := first(action, pad)
			if i == row:
				list.erase(code)
				if mine in list:
					list[list.find(mine)] = code
				else:
					list.push_front(code)
			elif code == mine:
				list.erase(old)
				list[list.find(code)] = old
			else:
				list.erase(code)
			_own[action] = list
			if pad and SECOND.has("p2_" + action):
				_own["p2_" + action] = codes("p2_" + action).filter(func(c: String) -> bool: return not _is_kind(c, true)) + list.filter(func(c: String) -> bool: return _is_kind(c, true))
	_store()


## Player 2 has no keys of their own for restarting and the like.
static func rows_for(who: int) -> Array[Array]:
	return PAD_ROWS if who == 2 else KEY_ROWS.slice(0, 8 if who == 1 else KEY_ROWS.size())


static func _action(who: int, action: String) -> String:
	return "p2_" + action if who == 1 and action in RIDING else action


static func action_of(who: int, row: int) -> String:
	return _action(who, rows_for(who)[row][1])


## Back to the defaults, for one controls screen.
static func reset(who: int) -> void:
	for action: String in DEFAULTS.keys() + SECOND.keys():
		var second := action.begins_with("p2_")
		if who != 2 and second != (who == 1):
			continue
		var stock: Array = SECOND[action] if second else DEFAULTS[action]
		var pad := who == 2
		_own[action] = stock.filter(func(c: String) -> bool: return _is_kind(c, pad)) + codes(action).filter(func(c: String) -> bool: return not _is_kind(c, pad))
	_store()


static func _store() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for action: String in _own:
		cfg.set_value("bindings", action, _own[action])
	cfg.save(PATH)
	install(_players)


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
