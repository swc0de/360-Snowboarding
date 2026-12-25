class_name Web
extends Node
## What the browser version has to do differently, with the page's own half in
## tools/web/loader.js. In every other version `here` is false, and these do no
## more than the game always did.

const AHEAD := 15.0           ## Seconds of sound to have ready while a slope is built.

static var here := OS.has_feature("web")
static var _page: JavaScriptObject
static var _busy := 0         ## Frames until the sound mixed ahead is given up.

var _filled := false
var _esc := 0                 ## When Esc was last pressed, in milliseconds.


static func start() -> void:
	if not here or _page:
		return
	_page = JavaScriptBridge.get_interface("game")
	var me := Web.new()
	me.name = "Web"
	me.process_mode = Node.PROCESS_MODE_ALWAYS
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(me)
	# A page is only told of a controller once a button on it is pressed.
	Input.joy_connection_changed.connect(func(_pad: int, _on: bool) -> void: Bindings.install(Session.players()))


## The smallest the window can be made. A page has no say in that, so there the game fits whatever it gets.
static func smallest() -> Vector2i:
	return Vector2i.ZERO if here else Vector2i(480, 360)


## Whether the game may fill the screen now. A browser allows it just after a key or click.
static func may_fill() -> bool:
	return not here or _page != null and _page.mayFill()


static func rumble(pad: int, weak: float, strong: float, time: float) -> void:
	if here:
		_page.rumble(pad, weak, strong, time)
	else:
		Input.start_joy_vibration(pad, weak, strong, time)


## The letter printed on the key where a US keyboard has `at`.
static func letter(at: Key) -> Key:
	var text: String = _page.letter("Key" + char(at)) if _page else ""
	return OS.find_keycode_from_string(text.to_upper()) if text else at


## Before anything slow. There is no other thread to keep the music going meanwhile, so it is mixed now.
static func hold() -> void:
	if here and _page:
		_page.hold(AHEAD)
		_busy = 5


func _process(_dt: float) -> void:
	if _busy > 0:
		_busy -= 1
		if _busy == 0:
			_page.release()
	var full := get_window().mode == Window.MODE_FULLSCREEN
	if _filled and not full and Settings.fullscreen:
		# The browser's doing. Where that is what Esc does, the game never hears of the key.
		Settings.fullscreen = false
		Settings.save()
		if _page.escLeaves and Time.get_ticks_msec() - _esc > 1000:
			for down: bool in [true, false]:
				var e := InputEventKey.new()
				e.keycode = KEY_ESCAPE
				e.physical_keycode = KEY_ESCAPE
				e.pressed = down
				Input.parse_input_event(e)
	_filled = full


func _input(e: InputEvent) -> void:
	if not e.is_pressed() or not (e is InputEventKey or e is InputEventMouseButton):
		return
	if e is InputEventKey and e.keycode == KEY_ESCAPE:
		_esc = Time.get_ticks_msec()
	# Full screen since last time: the first chance to do it.
	if Settings.fullscreen and get_window().mode != Window.MODE_FULLSCREEN:
		Settings.apply.call_deferred()


func _exit_tree() -> void:
	_page = null
