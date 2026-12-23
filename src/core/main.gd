extends Node
## Runs a race or a solo run: loop, picture modes, HUD calls and restart flow.

enum Phase { READY, RIDE, FINISH }

const SETTINGS := "user://settings.cfg"

var field: TerrainField
var race: Race
var rider: RiderPhysics     ## The player.
var input := PlayerInput.new()
var pilot: Pilot          ## Set by --demo, so the game can be watched or captured.

var _phase := Phase.READY
var _phase_time := 0.0
var _clock := 0.0
var _rivals := true       ## Race, or ride alone.
var _races := 0           ## Seeds the next race.
var _low_res := false     ## True for the 320 x 240 picture, otherwise 520 lines.
var _paused := false

var _world := SubViewport.new()
var _screen := TextureRect.new()
var _screen_mat: ShaderMaterial
var _hud := Hud.new()
var _hud_view := SubViewport.new()
var _hud_screen := TextureRect.new()
var _camera := ChaseCamera.new()
var _views: Array[RiderView] = []   ## Entry order; the player first.
var _model: RiderModel    ## The player's own.
var _snow: Snowfall
var _glare := SunGlare.new()
var _splits: Array[float] = []       ## This run, then the best run, at each split.
var _best_splits: Array[float] = []
var _audio := RiderAudio.new()
var _score: TrickScore
var _held := false        # A grab is on, so its sound has played.


func _ready() -> void:
	Bindings.install()
	get_window().title = "Coldline"
	get_window().min_size = Vector2i(480, 360)
	get_tree().auto_accept_quit = true

	var course := Courses.make(Courses.current)
	field = TerrainField.new()
	field.build(course)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	var args := OS.get_cmdline_user_args()
	_rivals = cfg.get_value("game", "rivals", true) and not "--solo" in args
	var against: Array[Dictionary] = []
	if _rivals and not course.practice and not course.park:
		against = Roster.LIST.slice(1)
	race = Race.new(field, Roster.LIST[0], against)
	rider = race.entries[0].rider

	_world.own_world_3d = true
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_world.positional_shadow_atlas_size = 0
	add_child(_world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = course.look.fog_color
	_world.add_child(env)
	var view := CourseView.new()
	_world.add_child(view)
	view.setup(field)
	for e in race.entries:
		var v := RiderView.new(e.rider, e.who, e == race.entries[0])
		_world.add_child(v)
		_views.append(v)
	_model = _views[0].model
	_snow = Snowfall.new(int(420 * course.look.get("flakes", 1.0)))
	_snow.set_wind(course.look.get("wind", Vector3(0.8, -1.7, 0.4)))
	_snow.set_size(course.look.get("flake_size", 1.0))
	_world.add_child(_snow)
	_glare.camera = _camera
	_glare.field = field
	_glare.strength = course.look.get("glare", 0.0)
	_world.add_child(_glare)
	_camera.field = field
	_world.add_child(_camera)
	_camera.make_current()

	_screen_mat = Materials.shader("screen")
	_screen.texture = _world.get_texture()
	_screen.material = _screen_mat
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_screen)
	_hud_view.transparent_bg = true
	_hud_view.disable_3d = true
	_hud_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_hud_view)
	_hud_view.add_child(_hud)
	_hud_screen.texture = _hud_view.get_texture()
	_hud_screen.material = Materials.shader("hud")
	_hud_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hud_screen.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_hud_screen)
	_hud.rider = rider
	_hud.race = race
	_hud.views = _views
	_hud.camera = _camera
	_hud.controls = input.controls
	_score = TrickScore.new(rider)   # listens before _on_landed, so tricks are named first
	_score.scored.connect(_on_scored)
	_hud.score = _score
	add_child(_audio)

	rider.landed.connect(_on_landed)
	rider.jumped.connect(func(power: float) -> void: _audio.play("jump", 0.35 + 0.5 * power))
	rider.crashed.connect(_on_crashed)
	rider.bumped.connect(func(hit: float) -> void:
		_audio.play("bump", clampf(hit / 8.0, 0.2, 1.0))
		_camera.kick(hit))

	race.passed.connect(_on_passed)
	race.split_taken.connect(_on_split)
	race.finished.connect(func(e: Race.Entry) -> void:
		if e == race.entries[0]:
			_finish())

	_low_res = cfg.get_value("video", "low_res", false)
	if "--demo" in args:
		pilot = Pilot.new()
	if "--240" in args:
		_low_res = true
	if cfg.get_value("video", "fullscreen", false) and not pilot:
		get_window().mode = Window.MODE_FULLSCREEN
	get_window().size_changed.connect(_layout)
	_layout()
	_restart()


## The world is drawn at 520 lines and scaled to the window. The low-resolution
## option is a true 320 x 240. The HUD is always 240 lines.
func _layout() -> void:
	var win := Vector2(get_window().size)
	var aspect := 4.0 / 3.0 if _low_res else clampf(win.x / win.y, 4.0 / 3.0, 2.4)
	var tall := minf(win.y, win.x / aspect)
	var area := Rect2(Vector2.ZERO, Vector2(tall * aspect, tall).round())
	area.position = ((win - area.size) * 0.5).floor()
	var lines := 240 if _low_res else 520
	_world.size = Vector2i(roundi(lines * aspect), lines)
	_screen_mat.set_shader_parameter("dither", 1.0 if _low_res else 0.0)
	_screen_mat.set_shader_parameter("soft", 0.55 if _low_res else 1.0)
	_hud_view.size = Vector2i(roundi(240 * aspect), 240)
	_hud.size = _hud_view.size
	for r: TextureRect in [_screen, _hud_screen]:
		r.position = area.position
		r.size = area.size


func _restart() -> void:
	_phase = Phase.READY
	_phase_time = 0.0
	_races += 1
	race.line_up(_races * 31 + int(Time.get_unix_time_from_system()) % 100000 if not pilot else _races)
	for v in _views:
		v.reset()
	_score.reset()
	_camera.snap(rider, rider.pos)
	_splits.clear()
	_hud.set_card("")
	_hud.hint_age = 0.0
	_hud.title_age = 0.0
	_hud.new_best = false


func _store() -> void:
	for v in _views:
		v.store()


func _input(e: InputEvent) -> void:
	input.note_event(e)
	if e is InputEventKey:
		_hud.pad = false
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		_hud.pad = true
	if e.is_echo():
		return
	if e.is_action_pressed("pause") and _phase != Phase.FINISH:
		_set_paused(not _paused)
	elif e.is_action_pressed("restart"):
		_set_paused(false)
		_restart()
	elif e.is_action_pressed("jump") and _phase == Phase.FINISH and _phase_time > 0.8:
		_restart()
	elif e.is_action_pressed("picture"):
		_low_res = not _low_res
		_layout()
		_save_video()
	elif e.is_action_pressed("course"):
		# Until the course menu arrives in stage 7.
		Courses.current = Courses.next(Courses.current)
		get_tree().change_scene_to_file("res://src/core/boot.tscn")
	elif e.is_action_pressed("rivals"):
		if field.course.practice:
			_hud.shout("PRACTICE", Hud.ICE, "NO RIVALS ON THIS SLOPE")
			return
		_save("game", "rivals", not _rivals)
		get_tree().change_scene_to_file("res://src/core/boot.tscn")
	elif e.is_action_pressed("fullscreen"):
		var full := get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
		_save_video()
	elif e.is_action_pressed("telemetry"):
		_hud.show_telemetry = not _hud.show_telemetry
	elif _paused and e is InputEventKey and e.pressed and e.keycode == KEY_F10:
		get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not pilot and _phase == Phase.RIDE:
		_set_paused(true)


func _set_paused(on: bool) -> void:
	if on == _paused:
		return
	_paused = on
	_hud.set_card("paused" if on else "")
	if on:
		_audio.silence()


func _save(section: String, key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value(section, key, value)
	cfg.save(SETTINGS)


func _save_video() -> void:
	_save("video", "low_res", _low_res)
	_save("video", "fullscreen", get_window().mode == Window.MODE_FULLSCREEN)


func _physics_process(dt: float) -> void:
	if _paused:
		return
	_clock += dt
	var before := _phase_time
	_phase_time += dt
	var c := input.read(dt)
	match _phase:
		Phase.READY:
			const LEAD := 0.6
			_hud.countdown = clampi(3 - int((_phase_time - LEAD) / 0.7), 0, 3) if _phase_time > LEAD else 0
			for i in 3:
				if before < LEAD + i * 0.7 and _phase_time >= LEAD + i * 0.7:
					_audio.play("beep", 0.5)
			if _phase_time >= LEAD + 2.1:
				_phase = Phase.RIDE
				_phase_time = 0.0
				_hud.countdown = 0
				_audio.play("go", 0.6)
				_hud.shout("DROP IN!", Hud.SUN)
				race.go()
		Phase.RIDE:
			if pilot:
				pilot.drive(rider, c)
			if race.lost(rider):
				_rescue()
		Phase.FINISH:
			c.clear()
			c.brake = _phase_time > 0.5
			if absf(rider.progress.y) > field.course.band - 16.0 or rider.progress.x > field.course.length - 16.0:
				rider.vel = Vector3.ZERO
	_store()
	race.step(c, dt)


## At each pair of flags: the gap to the leader, or to the best run when alone.
func _on_split(e: Race.Entry, n: int) -> void:
	if e != race.entries[0]:
		return
	_splits.append(race.clock)
	var first := INF
	for o in race.entries:
		if o != e and o.splits.size() > n:
			first = minf(first, o.splits[n])
	if first < INF:
		_hud.split("+%.2f" % (race.clock - first), false)
	elif race.entries.size() == 1 and _best_splits.size() > n:
		var gap := race.clock - _best_splits[n]
		_hud.split("%s%.2f" % ["+" if gap >= 0.0 else "-", absf(gap)], gap < 0.0)
	else:
		_hud.split(Hud.clock(race.clock), true)
	_audio.play("beep", 0.35, 1.5)


func _on_passed(who: Race.Entry, ahead: bool) -> void:
	_hud.split(("PAST %s" if ahead else "%s GOES BY") % who.who.name, ahead)
	_audio.play("beep", 0.4, 2.0 if ahead else 0.75)


func _finish() -> void:
	_phase = Phase.FINISH
	_phase_time = 0.0
	var mine := race.entries[0].time
	_hud.new_best = _hud.best == 0.0 or mine < _hud.best
	if _hud.new_best:
		_hud.best = mine
		_best_splits = _splits.duplicate()
	_hud.set_card("finish")
	_audio.play("go", 0.6, 1.5 if race.place_of(race.entries[0]) == 1 else 1.0)


## Off the mountain, or going nowhere: back to the middle of the piste, rolling.
func _rescue() -> void:
	race.put_back(race.entries[0])
	_views[0].reset()
	_camera.snap(rider, rider.pos)
	_hud.shout("BACK ON COURSE", Hud.ICE)


func _process(dt: float) -> void:
	if _paused:
		return
	RenderingServer.global_shader_parameter_set("fx_time", _clock)
	# Draw between the last two physics steps, so motion is smooth at any rate.
	var t := Engine.get_physics_interpolation_fraction()
	var eye := _camera.global_position
	for i in _views.size():
		var lean := input.controls.lean if i == 0 else race.entries[i].controls.lean
		_views[i].draw(t, dt, _clock, lean, eye)
	_camera.follow(rider, _views[0].at, dt)
	var near := INF
	var who: RiderPhysics = null
	for i in range(1, _views.size()):
		var d := _views[i].at.distance_to(_views[0].at)
		if d < near:
			near = d
			who = race.entries[i].rider
	_audio.update_rival(who, near, dt)
	_snow.set_view_velocity(rider.vel)
	_glare.update(dt)
	_audio.update(rider, dt)
	if rider.grab_reach >= 1.0 and not _held:
		_audio.play("grab", 0.6)
	_held = rider.grab_reach >= 1.0
	_hud.time = race.entries[0].time if race.entries[0].time > 0.0 else race.clock


func _on_landed(q: RiderPhysics.Landing, impact: float) -> void:
	if impact > 2.5:
		_audio.play("land", clampf(impact / 13.0, 0.15, 1.0), 1.15 - impact * 0.02)
		_camera.kick(impact)
	if TrickScore.name_of(rider) != "":
		pass   # _on_scored calls it out
	elif q == RiderPhysics.Landing.CLEAN and rider.airtime_last > 0.55:
		_hud.shout("CLEAN", Hud.ICE)
	elif q == RiderPhysics.Landing.SKETCHY:
		_hud.shout("SKETCHY", Hud.HOT)
	if q != RiderPhysics.Landing.NONE and _hud.pad:
		Input.start_joy_vibration(0, 0.2, clampf(impact / 14.0, 0.1, 1.0), 0.18)


func _on_scored(name: String, points: int, note: String) -> void:
	var clean := note.ends_with("CLEAN")
	_hud.shout(name, Hud.SUN if clean else Hud.HOT, "%s  +%d" % [note, points])
	_audio.play("score", 0.45 if clean else 0.2, 1.0 if clean else 0.7)


func _on_crashed(impact: float) -> void:
	_audio.play("crash", 1.0)
	_camera.kick(maxf(impact, 9.0))
	var call: String = {
		RiderPhysics.Fall.WALL: "WIPEOUT", RiderPhysics.Fall.EDGE: "CAUGHT AN EDGE",
		RiderPhysics.Fall.NOSE: "OVER THE NOSE", RiderPhysics.Fall.TAIL: "SLAMMED"}[rider.fall]
	_hud.shout("KNOCKED OUT" if rider.knocked_out else call, Hud.RED, "TAP JUMP TO GET UP")
	if _hud.pad:
		Input.start_joy_vibration(0, 0.7, 1.0, 0.45)
