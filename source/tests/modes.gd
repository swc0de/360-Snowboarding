extends Node
## Plays each mode in the real game until it ends.
## godot --headless --path . --fixed-fps 60 res://tests/modes.tscn -- [time|tricks|gates|training|versus]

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


func wait(t: float) -> void:
	for i in int(t * 60.0):
		await get_tree().process_frame


func until(limit: float, done: Callable) -> bool:
	for i in int(limit * 60.0):
		if done.call():
			return true
		await get_tree().process_frame
	return false


func start(mode: Session.Mode, course: String) -> void:
	Session.mode = mode
	Session.course = course
	Session.riders = [0, 2]
	Session.boards = [0, 0]
	game = (load("res://src/core/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await wait(0.1)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for name: String in ["time", "tricks", "gates", "training", "versus"]:
		if args.is_empty() or name in args:
			print(name.capitalize())
			await call(name)
			game.queue_free()
			await wait(0.2)
	print("RESULT: ", "PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails else 0)


func finished() -> bool:
	return game._hud.card == "finish"


func time() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.ghost_path("kilowatt")))
	await start(Session.Mode.TIME, "kilowatt")
	check("three rivals ride too", game.race.entries.size() == 4)
	check("and wait for nobody", game.mode.rivals().all(func(e: Race.Entry) -> bool: return not e.rival.waits))
	check("no ghost yet", game.mode.ghost.run.is_empty())
	game.pilot = Pilot.new()
	game.pilot.tuck_limit = 0.0       # stands up all the way: a slow first run
	check("first run finishes", await until(120.0, finished), game._hud.headline)
	var first: float = game.race.entries[0].time
	var saved := Records.load_ghost("kilowatt")
	check("time and ghost are saved", absf(Records.best("time", "kilowatt") - first) < 0.01 and absf(saved.get("time", 0.0) - first) < 0.01)
	await wait(1.0)
	key(KEY_SPACE, true)
	await wait(0.1)
	key(KEY_SPACE, false)
	check("space rides again", game.race.clock == 0.0)
	await wait(6.0)
	var g: Ghost = game.mode.ghost
	var i := int(game.race.clock * 30.0) * Ghost.STRIDE
	check("the ghost rides its line", g.visible and g._body.pos.distance_to(Vector3(saved.data[i], saved.data[i + 1], saved.data[i + 2])) < 1.5, g._body.pos)
	game.pilot.tuck_limit = 0.25
	check("second run finishes", await until(120.0, finished), game._hud.headline)
	var second: float = game.race.entries[0].time
	check("a faster run replaces the ghost", second < first and absf(Records.load_ghost("kilowatt").time - second) < 0.01, [first, second])
	check("the gap to the ghost is shown", "GHOST" in game._hud.lines[1][0], game._hud.lines[1][0])
	check("the rivals come home", await until(60.0, func() -> bool: return game.race.entries.all(func(e: Race.Entry) -> bool: return e.time > 0.0)))
	check("placed by time", in_order(func(e: Race.Entry) -> float: return e.time))


## Whether the standings go up in `worth`, first to last.
func in_order(worth: Callable) -> bool:
	for i in 3:
		if worth.call(game.race.order[i]) > worth.call(game.race.order[i + 1]) + 0.06:
			return false
	return true


func tricks() -> void:
	await start(Session.Mode.TRICKS, "scrapyard")
	var pilot := Pilot.new()
	pilot.trick_spin = 360
	pilot.trick_grab = "INDY"
	game.pilot = pilot
	var tops := [0]
	var was := [0.0]
	var over := await until(130.0, func() -> bool:
		if game.rider.progress.x < was[0] - 200.0:
			tops[0] += 1
		was[0] = game.rider.progress.x
		return finished())
	check("time runs out", over and game.race.clock > 89.0 and game.race.clock < 96.0, game.race.clock)
	check("the park goes round", tops[0] >= 1, tops[0])
	check("points were scored and saved", game._score.total > 0 and Records.best("tricks", "scrapyard") == game._score.total, [game._score.total, game._score.best_name])
	await wait(3.0)
	check("nothing after the end", game.rider.speed < 12.0, game.rider.speed)
	var m: TrickAttack = game.mode
	check("rivals stop too", game.race.entries.all(func(e: Race.Entry) -> bool: return e.time > 0.0))
	var got := m.scores.map(func(s: TrickScore) -> int: return s.total)
	check("rivals score", got.slice(1).all(func(v: int) -> bool: return v > 0), got)
	check("placed by points", in_order(func(e: Race.Entry) -> float: return -m.points(e)), game.race.order.map(m.result_of))
	await wait(3.0)
	check("and score nothing after it", got == m.scores.map(func(s: TrickScore) -> int: return s.total))
	key(KEY_R, true)
	await wait(0.1)
	key(KEY_R, false)
	check("everyone starts again from nothing", m.scores.all(func(s: TrickScore) -> bool: return s.total == 0))


func gates() -> void:
	await start(Session.Mode.GATES, "lanternfall")
	var unseen := 0
	for i: int in game.mode.gates.size():
		var g: Vector2 = game.mode.gates[i]
		unseen += 0 if game.mode.shows(i, game.view.frame(maxf(g.x - 200.0, 5.0), 0.0).origin) else 1
	check("every gate can be seen from 200 m", unseen == 0, unseen)
	var pilot := Pilot.new()
	pilot.path = game.mode.gates.duplicate()
	pilot.look_time = 0.55
	pilot.top = 23.0
	pilot.path[2].y *= -1.0       # deliberately goes round one
	game.pilot = pilot
	check("run finishes", await until(130.0, finished), game._hud.headline)
	var m: GateChallenge = game.mode
	check("every gate is judged", m.hit + m.missed == m.gates.size() and m.missed >= 1 and m.hit > m.missed, [m.hit, m.missed])
	check("misses cost time", absf(Records.best("gates", "lanternfall") - game.race.entries[0].time - m.missed * 2.0) < 0.01, Records.best("gates", "lanternfall"))
	check("the rivals come home", await until(60.0, func() -> bool: return game.race.entries.all(func(e: Race.Entry) -> bool: return e.time > 0.0)))
	await wait(0.2)
	check("their gates are judged too", m.runs.all(func(r: GateChallenge.Run) -> bool: return r.hit + r.missed == m.gates.size() and r.hit > r.missed), m.runs.map(func(r: GateChallenge.Run) -> int: return r.missed))
	check("placed by time with the misses added", in_order(func(e: Race.Entry) -> float: return e.time + m.handicap(e)), game.race.order.map(m.result_of))


func training() -> void:
	await start(Session.Mode.TRAINING, "proving")
	game.pilot = Student.new()
	game.pilot.lesson = game.mode
	var m: Training = game.mode
	for i in Training.LESSONS.size():
		var from: float = game.race.clock
		var ok := await until(100.0, func() -> bool: return m.at > i or (i == Training.LESSONS.size() - 1 and m._done))
		check("lesson %d, %s" % [i + 1, Training.LESSONS[i][0].to_lower()], ok, "%.0f s" % (game.race.clock - from))
		if not ok:
			return
	key(KEY_R, true)
	await wait(0.1)
	key(KEY_R, false)
	m.at = 3
	m._done = false
	await wait(3.5)
	key(KEY_N, true)
	await wait(0.2)
	key(KEY_N, false)
	check("N skips a lesson", m.at == 4, m.at)


## Does what the lesson on screen says.
class Student extends Pilot:
	var lesson: Training
	var t := 0.0

	func drive(r: RiderPhysics, c: RiderControls) -> void:
		t += 1.0 / 120.0
		var air := r.state == RiderPhysics.State.AIR
		line_u = 0.0
		trick_spin = 0
		trick_grab = ""
		if lesson.at in [5, 6, 7, 8]:
			# The ramps: a big one near the bottom, smaller ones above.
			var next := INF
			for ramp in r.field.course.ramps:
				if ramp.center_s + ramp.length > r.progress.x and ramp.center_s < next:
					next = ramp.center_s
					line_u = ramp.offset_u
			trick_spin = {6: 180, 8: 360}.get(lesson.at, 0)
			trick_grab = "INDY" if lesson.at == 7 else ""
		super(r, c)
		if air:
			return
		match lesson.at:
			0: c.steer = 0.6 * signf(sin(t * 2.2))
			1: c.steer = signf(sin(t * 3.0))
			2: c.tuck = r.speed < 24.0
			3:
				c.brake = lesson._fast
				c.tuck = not lesson._fast
			4: c.charge = fmod(t, 2.0) < 1.0
			8:
				# Load up before the lip, shoulders wound to the right.
				for ramp in r.field.course.ramps:
					var gap := ramp.center_s + ramp.length - r.progress.x
					if gap > 0.4 and gap < r.speed * 0.9:
						c.charge = true
						c.spin = true
						c.steer = 1.0


func versus() -> void:
	await start(Session.Mode.VERSUS, "glassthroat")
	var a: RiderPhysics = game.seats[0].rider
	var b: RiderPhysics = game.seats[1].rider
	check("two players and two rivals", game.race.entries.size() == 4 and game.seats.size() == 2 and game.race.entries[1].rival == null)
	check("two pictures of the same hill", game.seats[0].world.world_3d == game.seats[1].world.world_3d and game.seats[1].world.size.y == 210, game.seats[1].world.size)
	await wait(4.0)
	key(KEY_D, true)
	await wait(0.4)
	check("D turns only player 1", a.edge > 0.4 and absf(b.edge) < 0.1, [a.edge, b.edge])
	key(KEY_D, false)
	key(KEY_LEFT, true)
	await wait(0.5)
	check("the arrows turn only player 2", b.edge < -0.4 and a.edge > -0.1, [a.edge, b.edge])
	key(KEY_LEFT, false)
	key(KEY_N, true)
	await wait(0.4)
	check("N crouches player 2", b.charge > 0.3 and a.charge == 0.0, [a.charge, b.charge])
	key(KEY_N, false)
	await wait(1.5)
	var end: float = game.field.course.finish_s
	a.place(end - 30.0, 0.0, 20.0)
	await wait(2.5)
	check("first home waits", game.seats[0].done and not game.seats[1].done and game._phase == 1)
	b.place(end - 30.0, 0.0, 20.0)
	await wait(2.5)
	check("both home shows results", game.seats[1].done and game._phase == 2 and game.race.place_of(game.race.entries[0]) == 1)
	key(KEY_N, true)
	await wait(0.1)
	key(KEY_N, false)
	check("player 2 can restart too", game.race.clock == 0.0 and not game.seats[0].done)
