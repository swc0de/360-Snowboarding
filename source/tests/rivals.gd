extends SceneTree
## The rivals at time attack, trick attack and gates, without drawing anything.
## They have to be worth riding against: quick, scoring, and through most gates.
## godot --headless --path . --script res://tests/rivals.gd -- [course] [runs]

const DT := 1.0 / 120.0

var _bad := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var name := args[0] if args.size() else "emberwood"
	var runs := args[1].to_int() if args.size() > 1 else 3
	var course := Courses.make(name)
	var field := TerrainField.new()
	field.build(course)
	var view := CourseView.new()
	root.add_child(view)
	view.setup(field)
	if name in Courses.RACES:
		_time(field, runs)
		_gates(field, runs)
	_tricks(field, runs)
	print("RESULT: ", "PASS" if _bad == 0 else "FAILED")
	quit(1 if _bad else 0)


func _check(label: String, v: float, lo: float, hi: float) -> void:
	var ok := v >= lo and v <= hi
	_bad += 0 if ok else 1
	print("  %s %-44s %.2f   want %.1f to %.1f" % ["ok  " if ok else "FAIL", label, v, lo, hi])


func _race(field: TerrainField, n: int) -> Race:
	var race := Race.new(field, [Roster.kitted(0)] as Array[Dictionary], Roster.rivals([0]))
	race.line_up(n * 7 + 3)
	return race


## Rides until everyone is down. `each` is called every step.
func _ride(race: Race, pilot: Pilot, limit: float, each := Callable()) -> void:
	race.go()
	var me := race.entries[0]
	var c := RiderControls.new()
	while race.clock < limit and race.entries.any(func(e: Race.Entry) -> bool: return e.time == 0.0):
		if me.time == 0.0:
			pilot.drive(me.rider, c)
			if race.lost(me.rider):
				race.put_back(me)
		else:
			c.clear()
			c.brake = true
			if me.rider.progress.x > race.field.course.length - 16.0:
				me.rider.vel = Vector3.ZERO
		race.step([c] as Array[RiderControls], DT)
		if each.is_valid():
			each.call()


func _time(field: TerrainField, runs: int) -> void:
	var behind := 0.0
	var closest := INF
	for n in runs:
		var race := _race(field, n)
		for e in race.entries.slice(1):
			TimeAttack.brief(e.rival)
		_ride(race, Pilot.new(), 200.0)
		var row := PackedStringArray()
		for e in race.entries:
			row.append("%s %.1f" % [e.label, e.time])
			if e != race.entries[0]:
				_bad += 0 if e.time > 0.0 else 1
				behind += (e.time - race.entries[0].time) / (runs * 3)
				closest = minf(closest, e.time - race.entries[0].time)
		print("  time   ", "  ".join(row))
	_check("seconds behind a tidy rider", behind, -3.0, 9.0)
	_check("the best of them", closest, -9.0, 4.0)


func _gates(field: TerrainField, runs: int) -> void:
	var gates := GateChallenge.lay(field.course)
	var missed := 0.0
	var behind := 0.0
	for n in runs:
		var race := _race(field, n)
		for e in race.entries.slice(1):
			GateChallenge.brief(e.rival, gates)
		var pilot := Pilot.new()
		pilot.path = gates.duplicate()
		pilot.look_time = 0.55
		pilot.top = 23.0
		var next := [0, 0, 0, 0]
		var miss := [0, 0, 0, 0]
		_ride(race, pilot, 240.0, func() -> void:
			for i in 4:
				var at := race.entries[i].rider.progress
				while next[i] < gates.size() and at.x >= gates[next[i]].x:
					miss[i] += 0 if absf(at.y - gates[next[i]].y) <= GateChallenge.HALF else 1
					next[i] += 1)
		var row := PackedStringArray()
		for i in 4:
			var e := race.entries[i]
			row.append("%s %.1f +%d" % [e.label, e.time, miss[i] * 2])
			if i:
				_bad += 0 if e.time > 0.0 else 1
				missed += miss[i] / float(gates.size() * runs * 3)
				behind += (e.time + miss[i] * 2.0 - race.entries[0].time - miss[0] * 2.0) / (runs * 3)
		print("  gates  ", "  ".join(row), "   of ", gates.size())
	_check("share of gates missed", missed, 0.0, 0.25)
	_check("seconds behind a rider who knows the line", behind, -4.0, 14.0)


func _tricks(field: TerrainField, runs: int) -> void:
	var mean := 0.0
	var most := 0
	var landed := [0]
	var falls := [0]
	var mine := 0.0
	for n in runs:
		var race := _race(field, n)
		var scores: Array[TrickScore] = []
		for e in race.entries:
			scores.append(TrickScore.new(e.rider))
			if e.rival:
				TrickAttack.brief(e.rival)
				scores[-1].scored.connect(func(_n: String, _p: int, _c: String) -> void: landed[0] += 1)
				e.rider.crashed.connect(func(_i: float) -> void: falls[0] += 1)
		race.finished.connect(func(e: Race.Entry) -> void: race.send_up(e))
		var pilot := Pilot.new()
		pilot.trick_spin = 360
		pilot.trick_grab = "INDY"
		_ride(race, pilot, TrickAttack.LIMIT)
		var row := PackedStringArray()
		for i in 4:
			row.append("%s %d (%s)" % [race.entries[i].label, scores[i].total, scores[i].best_name])
			if i:
				mean += scores[i].total / (runs * 3.0)
				most = maxi(most, scores[i].total)
			else:
				mine += scores[i].total / float(runs)
		print("  tricks ", "  ".join(row))
	print("  a rider who only does 360 indys scores %d" % mine)
	print("  most ", most)
	_check("points per rival", mean, 500.0, 9000.0)
	_check("tricks landed per rival", landed[0] / (runs * 3.0), 1.5, 30.0)
	_check("falls per rival", falls[0] / (runs * 3.0), 0.0, 4.0)
