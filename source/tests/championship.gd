extends SceneTree
## A whole championship from the hut and back, for one player or two. The riders
## are set down near each finish, in an order chosen here, so that the points can
## be checked.
## godot --headless --path . --fixed-fps 60 --script res://tests/championship.gd -- [single|versus]

var _bad := 0
var _duo := false


func _initialize() -> void:
	_run.call_deferred()


func _wait(t: float) -> void:
	for i in int(t * 60.0):
		await process_frame


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.05)


func _check(label: String, ok: bool, note: Variant = "") -> void:
	_bad += 0 if ok else 1
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", label, note])


func _until(limit: float, done: Callable) -> bool:
	for i in int(limit * 60.0):
		if done.call():
			return true
		await process_frame
	return false


func _in_game() -> bool:
	return current_scene != null and current_scene.get("race") != null


func _run() -> void:
	_duo = "versus" in OS.get_cmdline_user_args()
	Records.erase()
	Session.course = "kilowatt"
	Session.duo = false
	Session.riders = [0, 2]
	change_scene_to_file("res://src/ui/setup.tscn")
	await _wait(0.2)
	Session.mode = Session.Mode.CHAMPIONSHIP
	current_scene._refresh()
	await _tap(KEY_SPACE)
	await _tap(KEY_SPACE)
	_check("it asks how many are riding", current_scene.station() == "party")
	if _duo:
		await _tap(KEY_RIGHT)
	_check("and takes the answer", Session.players() == (2 if _duo else 1))
	await _tap(KEY_TAB)
	await _tap(KEY_SPACE)

	# Places for entries 0 to 3 in each race.
	var plan := [[1, 2, 3, 4], [2, 1, 4, 3], [4, 3, 2, 1], [1, 2, 4, 3], [2, 1, 3, 4]]
	var sum := [0, 0, 0, 0]
	var last := Courses.RACES.size() - 1
	for n in Courses.RACES.size():
		_check("race %d loads" % (n + 1), await _until(15.0, func() -> bool: return _in_game() and current_scene.field.course.title == Courses.titles(Courses.RACES[n])[0]))
		var game := current_scene
		var race: Race = game.race
		_check("  four riders, %d of them players" % race.humans, race.entries.size() == 4 and race.humans == (2 if _duo else 1) and game.seats.size() == race.humans)
		await _wait(3.5)
		await _tap(KEY_R)
		_check("  no starting over", race.clock > 0.5, race.clock)
		for i in 4:
			race.entries[i].rider.place(race.field.course.finish_s - 25.0 - 26.0 * plan[n % plan.size()][i], i * 3.0 - 4.5, 20.0)
		_check("  results come up", await _until(20.0, func() -> bool: return game._phase == 2))
		if n != 2:       # once, do not wait for the rivals
			await _until(20.0, func() -> bool: return race.entries.all(func(e: Race.Entry) -> bool: return e.time > 0.0))
		await _wait(1.0)
		for i in 4:
			sum[i] += Tour.POINTS[race.place_of(race.entries[i]) - 1]
		await _tap(KEY_SPACE)
		var tour := Session.tour
		_check("  the standings show", game.mode.card.visible and tour.ridden() == n + 1, game.mode.card.headline())
		_check("  the points add up", tour.lines.map(func(l: Tour.Line) -> int: return l.total) == sum, sum)
		var table := tour.table()
		_check("  best first", range(3).all(func(i: int) -> bool: return table[i].total >= table[i + 1].total))
		_check("  it is%s over" % ("" if n == last else " not"), tour.over() == (n == last))
		await _wait(1.0)
		if n < last:
			await _tap(KEY_SPACE)
	if not _duo:
		_check("the points are kept", Records.best(Records.TOUR, "points") == sum[0], Records.best(Records.TOUR, "points"))
		_check("so is the title", (Records.best(Records.TOUR, "titles") == 1) == Session.tour.table()[0].human)
		_check("best times count as race times", Records.best("race", "emberwood") > 0.0)
	await _tap(KEY_SPACE)
	_check("then a new one begins", await _until(15.0, func() -> bool: return _in_game() and Session.tour.ridden() == 0 and current_scene.field.course.title == "EMBERWOOD"))
	await _wait(3.5)
	await _tap(KEY_ESCAPE)
	_check("the pause menu cannot restart", current_scene._sheet._rows == (["RIDE ON", "OPTIONS", "GIVE UP"] as Array[String]))
	await _tap(KEY_M)
	await _wait(0.3)
	_check("giving up leads to the hut", current_scene is Setup and Session.tour == null)
	_check("with the old slope still picked", Session.course == "kilowatt", Session.course)
	print("RESULT: ", "PASS" if _bad == 0 else "FAILED")
	quit(1 if _bad else 0)
