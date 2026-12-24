class_name Setup
extends Control
## The main menu: the riders' hut. Each choice has its own corner of the room
## and the camera walks between them: notice board for the mode, window for the
## course, hearth for the rider, rack for the board, then out of the door.
## SetupPage draws the lettering over it.

const LINES := 240
const FRONT: Array[String] = ["RIDE", "RECORDS", "OPTIONS", "QUIT"]
const WALK := 0.85            ## Seconds from one corner to the next.

static var _been := false     # The title only greets you once per launch.

var steps: Array[String] = []
var step := -1                ## Index into `steps`; -1 is the title.
var pad := false              ## The last thing touched was a controller.
var flick := 0.0              ## 1 just after a change, falling to 0.
var flick_side := 1
var best := ""
var leaving := -1.0           ## Seconds since the door was opened.
var hut: Hut
var cast: HutCast
var _stick := Vector2.ZERO    # Last stick direction, so holding it moves once.
var _world := SubViewport.new()
var _picture := TextureRect.new()
var _canvas := SubViewport.new()
var _page: SetupPage
var _out := TextureRect.new()
var _cam := Camera3D.new()
var _from := Transform3D.IDENTITY
var _from_fov := 50.0
var _walked := 1.0
var _shown := ""              # Station the people and boards are arranged for.
var _level := 1.0
var _now := 0.0
var _audio := HutAudio.new()
var sheet := Sheet.new()       ## Options and records, from the title.
var front := 0                 ## The title's own list: see FRONT.


func _ready() -> void:
	Settings.read()
	Bindings.install(1)
	get_window().title = ProjectSettings.get_setting("application/config/name")
	get_window().min_size = Vector2i(480, 360)
	if not Engine.has_meta("started"):
		Session.read_saved()
	var straight := Session.read_args() or "--demo" in OS.get_cmdline_user_args()
	if straight and not Engine.has_meta("started"):
		Engine.set_meta("started", true)
		Session.settle()
		get_tree().change_scene_to_file.call_deferred("res://src/core/boot.tscn")
		return
	Engine.set_meta("started", true)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_world.own_world_3d = true
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_world.positional_shadow_atlas_size = 0
	add_child(_world)
	hut = Hut.new()
	_world.add_child(hut)
	cast = HutCast.new(hut)
	_world.add_child(cast)
	_world.add_child(_cam)
	_cam.near = 0.08
	_cam.make_current()
	_picture.texture = _world.get_texture()
	_picture.material = Materials.shader("screen")
	(_picture.material as ShaderMaterial).set_shader_parameter("soft", 1.0)
	(_picture.material as ShaderMaterial).set_shader_parameter("dither", 0.0)
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_canvas.disable_3d = true
	_canvas.transparent_bg = true
	add_child(_canvas)
	_page = SetupPage.new(self)
	_canvas.add_child(_page)
	_out.texture = _canvas.get_texture()
	_out.material = Materials.shader("hud")
	for r: TextureRect in [_picture, _out]:
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
	add_child(_audio)
	add_child(sheet)
	sheet.closed.connect(func() -> void: _page.visible = true)
	sheet.changed.connect(_layout)
	Music.play("hut")
	get_window().size_changed.connect(_layout)
	_layout()
	step = 0 if _been else -1
	_refresh()
	_shown = station()
	_place(1.0)


func _layout() -> void:
	var win := Vector2(get_window().size)
	var aspect := clampf(win.x / win.y, 4.0 / 3.0, 2.0)
	var tall := minf(win.y, win.x / aspect)
	_canvas.size = Vector2i(roundi(LINES * SegFont.GRID * aspect), roundi(LINES * SegFont.GRID))
	_page.scale = Vector2.ONE * SegFont.GRID
	var lines := Settings.lines(tall)
	_world.size = Vector2i(roundi(lines * aspect), lines)
	sheet.layout(Rect2(((win - Vector2(tall * aspect, tall).round()) * 0.5).floor(), Vector2(tall * aspect, tall).round()))
	_page.size = Vector2(_canvas.size) / SegFont.GRID
	for r: TextureRect in [_picture, _out]:
		r.size = Vector2(tall * aspect, tall).round()
		r.position = ((win - r.size) * 0.5).floor()


## "title", "mode", "party", "course", "rider", "board" or "ready".
func station() -> String:
	return "title" if step < 0 else steps[step].rstrip("01")


## Whose choice it is: 0 or 1.
func turn() -> int:
	return 1 if step >= 0 and steps[step].ends_with("1") else 0


## How many things there are to flick through here.
func count() -> int:
	match station():
		"title": return FRONT.size()
		"mode": return Session.MODES.size()
		"party": return 2
		"course": return Session.courses_for(Session.mode).size()
		"rider": return Roster.LIST.size()
		"board": return Boards.LIST.size()
	return 0


func _picked() -> int:
	match station():
		"rider": return Session.riders[turn()]
		"board": return Session.boards[turn()]
	return -1


## Rebuilds whatever the last change touched.
func _refresh() -> void:
	Session.settle()
	# A championship goes to every slope, so there is none to pick: only how many are riding.
	var tour := Session.mode == Session.Mode.CHAMPIONSHIP
	steps.assign(["mode", "party" if tour else "course", "rider0", "board0"])
	if Session.players() == 2:
		steps.append_array(["rider1", "board1"])
	steps.append("ready")
	hut.show_course(Session.course, flick_side)
	var key: String = Session.MODES[Session.mode].key
	var top := Records.best(key, Session.course)
	best = "" if top <= 0.0 else ("BEST  %d" % int(top) if Session.mode == Session.Mode.TRICKS else "BEST  " + Hud.clock(top))
	if tour:
		top = Records.best(Records.TOUR, "points")
		best = "" if top <= 0.0 or Session.duo else "BEST  %d POINTS" % int(top)
	for i in 2:
		if i < Session.players() and (station() == "ready" or station() == "board" and turn() == i):
			cast.outfit(i, Session.riders[i], Session.boards[i] if station() == "ready" else -1)


# --- Moving about -----------------------------------------------------------

## Where the camera stands for the present choice, and its angle of view.
func _view() -> Array:
	match station():
		"mode":
			var card := hut.cards[Session.mode].position
			return [Vector3(2.80, 1.60, -0.15), Vector3(2.95, 1.33, -3.3).lerp(card - Vector3(0, 0.22, 0), 0.10), 42.0]
		"party":
			return [Vector3(3.00, 1.50, -0.85), Hut.NOTICE + Vector3(0.71, -0.29, 0), 42.0]
		"course":
			return [Vector3(-0.95, 1.55, 0.30), Vector3(-4.5, 1.42, 0.22), 46.0]
		"rider":
			var s := HutCast.SPOTS[_picked()]
			var f: Vector3 = (s.face as Vector3).normalized()
			var low := 0.38 if s.idle == "sit" else 0.0
			var right := (-f).cross(Vector3.UP)
			return [s.at + f * 2.75 + Vector3(0, 1.45 - low * 0.5, 0) + right * float(s.get("aside", 0.25)), s.at + Vector3(0, 1.16 - low * 0.9, 0) + right * 0.55, 42.0]
		"board":
			return [Vector3(0.70, 1.42, -0.80), Vector3(4.2, 1.12, -0.74), 43.0]
		"ready":
			return [Vector3(0.0, 1.45, -1.0), Vector3(0.0, 1.22, 3.5), 43.0]
	return [Vector3(1.95 + 0.14 * sin(_now * 0.2), 1.50, 2.35), Vector3(-0.92, 1.33, -2.0), 47.0]


func _place(dt: float) -> void:
	var v := _view()
	var to := Transform3D(Basis.looking_at(v[1] - v[0]), v[0])
	var narrow := clampf((16.0 / 9.0) / (_world.size.x / float(_world.size.y)), 1.0, 1.34)
	var fov := rad_to_deg(2.0 * atan(tan(deg_to_rad(v[2]) * 0.5) * lerpf(1.0, narrow, 0.85)))
	_walked = minf(_walked + dt / WALK, 1.0)
	var k := smoothstep(0.0, 1.0, _walked)
	var at := _from.interpolate_with(to, k)
	if leaving >= 0.0:
		var g := smoothstep(0.25, 1.25, leaving)
		at.origin = at.origin.lerp(Vector3(0, 1.35, 3.6), g * g)
	_cam.transform = at
	_cam.fov = lerpf(_from_fov, fov, k)


func _walk() -> void:
	_from = _cam.transform
	_from_fov = _cam.fov
	_walked = 0.0


func _go(to: int) -> void:
	to = clampi(to, -1, steps.size() - 1)
	if to == step:
		return
	_walk()
	step = to
	_been = _been or step >= 0
	flick = 0.0
	_refresh()
	if station() == "rider":
		cast.greet(_picked())


func _process(dt: float) -> void:
	if hut == null:
		return
	_now += dt
	RenderingServer.global_shader_parameter_set("fx_time", _now)
	flick = move_toward(flick, 0.0, dt * 5.0)
	if leaving >= 0.0:
		leaving += dt
		hut.door.rotation.y = 1.75 * smoothstep(0.0, 0.7, leaving)
		if leaving > 1.35:
			set_process(false)
			get_tree().change_scene_to_file("res://src/core/boot.tscn")
			return
	_place(dt)
	# People and boards change places while the camera is looking elsewhere.
	if _walked > 0.45:
		_shown = station()
	var dim: float = {"title": 1.0, "mode": 0.95, "party": 0.90, "course": 0.85, "rider": 0.80, "board": 0.50, "ready": 1.0}[station()]
	_level = lerpf(_level, dim, 1.0 - exp(-5.0 * dt))
	hut.live(_level, dt, _now)
	cast.live(_shown, turn(), _picked() if _shown == station() else -1, _cam.position, dt, _now)
	for i in hut.cards.size():
		var on := station() in ["mode", "party"] and i == Session.mode
		var card := hut.cards[i]
		card.scale = card.scale.lerp(Vector3.ONE * ((1.10 if i == Session.Mode.CHAMPIONSHIP else 1.22) if on else 1.0), 1.0 - exp(-14.0 * dt))
		card.position.z = lerpf(card.position.z, Hut.NOTICE.z + (0.14 if on else 0.025 + 0.002 * i), 1.0 - exp(-14.0 * dt))
		var m: ShaderMaterial = (card.get_child(0) as MeshInstance3D).material_override
		m.set_shader_parameter("lift", (card.scale.x - 1.0) * (4.8 if i == Session.Mode.CHAMPIONSHIP else 2.2))
	_page.queue_redraw()


# --- Input ------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if hut == null or leaving >= 0.0 or sheet.handle(e) or e.is_echo():
		return
	if e is InputEventKey or e is InputEventMouseButton:
		pad = false
	elif e is InputEventJoypadButton:
		pad = true
	var go := Vector2i.ZERO
	if e is InputEventJoypadMotion:
		if not e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			return
		var was := _stick
		if e.axis == JOY_AXIS_LEFT_X:
			_stick.x = signf(e.axis_value) if absf(e.axis_value) > 0.6 else (0.0 if absf(e.axis_value) < 0.35 else _stick.x)
			go.x = int(_stick.x) if _stick.x != was.x else 0
		else:
			_stick.y = signf(e.axis_value) if absf(e.axis_value) > 0.6 else (0.0 if absf(e.axis_value) < 0.35 else _stick.y)
			go.y = int(_stick.y) if _stick.y != was.y else 0
		pad = pad or go != Vector2i.ZERO
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			_back()
		elif e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var spot: Vector2 = (e.position - _out.position) * LINES / _out.size.y
			var side := _page.side_of(spot)
			if station() == "title":
				var item := _page.front_at(spot)
				front = item if item >= 0 else front
				_confirm()
			elif side and count() > 1:
				_change(side)
			else:
				_confirm()
		return
	elif e.is_action_pressed("fullscreen"):
		Settings.fullscreen = not Settings.fullscreen
		Settings.apply()
		Settings.save()
		return
	elif e is InputEventKey and e.pressed and e.keycode == KEY_F10:
		get_tree().quit()
		return
	elif e is InputEventKey and e.pressed and e.keycode == KEY_TAB or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		if step < 0:
			front = 0
			_confirm()
		elif station() != "ready":
			_audio.play("take")
			_go(steps.size() - 1)
		return
	elif e.is_action_pressed("ui_cancel") or e is InputEventKey and e.pressed and e.keycode == KEY_BACKSPACE:
		_back()
		return
	elif e.is_action_pressed("ui_left"):      # the arrows first: they never change
		go.x = -1
	elif e.is_action_pressed("ui_right"):
		go.x = 1
	elif e.is_action_pressed("ui_up"):
		go.y = -1
	elif e.is_action_pressed("ui_down"):
		go.y = 1
	elif e.is_action_pressed("jump") or e.is_action_pressed("ui_accept"):
		_confirm()
		return
	elif e.is_action_pressed("steer_left"):
		go.x = -1
	elif e.is_action_pressed("steer_right"):
		go.x = 1
	elif e.is_action_pressed("lean_forward"):
		go.y = -1
	elif e.is_action_pressed("lean_back"):
		go.y = 1
	if go.x and count() > 1:
		_change(go.x)
	elif go.y and station() == "title":
		_change(go.y)
	elif go.y and station() == "mode":
		_change(_across_rows(go.y))


## The notices hang in two rows of three, with the championship's beside both.
func _across_rows(by: int) -> int:
	if Session.mode == Session.Mode.CHAMPIONSHIP:
		return (Session.Mode.TRICKS if by < 0 else Session.Mode.VERSUS) - Session.mode
	return 3 if Session.mode < 3 else -3


func _change(by: int) -> void:
	var n := turn()
	match station():
		"title":
			front = posmod(front + by, FRONT.size())
		"mode":
			Session.mode = posmod(Session.mode + by, Session.MODES.size()) as Session.Mode
		"party":
			Session.duo = not Session.duo
		"course":
			var fine := Session.courses_for(Session.mode)
			Session.course = fine[posmod(fine.find(Session.course) + by, fine.size())]
		"rider":
			Session.riders[n] = HutCast.ORDER[posmod(HutCast.ORDER.find(Session.riders[n]) + by, HutCast.ORDER.size())]
			cast.greet(Session.riders[n])
			_walk()
		"board":
			Session.boards[n] = posmod(Session.boards[n] + by, Boards.LIST.size())
		_:
			return
	if station() == "mode":
		_walk()
	flick = 1.0
	flick_side = signi(by)
	_audio.play("flick")
	_refresh()


func _confirm() -> void:
	if station() == "ready":
		_start()
		return
	if station() == "title" and front > 0:
		_audio.play("take")
		if front == 3:
			get_tree().quit()
			return
		_page.visible = false
		sheet.pad = pad
		sheet.open("records" if front == 1 else "options")
		return
	_audio.play("take")
	_go(step + 1)


func _back() -> void:
	if step >= 0:
		_audio.play("back")
		_go(step - 1)


func _start() -> void:
	Session.save()
	if Session.mode == Session.Mode.CHAMPIONSHIP:
		Championship.begin()
		Session.course = Session.tour.course()
	leaving = 0.0
	_audio.open_door()
