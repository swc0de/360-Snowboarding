class_name Sheet
extends Control
## The lists laid over the game: pause, options, controls and records. The hut and
## the hill use the same ones. Laid out at 240 lines, like all lettering.

signal closed                 ## Backed out of the first page.
signal chose(what: String)    ## "resume", "restart" or "leave".
signal changed                ## A setting was altered.

const LINES := 240
const INK := Color(0.05, 0.04, 0.06)
const ORANGE := Color(0.90, 0.38, 0.06)
const BLUE := Color(0.10, 0.26, 0.66)
const HEADS := {pause = "PAUSED", options = "OPTIONS", records = "RECORDS", keys0 = "KEYS: PLAYER 1", keys1 = "KEYS: PLAYER 2", pad = "CONTROLLER", credits = "CREDITS"}
const WHO := {keys0 = 0, keys1 = 1, pad = 2}
const TUNES: Array[Array] = [
	["THE HUT", "FUNKED UP", "JOTH"], ["EMBERWOOD", "SPACE BASS", "FUPI"], ["LANTERNFALL", "ENTER THE PARTY", "KEVIN MACLEOD"],
	["GLASSTHROAT", "BLACK DIAMOND", "JOTH"], ["KILOWATT", "CLUB DIVER", "KEVIN MACLEOD"], ["THE WHITE ROOM", "HYPER ULTRA-RACING", "CYNICMUSIC"],
	["BLACKVENT", "IN A HEARTBEAT", "KEVIN MACLEOD"], ["DEADLODE", "SOUTHERN GOTHIC", "KEVIN MACLEOD"], ["WRECKWATER", "AURORA", "KIM LIGHTYEAR"],
	["PARK AND WINS", "GOT FUNK", "KEVIN MACLEOD"], ["OTHER FINISHES", "ACES HIGH", "KEVIN MACLEOD"]]
const THANKS: Array[String] = [
	"KEVIN MACLEOD: INCOMPETECH.COM, CUT TO REPEAT", "LICENCE: CREATIVECOMMONS.ORG/LICENSES/BY/4.0", "KIM LIGHTYEAR: OPENGAMEART.ORG, LICENSES/BY/3.0", "",
	"SOUNDS RECORDED BY, FROM FREESOUND.ORG:",
	"NOX SOUND, TRP, CRIBBLER, KYLES, CRAIGSMITH,", "QUBODUP, JULIEN MATTHEY, OSIRUSWALTZ, MISJOC,", "HOWARDV, ADHARCA, MHTAYLOR67, NOISYREDFOX,",
	"FLORIANREICHELT, LILMATI, PARTHEEBAN,", "UBERBOSSER, MARIAYOLANDA511, MCMIKAI"]
const COLUMNS: Array[Array] = [["RACE", "race"], ["TIME", "time"], ["GATES", "gates"], ["TRICKS", "tricks"]]

var page := ""                ## "" when put away.
var at := 0                   ## The row in hand.
var listening := false        ## Waiting for a key or button to bind.
var pad := false
var restarts := true          ## Whether the pause menu offers to start over.
var note := ""                ## A word about what just happened.
var _rows: Array[String] = []
var _back: Array[Array] = []  # [page, row] to go back to.
var _age := 0.0
var _sure := false            # Erase has been pressed once.
var _best := {}               # Records as shown.
var _tour := ""
var _stick := Vector2.ZERO
var _view := SubViewport.new()
var _out := TextureRect.new()
var _list := Control.new()
var _tick: AudioStreamPlayer
var _knock: AudioStreamPlayer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_list.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_list.draw.connect(_paint)
	_view.add_child(_list)
	_out.texture = _view.get_texture()
	_out.material = Materials.shader("hud")
	_out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_out.stretch_mode = TextureRect.STRETCH_SCALE
	_out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_out)


func _ready() -> void:
	_tick = _sound(Sounds.shot("flick"), -10.0)
	_knock = _sound(Sounds.shot("take"), -7.0)


func _sound(s: AudioStream, level: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = level
	p.bus = &"Sound"
	add_child(p)
	return p


func layout(area: Rect2) -> void:
	_view.size = Vector2i(roundi(LINES * SegFont.GRID * area.size.x / area.size.y), roundi(LINES * SegFont.GRID))
	_list.scale = Vector2.ONE * SegFont.GRID
	_list.size = Vector2(_view.size) / SegFont.GRID
	_out.position = area.position
	_out.size = area.size


func open(name: String) -> void:
	_back.clear()
	_turn(name, 0)


func put_away() -> void:
	page = ""
	visible = false
	listening = false


func _turn(name: String, row: int) -> void:
	page = name
	at = row
	_age = 0.0
	_sure = false
	note = ""
	listening = false
	visible = true
	match name:
		"pause": _rows.assign(["RIDE ON", "RESTART", "OPTIONS", "LEAVE"] if restarts else ["RIDE ON", "OPTIONS", "GIVE UP"])
		"options": _rows.assign(["MUSIC", "SOUND", "PICTURE", "FULLSCREEN", "RUMBLE", "KEYS: PLAYER 1", "KEYS: PLAYER 2", "CONTROLLER", "CREDITS", "DONE"])
		"credits": _rows.assign(["DONE"])
		"records":
			_rows.assign(["DONE", "ERASE ALL"])
			_read_records()
		_:
			_rows.clear()
			for r in Bindings.rows_for(WHO[name]):
				_rows.append(r[0])
			_rows.append_array(["RESET TO DEFAULTS", "DONE"])


func _go(name: String) -> void:
	_back.append([page, at])
	_turn(name, 0)


func _leave() -> void:
	_knock.play()
	if _back.is_empty():
		put_away()
		closed.emit()
		return
	var to: Array = _back.pop_back()
	_turn(to[0], to[1])


func _process(dt: float) -> void:
	if visible:
		_age += dt
		_list.queue_redraw()


# --- Input ------------------------------------------------------------------

## True if the event was meant for the sheet.
func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	if e is InputEventKey:
		pad = false
	elif e is InputEventJoypadButton:
		pad = true
	if listening:
		_listen(e)
		return true
	var go := Vector2i.ZERO
	if e is InputEventJoypadMotion:
		var was := _stick
		_note_stick(e)
		go = Vector2i(int(_stick.x) if _stick.x != was.x else 0, int(_stick.y) if _stick.y != was.y else 0)
		pad = pad or go != Vector2i.ZERO
	elif e is InputEventMouseMotion:
		var over := _row_under(e.position)
		if over >= 0 and over != at:
			at = over
			_sure = false
		return true
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			_leave()
		elif e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _row_under(e.position) >= 0:
			at = _row_under(e.position)
			if _slides():
				_nudge(-1 if _spot(e.position).x < _value_x() + 40.0 else 1)
			else:
				_press()
		return true
	elif e.is_action_pressed("ui_cancel") or e is InputEventKey and e.pressed and e.keycode == KEY_BACKSPACE and not e.is_echo():
		_leave()
	elif e.is_action_pressed("ui_up", true):
		go.y = -1
	elif e.is_action_pressed("ui_down", true):
		go.y = 1
	elif e.is_action_pressed("ui_left", true):
		go.x = -1
	elif e.is_action_pressed("ui_right", true):
		go.x = 1
	elif e.is_action_pressed("ui_accept") or e.is_action_pressed("jump"):
		_press()
	elif e.is_action_pressed("lean_forward"):
		go.y = -1
	elif e.is_action_pressed("lean_back"):
		go.y = 1
	elif e.is_action_pressed("steer_left"):
		go.x = -1
	elif e.is_action_pressed("steer_right"):
		go.x = 1
	else:
		return false
	if page != "" and go.y:
		at = posmod(at + go.y, _rows.size())
		_sure = false
		note = ""
		_tick.play()
	elif page == "records" and go.x:
		at = posmod(at + go.x, _rows.size())
		_sure = false
		_tick.play()
	elif page != "" and go.x and _slides():
		_nudge(go.x)
	return true


func _note_stick(e: InputEventJoypadMotion) -> void:
	if e.axis == JOY_AXIS_LEFT_X:
		_stick.x = signf(e.axis_value) if absf(e.axis_value) > 0.6 else (0.0 if absf(e.axis_value) < 0.35 else _stick.x)
	elif e.axis == JOY_AXIS_LEFT_Y:
		_stick.y = signf(e.axis_value) if absf(e.axis_value) > 0.6 else (0.0 if absf(e.axis_value) < 0.35 else _stick.y)


## Rows that left and right change.
func _slides() -> bool:
	return page == "options" and at < 5


func _nudge(by: int) -> void:
	match _rows[at]:
		"MUSIC": Settings.music = clampi(Settings.music + by, 0, 10)
		"SOUND": Settings.sound = clampi(Settings.sound + by, 0, 10)
		"PICTURE": Settings.picture = posmod(Settings.picture + by, Settings.PICTURES.size())
		"FULLSCREEN": Settings.fullscreen = not Settings.fullscreen
		"RUMBLE":
			Settings.rumble = not Settings.rumble
			for joy in Input.get_connected_joypads() if Settings.rumble else []:
				Input.start_joy_vibration(joy, 0.4, 0.6, 0.2)
	Settings.apply()
	Settings.save()
	_tick.play()
	changed.emit()


func _press() -> void:
	if _slides():
		_nudge(1)
		return
	_knock.play()
	var row := _rows[at]
	if row == "DONE":
		_leave()
	elif page == "pause":
		match row:
			"RIDE ON": chose.emit("resume")
			"RESTART": chose.emit("restart")
			"LEAVE", "GIVE UP": chose.emit("leave")
			"OPTIONS": _go("options")
	elif page == "options":
		_go(["keys0", "keys1", "pad", "credits"][at - 5])
	elif page == "records":
		if _sure:
			Records.erase()
			_read_records()
			note = "ALL GONE"
			at = 0
		_sure = not _sure and at == 1
	elif at == _rows.size() - 2:
		Bindings.reset(WHO[page])
		note = "DEFAULTS ARE BACK"
	else:
		listening = true
		note = ""


## The next key or button goes to the row in hand.
func _listen(e: InputEvent) -> void:
	var who: int = WHO[page]
	if e is InputEventJoypadMotion:
		_note_stick(e)
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START \
			or e is InputEventMouseButton and e.pressed:
		listening = false
		return
	if e.is_released() and not e is InputEventJoypadMotion:
		return
	var code := Bindings.encode(e, who == 2)
	if code == "":
		if e is InputEventKey and not e.is_echo():
			note = "NOT WITH A CONTROLLER KEY" if who == 2 else "THAT KEY HAS ITS OWN JOB"
			if who == 2:
				note = "PRESS A BUTTON ON THE CONTROLLER"
		return
	if who == 1:
		# In Versus both sets are live at once.
		for i in Bindings.rows_for(0).size():
			if Bindings.first(Bindings.action_of(0, i), false) == code:
				note = "PLAYER 1 USES " + Bindings.label(code)
				return
	Bindings.rebind(who, at, code)
	listening = false
	_knock.play()


func _read_records() -> void:
	_best = {}
	for name: String in Courses.NAMES:
		var line: Array[String] = [Courses.titles(name)[0]]
		for c in COLUMNS:
			var v := Records.best(c[1], name)
			line.append("-" if v <= 0.0 else (str(int(v)) if c[1] == "tricks" else Hud.clock(v)))
		if name != "proving" or line.slice(1).any(func(t: String) -> bool: return t != "-"):
			_best[name] = line
	var top := int(Records.best(Records.TOUR, "points"))
	var titles := int(Records.best(Records.TOUR, "titles"))
	_tour = "" if top == 0 else "CHAMPIONSHIP   BEST %d POINTS   WON %s" % [top, "ONCE" if titles == 1 else "%d TIMES" % titles]


# --- Lettering --------------------------------------------------------------

func _spot(p: Vector2) -> Vector2:
	return (p - _out.position) * LINES / _out.size.y


func _row_under(p: Vector2) -> int:
	var q := _spot(p)
	for i in _rows.size():
		if Rect2(0, _row_y(i) - 1, _list.size.x, _row_step()).has_point(q) and (page != "records" or (q.x < _list.size.x * 0.5) == (i == 0)):
			return i
	return -1


func _row_step() -> float:
	return {"pause": 19.0, "options": 15.0, "records": 14.0}.get(page, 11.0)


func _row_y(i: int) -> float:
	if page == "records":
		return 206.0
	if page == "credits":
		return 211.0
	var gap := 4.0 if WHO.has(page) and i >= _rows.size() - 2 else 0.0   # sets RESET and DONE apart from the keys
	return ({"pause": 80.0, "options": 48.0}.get(page, 44.0) as float) + i * _row_step() + gap


func _value_x() -> float:
	return _list.size.x * 0.5 + 8.0


func _text(x: float, y: float, text: String, style: Dictionary, ramp: Array[Color], align := 0.0) -> void:
	SegFont.draw(_list, Vector2(x, y), text, style, ramp, align)


func _slab(x: float, y: float, w: float, h: float, c: Color) -> void:
	var lean := h * 0.30
	_list.draw_colored_polygon(PackedVector2Array([Vector2(x + lean, y), Vector2(x + w + lean, y), Vector2(x + w, y + h), Vector2(x, y + h)]), c)


func _paint() -> void:
	if page == "":
		return
	var w := _list.size.x
	_list.draw_rect(Rect2(Vector2.ZERO, _list.size), Color(INK, 0.78 if page != "pause" else 0.55))
	var slide := -(1.0 - ease(minf(_age / 0.18, 1.0), 0.35)) * w
	var head: String = HEADS[page]
	var wide := SegFont.width(head, SegFont.MED)
	_slab(slide - 14, 13, wide + 36, 14, ORANGE)
	_slab(slide + wide + 26, 13, 5, 14, BLUE)
	_text(slide + 14, 14, head, SegFont.MED, SegFont.SNOW)
	match page:
		"pause": _paint_pause(slide)
		"options": _paint_options(slide)
		"records": _paint_records(slide)
		"credits": _paint_credits(slide)
		_: _paint_keys(slide)
	if note != "":
		_text(w - 14, 16, note, SegFont.SMALL, SegFont.GOLD, 1.0)
	var foot := "A: OK   B: BACK" if pad else "SPACE: OK   ESC: BACK"
	if listening:
		foot = "START: LEAVE IT" if pad else "ESC: LEAVE IT"
	elif _slides():
		foot = "STICK: CHANGE   B: BACK" if pad else "LEFT, RIGHT: CHANGE   ESC: BACK"
	_text(14, 227, foot, SegFont.SMALL, SegFont.FROST)


func _paint_pause(slide: float) -> void:
	for i in _rows.size():
		var y := _row_y(i)
		var on := i == at
		var x := 22.0 + slide * (1.0 + i * 0.3)
		_slab(-20 + slide, y - 2, 132.0 + (10.0 if on else 0.0), 16, ORANGE if on else Color(INK, 0.72))
		_text(x + (6 if on else 0), y, _rows[i], SegFont.MED, SegFont.SNOW if on else SegFont.FROST)


func _paint_options(slide: float) -> void:
	var x := _value_x() + slide
	for i in _rows.size():
		var y := _row_y(i)
		if i == at:
			_bar(y, SegFont.height(SegFont.MED), slide)
		var value := SegFont.SNOW if i == at else SegFont.GOLD
		_text(22 + slide, y, _rows[i], SegFont.MED, SegFont.SNOW if i == at else SegFont.FROST)
		match _rows[i]:
			"MUSIC", "SOUND":
				var v := Settings.music if i == 0 else Settings.sound
				for k in 10:
					_slab(x + k * 8, y + 2.5, 5.5, 7, (SegFont.GOLD[0].lerp(ORANGE, k / 10.0)) if k < v else Color(0.24, 0.22, 0.25))
			"PICTURE": _text(x, y, Settings.PICTURES[Settings.picture], SegFont.MED, value)
			"FULLSCREEN": _text(x, y, "ON" if Settings.fullscreen else "OFF", SegFont.MED, value)
			"RUMBLE": _text(x, y, "ON" if Settings.rumble else "OFF", SegFont.MED, value)


func _paint_credits(slide: float) -> void:
	var x := 14.0 + slide
	var y := 36.0
	for line in TUNES:
		_text(x, y, line[0], SegFont.SMALL, SegFont.FROST)
		_text(x + 84, y, line[1], SegFont.SMALL, SegFont.SNOW)
		_text(x + 190, y, line[2], SegFont.SMALL, SegFont.GOLD)
		y += 8.0
	y += 4.0
	var terms := true          # who has to be named, until the gap
	for line in THANKS:
		_text(x, y, line, SegFont.SMALL, SegFont.GOLD if terms else SegFont.FROST)
		terms = terms and line != ""
		y += 8.0 if line != "" else 4.0
	_bar(_row_y(0), SegFont.height(SegFont.SMALL), slide)
	_text(22 + slide, _row_y(0), _rows[0], SegFont.SMALL, SegFont.SNOW)


## Behind the row in hand, whose lettering is `line` tall.
func _bar(y: float, line: float, slide: float) -> void:
	var tall := _row_step() - 1.0
	_slab(-20 + slide, y + (line - tall) * 0.5, _list.size.x - 10, tall, Color(ORANGE, 0.85))


func _paint_keys(slide: float) -> void:
	var who: int = WHO[page]
	for i in _rows.size():
		var y := _row_y(i)
		if i == at:
			_bar(y, SegFont.height(SegFont.SMALL), slide)
		_text(22 + slide, y, _rows[i], SegFont.SMALL, SegFont.SNOW if i == at else SegFont.FROST)
		if i < _rows.size() - 2:
			var text := Bindings.name_of(Bindings.action_of(who, i), who == 2)
			if listening and i == at:
				text = ("PRESS A BUTTON" if who == 2 else "PRESS A KEY") if fmod(_age, 0.6) < 0.4 else ""
			_text(_value_x() + slide, y, text, SegFont.SMALL, SegFont.SNOW if i == at else SegFont.GOLD)


func _paint_records(slide: float) -> void:
	var w := _list.size.x
	# The last column ends 22 from the edge; in a narrow window they never stand closer than 36.
	var step := maxf((w - 140.0) / COLUMNS.size(), 36.0)
	var left := w - 22.0 - step * COLUMNS.size()
	for c in COLUMNS.size():
		_text(left + step * (c + 1) + slide, 44, COLUMNS[c][0], SegFont.SMALL, SegFont.FROST, 1.0)
	var y := 58.0
	var tall := minf(20.0, floorf(130.0 / maxi(_best.size(), 1)))      # up to ten slopes above the total
	var odd := false
	for name: String in _best:
		var line: Array = _best[name]
		odd = not odd
		_slab(-20 + slide, y - 3, w + 10, minf(16.0, tall - 1.0), Color(INK, 0.6) if odd else Color(0.16, 0.15, 0.20, 0.6))
		_text(14 + slide, y + 1, line[0], SegFont.SMALL, SegFont.SNOW)
		for c in COLUMNS.size():
			_text(left + step * (c + 1) + slide, y + 1, line[c + 1], SegFont.SMALL, SegFont.GOLD if line[c + 1] != "-" else SegFont.FROST, 1.0)
		y += tall
	_text(14 + slide, 190, _tour, SegFont.SMALL, SegFont.GOLD)
	for i in 2:
		var x := 22.0 if i == 0 else w * 0.5 + 10.0
		var label := _rows[i] if i == 0 or not _sure else "SURE? PRESS AGAIN"
		if i == at:
			_slab(x - 9, 205, SegFont.width(label, SegFont.MED) + 14, 14, ORANGE)
		_text(x, 206, label, SegFont.MED, SegFont.SNOW if i == at else SegFont.FROST)
