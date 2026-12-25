extends Node
## Runs one event: builds the hill, seats the players, and moves everyone from
## countdown to results. The rules themselves are in src/modes.

enum Phase { READY, RIDE, FINISH }

var field: TerrainField
var race: Race
var mode: GameMode
var seats: Array[Seat] = []
var view: CourseView
var stage := Node3D.new()   ## Parent of everything in the 3D world.
var pilot: Pilot            ## Set by --demo, so the game can be watched or captured.
var now := 0.0              ## Seconds since the event was loaded, pauses excluded.

var _phase := Phase.READY
var _phase_time := 0.0
var _races := 0             ## Seeds the next race.
var _paused := false
var _sheet := Sheet.new()   ## Pause menu and options.
var _views: Array[RiderView] = []   ## Entry order; players first.

# The first player's things, for tests and tools.
var rider: RiderPhysics:
	get: return seats[0].rider
var _hud: Hud:
	get: return seats[0].hud
var _score: TrickScore:
	get: return seats[0].score


func _ready() -> void:
	Settings.read()
	Bindings.install(Session.players())
	get_window().title = ProjectSettings.get_setting("application/config/name")
	get_window().min_size = Web.smallest()
	var args := OS.get_cmdline_user_args()
	Session.settle()
	field = TerrainField.new()
	field.build(Courses.make(Session.course))
	var course := field.course

	var players: Array[Dictionary] = []
	for i in Session.players():
		players.append(Roster.kitted(Session.riders[i], Session.boards[i]))
	if "--solo" in args:
		Session.alone = true
	race = Race.new(field, players, Roster.rivals(Session.riders.slice(0, players.size()), Session.rivals()))

	var space := World3D.new()
	for i in players.size():
		seats.append(Seat.new(i, race.entries[i], players.size()))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = course.look.fog_color
	stage.add_child(env)
	view = CourseView.new()
	stage.add_child(view)
	for e in race.entries:
		var v := RiderView.new(e.rider, e.who, e.rival == null and race.entries.find(e) < players.size())
		stage.add_child(v)
		_views.append(v)
	for s in seats:
		s.build(self, space, race, _views)
	seats[0].world.add_child(stage)
	view.setup(field)

	race.passed.connect(_on_passed)
	race.split_taken.connect(_on_split)
	race.finished.connect(func(e: Race.Entry) -> void:
		var s := _seat_of(e)
		if s:
			mode.crossed(s)
		else:
			mode.rival_crossed(e))

	if "--240" in args:
		Settings.picture = 0
	add_child(_sheet)
	_sheet.closed.connect(_set_paused.bind(false))
	_sheet.chose.connect(_on_chose)
	_sheet.changed.connect(_layout)
	Music.play(Session.course)
	if "--demo" in args:
		pilot = Pilot.new()
	mode = GameMode.make(Session.mode)
	mode.game = self
	mode.watched = pilot != null
	mode.setup()
	_sheet.restarts = mode.restarts
	for s in seats:
		s.hud.result = mode.result_of
		s.hud.next_word = mode.again
		s.hud.restarts = mode.restarts
	get_window().size_changed.connect(_layout)
	_layout()
	_restart()


func _seat_of(e: Race.Entry) -> Seat:
	var i := race.entries.find(e)
	return seats[i] if i < seats.size() else null


## Where a rider is drawn.
func view_of(e: Race.Entry) -> RiderView:
	return _views[race.entries.find(e)]


## One picture, or two halves with a gap between them.
func _layout() -> void:
	var win := Vector2(get_window().size)
	var aspect := 4.0 / 3.0 if Settings.picture == 0 else clampf(win.x / win.y, 4.0 / 3.0, 2.4)
	var tall := minf(win.y, win.x / aspect)
	var area := Rect2(Vector2.ZERO, Vector2(tall * aspect, tall).round())
	area.position = ((win - area.size) * 0.5).floor()
	_sheet.layout(area)
	mode.layout(area)
	var lines := Settings.lines(tall)
	if seats.size() == 1:
		seats[0].layout(area, 1.0, lines)
		return
	var gap := maxf(roundf(tall / 180.0), 2.0)
	var half := Vector2(area.size.x, floorf((area.size.y - gap) * 0.5))
	for i in 2:
		seats[i].layout(Rect2(area.position + Vector2(0, i * (half.y + gap)), half), 0.5, lines)


func _restart() -> void:
	_phase = Phase.READY
	_phase_time = 0.0
	_races += 1
	Music.duck(1.0)
	race.line_up(_races * 31 + int(Time.get_unix_time_from_system()) % 100000 if not pilot else _races)
	for v in _views:
		v.reset()
	for s in seats:
		s.reset()
	mode.reset()


func restart() -> void:
	_restart()


func _store() -> void:
	for v in _views:
		v.store()


func _input(e: InputEvent) -> void:
	for s in seats:
		s.input.note_event(e)
		s.hud.pad = s.input.pad >= 0
	# The sheet has first call while it is up, except for the shortcuts it lists.
	if _paused and not (_sheet.page == "pause" and (e.is_action_pressed("menu") or e.is_action_pressed("restart"))):
		if e.is_action_pressed("pause") and not _sheet.listening and (e is InputEventJoypadButton or _sheet.page == "pause"):
			_set_paused(false)
			return
		if _sheet.handle(e):
			return
	if e.is_echo():
		return
	if e.is_action_pressed("pause") and _phase != Phase.FINISH:
		_set_paused(not _paused)
	elif e.is_action_pressed("menu") and (_paused or _phase == Phase.FINISH):
		_leave()
	elif e.is_action_pressed("pause") and _phase_time > 0.8:
		_leave()
	elif e.is_action_pressed("skip") and _phase == Phase.RIDE and not _paused:
		mode.skip()
	elif e.is_action_pressed("restart"):
		if mode.restarts:
			_set_paused(false)
			_restart()
		elif _phase == Phase.RIDE and not _paused:
			_hud.shout("NO SECOND TRIES", Hud.RED, "THIS IS THE CHAMPIONSHIP")
	elif _phase == Phase.FINISH and _phase_time > 0.8 and seats.any(func(s: Seat) -> bool: return e.is_action_pressed(s.input.prefix + "jump") or e.is_action_pressed("ui_accept")):
		mode.next()
	elif e.is_action_pressed("picture"):
		Settings.picture = (Settings.picture + 1) % Settings.PICTURES.size()
		Settings.save()
		_layout()
	elif e.is_action_pressed("fullscreen"):
		Settings.fullscreen = not Settings.fullscreen
		Settings.apply()
		Settings.save()
	elif e.is_action_pressed("telemetry"):
		_hud.show_telemetry = not _hud.show_telemetry


func _on_chose(what: String) -> void:
	match what:
		"resume": _set_paused(false)
		"restart":
			_set_paused(false)
			_restart()
		"leave": _leave()


func _leave() -> void:
	mode.leave()
	if Web.here:
		for s in seats:
			s.audio.silence()
		Web.hold()
	get_tree().change_scene_to_file("res://src/ui/setup.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not pilot and _phase == Phase.RIDE:
		_set_paused(true)


func _set_paused(on: bool) -> void:
	if on == _paused:
		return
	_paused = on
	Music.duck(0.45 if on else (0.35 if _phase == Phase.FINISH else 1.0))
	if on:
		_sheet.open("pause")
	else:
		_sheet.put_away()
	for s in seats:
		s.hud.set_card("paused" if on else ("finish" if s.done else ""))
		s.hud_screen.visible = not on      # the menu is easier to read without it
		if on:
			s.audio.silence()


func _physics_process(dt: float) -> void:
	if _paused:
		return
	now += dt
	var before := _phase_time
	_phase_time += dt
	var controls: Array[RiderControls] = []
	for s in seats:
		controls.append(s.input.read(dt))
	match _phase:
		Phase.READY:
			_count_down(before)
		Phase.RIDE:
			if pilot:
				pilot.drive(rider, controls[0])
	for s in seats:
		if s.done:
			_run_out(s, controls[s.index], dt)
		elif _phase == Phase.RIDE and race.lost(s.rider):
			race.put_back(s.entry)
			s.snap()
			s.hud.shout("BACK ON COURSE", Hud.ICE)
	_store()
	race.step(controls, dt)
	if _phase == Phase.RIDE:
		mode.step(dt)


func _count_down(before: float) -> void:
	const LEAD := 0.6
	const BEAT := 0.7
	for s in seats:
		s.hud.countdown = clampi(3 - int((_phase_time - LEAD) / BEAT), 0, 3) if _phase_time > LEAD else 0
	for i in 3:
		if before < LEAD + i * BEAT and _phase_time >= LEAD + i * BEAT:
			seats[0].audio.play("count", 0.6)
	if _phase_time < LEAD + 3 * BEAT:
		return
	_phase = Phase.RIDE
	_phase_time = 0.0
	seats[0].audio.play("go", 0.6)
	for s in seats:
		s.hud.countdown = 0
		s.hud.shout("DROP IN!", Hud.SUN)
	race.go()


## Past the line: pull up, and stop dead rather than leave the hill.
func _run_out(s: Seat, c: RiderControls, dt: float) -> void:
	s.done_for += dt
	c.clear()
	c.brake = s.done_for > 0.5
	if absf(s.rider.progress.y) > field.course.band - 16.0 or s.rider.progress.x > field.course.length - 16.0:
		s.rider.vel = Vector3.ZERO


## Called by the mode once a player's run is over. The results wait for everyone.
func finish(s: Seat) -> void:
	s.done = true
	s.hud.set_card("finish")
	Music.sting(race.place_of(s.entry) == 1 if race.entries.size() > 1 else s.hud.new_best)
	if seats.all(func(o: Seat) -> bool: return o.done):
		_phase = Phase.FINISH
		_phase_time = 0.0


## At each pair of flags: the gap to the best run if there is one to beat, or else to the leader.
func _on_split(e: Race.Entry, n: int) -> void:
	var s := _seat_of(e)
	if s == null:
		return
	if not mode.splits:
		return
	var against := mode.split_time(n)
	var mine := race.clock + mode.handicap(e)
	var first := INF
	for o in race.entries:
		if o != e and o.splits.size() > n:
			first = minf(first, o.splits[n] + mode.handicap(o))
	# A ghost is what you are up against, when there is one.
	if against > 0.0 or first < INF:
		var gap := mine - (against if against > 0.0 else first)
		s.hud.split("%s%.2f" % ["+" if gap >= 0.0 else "-", absf(gap)], gap < 0.0)
	else:
		s.hud.split(Hud.clock(race.clock), true)
	s.audio.play("flag", 0.4)


func _on_passed(human: Race.Entry, other: Race.Entry, ahead: bool) -> void:
	var s := _seat_of(human)
	s.hud.split(("PAST %s" if ahead else "%s GOES BY") % other.label, ahead)
	if ahead:
		s.audio.play("cheer", 0.35)


func _process(dt: float) -> void:
	if _paused:
		return
	RenderingServer.global_shader_parameter_set("fx_time", now)
	# Draw between the last two physics steps, so motion is smooth at any rate.
	var t := Engine.get_physics_interpolation_fraction()
	var eyes: Array[Vector3] = []
	for s in seats:
		eyes.append(s.camera.global_position)
	for i in _views.size():
		var lean := seats[i].input.controls.lean if i < seats.size() else race.entries[i].controls.lean
		_views[i].draw(t, dt, now, lean, eyes)
	for s in seats:
		s.draw(dt, _views, race)
		s.hud.time = mode.time_for(s)
	mode.draw(dt)
