class_name Setup
extends Control
## Choose what to play: mode, course, riders and boards on one screen. The full
## set of menus replaces this in stage 7. Drawn at 240 lines like the HUD, with
## the rider turning in a small 3D window.

const LINES := 240
const INK := Color(0.05, 0.08, 0.17)
const RIDER_BARS: Array[String] = ["SPEED", "TURN", "JUMP", "BALANCE"]

var row := 0
var _rows: Array[String] = []
var _nudge := 0.0            # Slides the changed value in.
var _nudge_side := 1.0
var _pad := false
var _stick := Vector2.ZERO   # Last stick direction, so holding it moves once.
var _canvas := SubViewport.new()
var _page := Control.new()
var _out := TextureRect.new()
var _booth := SubViewport.new()
var _dolls: Array[RiderModel] = [null, null]
var _pose := RiderPhysics.new(null)
var _spin := 0.0
var _seen := ["", ""]
var _best := ""


func _ready() -> void:
	Bindings.install(1)
	get_window().title = "Coldline"
	get_window().min_size = Vector2i(480, 360)
	if not Engine.has_meta("started"):
		Session.read_saved()
	var cfg := ConfigFile.new()
	cfg.load(Session.PATH)
	var straight := Session.read_args() or "--demo" in OS.get_cmdline_user_args()
	if straight and not Engine.has_meta("started"):
		Engine.set_meta("started", true)
		Session.settle()
		get_tree().change_scene_to_file.call_deferred("res://src/core/boot.tscn")
		return
	if cfg.get_value("video", "fullscreen", false) and not Engine.has_meta("started"):
		get_window().mode = Window.MODE_FULLSCREEN
	Engine.set_meta("started", true)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_canvas.disable_3d = true
	add_child(_canvas)
	_page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_page.draw.connect(_paint)
	_canvas.add_child(_page)
	_out.texture = _canvas.get_texture()
	_out.material = Materials.shader("hud")
	_out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_out.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_out)
	_build_booth()
	get_window().size_changed.connect(_layout)
	_layout()
	_refresh()


func _build_booth() -> void:
	_booth.own_world_3d = true
	_booth.transparent_bg = true
	_booth.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_booth.size = Vector2i(320, 340)
	add_child(_booth)
	var rs := RenderingServer
	rs.global_shader_parameter_set("sun_dir", Vector3(-0.5, 0.6, 0.6).normalized())
	rs.global_shader_parameter_set("sun_color", Vector3(0.75, 0.66, 0.50))
	rs.global_shader_parameter_set("shade_color", Vector3(0.40, 0.46, 0.66))
	rs.global_shader_parameter_set("fill_tint", Vector3.ONE)
	rs.global_shader_parameter_set("fog_near", 500.0)
	rs.global_shader_parameter_set("fog_far", 900.0)
	var cam := Camera3D.new()
	cam.fov = 26.0
	_booth.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.25, 5.0), Vector3(0, 0.80, 0))
	_pose.state = RiderPhysics.State.GROUND
	_pose.low = 0.35
	_pose.speed = 5.0


func _layout() -> void:
	var win := Vector2(get_window().size)
	var aspect := clampf(win.x / win.y, 4.0 / 3.0, 2.0)
	var tall := minf(win.y, win.x / aspect)
	_canvas.size = Vector2i(roundi(LINES * aspect), LINES)
	_page.size = _canvas.size
	_out.size = Vector2(tall * aspect, tall).round()
	_out.position = ((win - _out.size) * 0.5).floor()


## Rebuilds whatever the last change touched.
func _refresh() -> void:
	Session.settle()
	var had := _rows[row] if row < _rows.size() else "mode"
	_rows.assign(["mode", "course", "rider0", "board0"])
	if Session.players() == 2:
		_rows.append_array(["rider1", "board1"])
	_rows.append("start")
	row = maxi(_rows.find(had), 0)
	for i in 2:
		var want := "" if i >= Session.players() else "%d/%d" % [Session.riders[i], Session.boards[i]]
		if want == _seen[i]:
			continue
		_seen[i] = want
		if _dolls[i]:
			_dolls[i].queue_free()
			_dolls[i] = null
		if want != "":
			var who := Roster.kitted(Session.riders[i], Session.boards[i])
			_dolls[i] = RiderModel.new(who.look)
			_dolls[i].build = who.build
			for m: Node in _dolls[i].find_children("*", "MeshInstance3D", true, false):
				if (m as MeshInstance3D).material_override == _dolls[i].shadow_mat:
					(m as MeshInstance3D).visible = false
			_booth.add_child(_dolls[i])
	var key: String = Session.MODES[Session.mode].key
	var best := Records.best(key, Session.course)
	_best = "" if best <= 0.0 else ("BEST  %d" % int(best) if Session.mode == Session.Mode.TRICKS else "BEST  " + Hud.clock(best))


func _process(dt: float) -> void:
	_nudge = move_toward(_nudge, 0.0, dt * 6.0)
	_spin += dt * 0.9
	for i in 2:
		if _dolls[i]:
			_dolls[i].position.x = 0.0 if Session.players() == 1 else (-0.62 + 1.24 * i)
			_dolls[i].scale = Vector3.ONE * (1.0 if Session.players() == 1 else 0.72)
			_dolls[i].rotation.y = _spin + 0.6 + i * PI
			_dolls[i].pose(_pose, 0.0, dt)
	_page.queue_redraw()


func _input(e: InputEvent) -> void:
	if _rows.is_empty() or e.is_echo():
		return
	if e is InputEventKey:
		_pad = false
	elif e is InputEventJoypadButton:
		_pad = true
	var go := Vector2i.ZERO
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var was := _stick
		if e.axis == JOY_AXIS_LEFT_X:
			_stick.x = signf(e.axis_value) if absf(e.axis_value) > 0.6 else (0.0 if absf(e.axis_value) < 0.35 else _stick.x)
			go.x = int(_stick.x) if _stick.x != was.x else 0
		else:
			_stick.y = signf(e.axis_value) if absf(e.axis_value) > 0.6 else (0.0 if absf(e.axis_value) < 0.35 else _stick.y)
			go.y = int(_stick.y) if _stick.y != was.y else 0
		_pad = _pad or go != Vector2i.ZERO
	elif e.is_action_pressed("steer_left") or e.is_action_pressed("ui_left"):
		go.x = -1
	elif e.is_action_pressed("steer_right") or e.is_action_pressed("ui_right"):
		go.x = 1
	elif e.is_action_pressed("lean_forward") or e.is_action_pressed("ui_up"):
		go.y = -1
	elif e.is_action_pressed("lean_back") or e.is_action_pressed("ui_down"):
		go.y = 1
	elif e.is_action_pressed("jump") or e.is_action_pressed("ui_accept"):
		_start()
		return
	elif e.is_action_pressed("fullscreen"):
		var full := get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
	elif e is InputEventKey and e.pressed and e.keycode == KEY_F10:
		get_tree().quit()
	if go.y:
		row = posmod(row + go.y, _rows.size())
	elif go.x:
		_change(go.x)


func _change(by: int) -> void:
	match _rows[row]:
		"mode":
			Session.mode = posmod(Session.mode + by, Session.MODES.size()) as Session.Mode
		"course":
			var fine := Session.courses_for(Session.mode)
			Session.course = fine[posmod(fine.find(Session.course) + by, fine.size())]
		"start":
			return
		var what:
			var i := what.right(1).to_int()
			if what.begins_with("rider"):
				Session.riders[i] = posmod(Session.riders[i] + by, Roster.LIST.size())
			else:
				Session.boards[i] = posmod(Session.boards[i] + by, Boards.LIST.size())
	_nudge = 1.0
	_nudge_side = by
	_refresh()


func _start() -> void:
	Session.save()
	get_tree().change_scene_to_file("res://src/core/boot.tscn")


# --- Drawing ----------------------------------------------------------------

func _slab(x: float, y: float, w: float, h: float, c: Color) -> void:
	var lean := h * 0.45
	_page.draw_colored_polygon(PackedVector2Array([Vector2(x + lean, y), Vector2(x + w + lean, y), Vector2(x + w, y + h), Vector2(x, y + h)]), c)


func _paint() -> void:
	var w := _page.size.x
	_page.draw_rect(Rect2(0, 0, w, LINES), INK)
	_slab(w * 0.50, 0, w, LINES, Color(0.13, 0.25, 0.56))
	_slab(w * 0.50 - 16, 0, 9, LINES, Color(0.88, 0.38, 0.08))
	_slab(-30, 12, w * 0.60, 26, Color(0.88, 0.38, 0.08))
	BitFont.draw(_page, Vector2(20, 15), "COLDLINE", BitFont.LARGE, BitFont.SNOW)
	var two := Session.players() == 2
	var tall := 21 if two else 26
	var y := 48
	for i in _rows.size():
		_draw_row(i, y, tall)
		y += tall
	_page.draw_texture_rect(_booth.get_texture(), Rect2(w * 0.60 + 8, 4, 150, 160), false)
	if two:
		for i in 2:
			BitFont.draw(_page, Vector2(w * 0.60 + 44 + i * 76, 152), "P%d" % (i + 1), BitFont.MED, BitFont.GOLD, 0.5)
		_draw_two_player_keys(w)
	else:
		_draw_bars(w * 0.60, 168, RIDER_BARS, _rider_bars(Session.riders[0]))
		_draw_bars(w * 0.60 + 84, 168, Boards.BARS, Boards.LIST[Session.boards[0]].bars)
	var note: String = Session.MODES[Session.mode].note
	if _rows[row].begins_with("board"):
		note = Boards.LIST[Session.boards[_rows[row].right(1).to_int()]].note
	elif _rows[row] == "course" and _best != "":
		note = _best
	BitFont.draw(_page, Vector2(20, 212), note, BitFont.SMALL, BitFont.SNOW)
	BitFont.draw(_page, Vector2(20, 225), "A: GO" if _pad else "SPACE: GO   F10: QUIT", BitFont.SMALL, BitFont.FROST)


func _draw_row(i: int, y: int, tall: int) -> void:
	var on := i == row
	var key := _rows[i]
	var wide := _page.size.x * 0.52
	if key == "start":
		_slab(20 if on else 14, y + 2, 92, tall - 6, Color(0.95, 0.72, 0.10) if on else Color(0.20, 0.26, 0.42))
		BitFont.draw(_page, Vector2(42, y + tall / 2 - 8), "GO!", BitFont.MED, BitFont.SNOW)
		return
	_slab(6 if on else 0, y, wide, tall - 3, Color(0.20, 0.34, 0.68) if on else Color(0.10, 0.14, 0.27))
	var label: String = {"mode": "MODE", "course": "COURSE", "rider0": "RIDER", "board0": "BOARD", "rider1": "P2 RIDER", "board1": "P2 BOARD"}[key]
	if Session.players() == 2 and key.ends_with("0"):
		label = "P1 " + label
	var value := ""
	match key:
		"mode": value = Session.MODES[Session.mode].name
		"course": value = Courses.titles(Session.course)[0]
		var what:
			var n := what.right(1).to_int()
			value = Roster.LIST[Session.riders[n]].name if what.begins_with("rider") else Boards.LIST[Session.boards[n]].name
	var mid := y + tall / 2 - 9
	BitFont.draw(_page, Vector2(20, mid + 4), label, BitFont.SMALL, BitFont.FROST)
	var x := 78.0 + (roundf(ease(_nudge, 2.0) * 14.0 * _nudge_side) if on else 0.0)
	BitFont.draw(_page, Vector2(x, mid), value, BitFont.MED, BitFont.GOLD if on else BitFont.SNOW)
	if on:
		BitFont.draw(_page, Vector2(66, mid), "<", BitFont.MED, BitFont.SNOW)
		BitFont.draw(_page, Vector2(wide - 6, mid), ">", BitFont.MED, BitFont.SNOW)


## Rider stats sit within about 20 % of each other: stretch that over the bars.
static func _rider_bars(i: int) -> Array:
	return (Roster.LIST[i].stats as Array).map(func(v: float) -> int: return clampi(roundi(3.0 + (v - 1.0) * 14.0), 1, 5))


func _draw_bars(x: float, y: float, names: Array[String], values: Array) -> void:
	for i in names.size():
		var at := y + i * 12
		BitFont.draw(_page, Vector2(x - i * 5, at), names[i], BitFont.SMALL, BitFont.SNOW)
		for k in 5:
			_slab(x + 50 - i * 5 + k * 6, at + 1, 4, 7, Color(0.98, 0.74, 0.12) if k < values[i] else Color(0.07, 0.12, 0.28))


func _draw_two_player_keys(w: float) -> void:
	var pads := Input.get_connected_joypads().size()
	var first := "PAD 1, OR WASD + SPACE" if pads > 1 else "WASD, SPACE, SHIFT, Q, E"
	var second := "PAD, OR ARROWS + N" if pads == 1 else ("PAD 2, OR ARROWS + N" if pads > 1 else "ARROWS, N, B, COMMA, PERIOD")
	var x := w * 0.60
	BitFont.draw(_page, Vector2(x, 176), "P1  " + first, BitFont.SMALL, BitFont.SNOW)
	BitFont.draw(_page, Vector2(x - 6, 190), "P2  " + second, BitFont.SMALL, BitFont.SNOW)
	BitFont.draw(_page, Vector2(x - 12, 204), "KEYS: MOVE, JUMP, DIG IN, GRABS", BitFont.SMALL, BitFont.FROST)
