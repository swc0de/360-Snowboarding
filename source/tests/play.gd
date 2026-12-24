extends Node
## Plays the real game through real input events.
## godot --headless --path . --fixed-fps 60 res://tests/play.tscn

var game: Node
var fails := 0


func check(label: String, ok: bool, note: Variant = "") -> void:
	fails += 0 if ok else 1
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", label, note])


func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func pad(button: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)


func axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func wait(t: float) -> void:
	for i in int(t * 60.0):
		await get_tree().process_frame


func _ready() -> void:
	var mine := FileAccess.get_file_as_bytes(Bindings.PATH)  # put back at the end
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Bindings.PATH))
	await race_checks()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.PATH))
	Session.mode = Session.Mode.TIME   # the rest needs an empty hill
	Session.alone = true
	await start_game()
	var r: RiderPhysics = game.rider
	check("held at the start", r.locked and r.speed == 0.0)
	await wait(3.2)
	check("released after the countdown", not r.locked and r.speed > 2.0, r.speed)
	await wait(2.0)

	print("Keyboard")
	key(KEY_D, true)
	await wait(0.1)
	var tap: float = r.edge
	await wait(0.7)
	check("tap is gentler than hold", tap < 0.45 and r.edge > 0.65 and r.edge < 0.76, [tap, r.edge])
	var u0 := r.vel.normalized()
	await wait(0.3)
	check("D turns right", u0.cross(Vector3.UP).dot(r.vel) > 0.0)
	key(KEY_SHIFT, true)
	await wait(0.5)
	check("shift digs", r.edge > 0.95, r.edge)
	key(KEY_SHIFT, false)
	key(KEY_D, false)
	key(KEY_A, true)
	await wait(0.6)
	check("A leans left", r.edge < -0.6, r.edge)
	key(KEY_A, false)
	key(KEY_SPACE, true)
	await wait(0.75)
	check("space charges and crouches", r.charge > 0.95 and r.low > 0.9)
	key(KEY_SPACE, false)
	await wait(0.1)
	check("release jumps", r.state == RiderPhysics.State.AIR)
	await wait(1.5)
	r.place(90, 0, 14)  # mid-piste, clear of anything solid
	key(KEY_SPACE, true)
	await wait(0.75)
	key(KEY_SPACE, false)
	key(KEY_SHIFT, true)
	key(KEY_D, true)
	await wait(0.62)
	check("shift + D spins in the air", r.spin_rate > 3.0 or r.stance == -1, [r.spin_rate, r.stance])
	key(KEY_SHIFT, false)
	key(KEY_D, false)
	await wait(1.5)

	print("Tricks")
	r.place(90, 0, 16)
	r.damage = 0.0
	game._score.reset()
	key(KEY_SPACE, true)
	key(KEY_SHIFT, true)
	key(KEY_D, true)
	await wait(0.7)
	check("space + shift + D winds up", r.wind > 0.95, r.wind)
	key(KEY_SPACE, false)
	await wait(0.32)
	key(KEY_SHIFT, false)
	key(KEY_D, false)
	await wait(1.1)
	check("a half turn is scored", game._score.best_name == "180" and game._score.total > 0, [game._score.best_name, game._score.total, r.land_severity])
	r.place(90, 0, 16)
	r.pos.y += 4.0
	r._take_off()
	key(KEY_W, true)
	key(KEY_J, true)
	await wait(0.45)
	check("W + J grabs the nose", r.grab == "NOSE" and r.grab_reach >= 1.0, r.grab)
	key(KEY_W, false)
	key(KEY_J, false)
	await wait(0.25)
	check("letting go lets go", r.grab == "")
	r.place(90, 0, 16)
	r.pos.y += 4.0
	r._take_off()
	axis(JOY_AXIS_LEFT_Y, 1.0)
	pad(JOY_BUTTON_RIGHT_SHOULDER, true)
	await wait(0.45)
	check("stick back + RB grabs the tail", r.grab == "TAIL", r.grab)
	axis(JOY_AXIS_LEFT_Y, 0.0)
	pad(JOY_BUTTON_RIGHT_SHOULDER, false)
	await wait(1.2)
	r.place(90, 0, 16)
	r._crash(9.0)
	await wait(0.3)
	for i in 6:
		key(KEY_SPACE, true)
		await wait(0.07)
		key(KEY_SPACE, false)
		await wait(0.07)
	await wait(0.4)
	check("tapping jump gets up", r.state == RiderPhysics.State.GROUND, r.crash_time)

	print("Brakes")
	r.place(90, 0, 16)
	key(KEY_S, true)
	var v := r.speed
	await wait(0.6)
	check("S brakes", r.speed < v - 2.0, [v, r.speed])
	key(KEY_S, false)

	print("Pause, picture, restart")
	key(KEY_ESCAPE, true)
	await wait(0.1)
	key(KEY_ESCAPE, false)
	var held := r.pos
	await wait(0.5)
	check("pause stops the run", r.pos == held and game._hud.card == "paused")
	key(KEY_ESCAPE, true)
	await wait(0.3)
	key(KEY_ESCAPE, false)
	check("pause resumes", r.pos != held and game._hud.card == "")
	check("picture is 420 lines, HUD 360", game.seats[0].world.size.y == 420 and game.seats[0].hud_view.size.y == 360, game.seats[0].world.size)
	for i in 3:
		key(KEY_F2, true)
		await wait(0.1)
		key(KEY_F2, false)
		await wait(0.05)
		if i == 0:
			check("F2 switches to 520 lines", game.seats[0].world.size.y == 520, game.seats[0].world.size)
		if i == 1:
			check("then to HD, the window's own lines", game.seats[0].world.size.y == clampi(get_window().size.y, 520, 1080), game.seats[0].world.size)
	check("and then to 320 x 240", game.seats[0].world.size == Vector2i(320, 240), game.seats[0].world.size)
	key(KEY_R, true)
	await wait(0.1)
	key(KEY_R, false)
	check("R restarts", r.locked and r.progress.x < 26.0 and game._score.total == 0)

	print("Controller")
	await wait(3.6)
	axis(JOY_AXIS_LEFT_X, 0.45)
	await wait(0.7)
	check("half stick is a gentle carve", r.edge > 0.15 and r.edge < 0.5, r.edge)
	axis(JOY_AXIS_LEFT_X, 1.0)
	await wait(0.6)
	check("full stick digs", r.edge > 0.95, r.edge)
	axis(JOY_AXIS_LEFT_X, 0.0)
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait(0.5)
	check("RT tucks", r.low > 0.9)
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	pad(JOY_BUTTON_A, true)
	await wait(0.4)
	pad(JOY_BUTTON_A, false)
	await wait(0.08)
	check("A jumps", r.state == RiderPhysics.State.AIR)
	check("hints switched to controller", game._hud.pad)

	pad(JOY_BUTTON_BACK, true)
	await wait(0.05)
	pad(JOY_BUTTON_BACK, false)
	check("View restarts", r.locked)
	await wait(3.2)

	print("Out of bounds, finish, replay")
	r.place(300, 80, 10)
	await wait(0.2)
	check("leaving the mountain puts you back", absf(r.progress.y) < 5.0, r.progress)
	r.place(game.field.course.finish_s - 30.0, 0, 25)
	await wait(2.0)
	check("finish shows the time", game._hud.card == "finish" and game._hud.best > 0.0, game._hud.best)
	await wait(12.0)
	check("run-out stops safely", r.speed < 3.0 and is_finite(r.pos.x), r.progress)
	pad(JOY_BUTTON_A, true)
	await wait(0.1)
	pad(JOY_BUTTON_A, false)
	check("A rides again", r.locked and game._hud.card == "")

	print("Saved settings")
	game.queue_free()
	await wait(0.2)
	var cfg := ConfigFile.new()
	cfg.load(Bindings.PATH)
	cfg.set_value("bindings", "jump", ["k:N", "b:0"])
	cfg.save(Bindings.PATH)
	await start_game()
	check("picture choice is saved", cfg.get_value("video", "resolution") == 0 and game.seats[0].world.size.y == 240)
	await wait(3.2)
	key(KEY_N, true)
	await wait(0.4)
	check("a remapped key works", game.rider.charge > 0.3)
	key(KEY_N, false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Bindings.PATH))
	if mine.size():
		FileAccess.open(Bindings.PATH, FileAccess.WRITE).store_buffer(mine)
	print("RESULT: ", "PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


## A real race: rivals start, positions follow the riders, a shoulder moves a
## rival over, and the standings fill in.
func race_checks() -> void:
	print("Race")
	Session.mode = Session.Mode.RACE
	Session.course = "emberwood"
	await start_game()
	var race: Race = game.race
	race.line_up(31)       # the same rivals, with the same habits, every time
	var me := race.entries[0]
	var foe := race.entries[1]
	check("four on the grid", race.entries.size() == 4 and race.entries.all(func(e: Race.Entry) -> bool: return e.rider.locked))
	await wait(5.0)
	check("rivals set off", race.entries.all(func(e: Race.Entry) -> bool: return e.rider.progress.x > 30.0))
	me.rider.place(400, 0, 20)
	await wait(0.4)
	check("in front is first", race.place_of(me) == 1)
	me.rider.place(race.order[-1].rider.progress.x - 25.0, 0, 8)
	await wait(0.4)
	check("behind is last", race.place_of(me) == 4)
	# The same rival twice: left alone, then leaned on. The shove is the difference.
	me.rider.place(260, -9, 18)
	foe.rider.place(200, 1.3, 18)
	await wait(0.7)
	var alone := foe.rider.progress.y
	me.rider.place(200, 0, 18)
	foe.rider.place(200, 1.3, 18)
	var hits := [0]
	me.rider.bumped.connect(func(_i: float) -> void: hits[0] += 1)
	key(KEY_D, true)
	await wait(0.7)
	key(KEY_D, false)
	check("leaning on a rival moves them over", hits[0] > 0 and foe.rider.progress.y > alone + 0.15, [hits[0], alone, foe.rider.progress.y])
	for i in 4:
		race.entries[i].rider.place(race.field.course.finish_s - 40.0 - i * 30.0, i * 2.0 - 3.0, 22)
	await wait(3.0)
	check("results show while others ride", game._hud.card == "finish" and me.time > 0.0)
	await wait(12.0)
	check("everyone has a time", race.entries.all(func(e: Race.Entry) -> bool: return e.time > 0.0))
	check("everyone pulls up", race.entries.all(func(e: Race.Entry) -> bool: return e.rider.speed < 3.0), race.entries.map(func(e: Race.Entry) -> int: return roundi(e.rider.speed)))
	key(KEY_SPACE, true)
	await wait(0.1)
	key(KEY_SPACE, false)
	check("space races again", me.rider.locked and me.time == 0.0 and race.clock == 0.0 and foe.rider.locked)
	game.queue_free()
	await wait(0.2)


func start_game() -> void:
	game = (load("res://src/core/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await wait(0.1)
