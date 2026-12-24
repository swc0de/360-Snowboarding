extends SceneTree
## Whole races against a clumsy and a tidy player. Everyone must finish, and the
## result has to depend on how well the player rides.
## godot --headless --path . --script res://tests/race.gd -- [course] [races]

const DT := 1.0 / 120.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var course := Courses.make(args[0] if args.size() else "emberwood")
	var races := args[1].to_int() if args.size() > 1 else 6
	var field := TerrainField.new()
	field.build(course)
	var view := CourseView.new()
	root.add_child(view)
	view.setup(field)
	var bad := 0
	var mean := {}
	var wins := {}
	var falls := {}
	var bumps := 0
	var swaps := 0
	var rival_falls := 0
	var gaps := 0.0
	for tidy: bool in [false, true]:
		var places := 0
		for n in races:
			var race := Race.new(field, [Roster.kitted(0)] as Array[Dictionary], Roster.rivals([0]))
			race.line_up(n * 7 + (100 if tidy else 0))
			var counts := {"bump": 0, "swap": 0}
			race.passed.connect(func(_m: Race.Entry, _e: Race.Entry, _a: bool) -> void: counts.swap += 1)
			for e in race.entries:
				e.rider.bumped.connect(func(_i: float) -> void: counts.bump += 1)
				e.rider.crashed.connect(func(_i: float) -> void: falls[e.who.name] = falls.get(e.who.name, 0) + 1)
			race.go()
			var me := race.entries[0]
			var pilot := Pilot.new()
			var c := RiderControls.new()
			var ideal := RiderControls.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = n
			var next := 0.0
			while race.clock < 180.0 and race.entries.any(func(e: Race.Entry) -> bool: return e.time == 0.0):
				if me.time > 0.0:
					c.clear()
					c.brake = true
					if me.rider.progress.x > course.length - 16.0:
						me.rider.vel = Vector3.ZERO
				elif tidy:
					pilot.drive(me.rider, c)
				elif race.clock >= next:
					next = race.clock + rng.randf_range(0.22, 0.42)
					var was := me.rider.state
					me.rider.state = RiderPhysics.State.GROUND
					pilot.line_u = rng.randf_range(-7, 7)
					pilot.drive(me.rider, ideal)
					me.rider.state = was
					c.steer = clampf(ideal.steer * rng.randf_range(0.8, 2.0) + rng.randfn(0, 0.1), -1, 1)
					c.tuck = ideal.tuck and rng.randf() < 0.6
					c.brake = ideal.brake
				if me.time == 0.0 and race.lost(me.rider):
					race.put_back(me)
				race.step([c] as Array[RiderControls], DT)
			var row := PackedStringArray()
			for e in race.order:
				row.append("%s %.1f%s" % [e.who.name, e.time, "" if e.rescues == 0 else " (%d put back)" % e.rescues])
				if e.time == 0.0:
					bad += 1
					print("  FAIL %s never finished, s=%.0f u=%.0f" % [e.who.name, e.rider.progress.x, e.rider.progress.y])
			places += race.place_of(me)
			var near := INF
			for e in race.entries:
				if e != me:
					near = minf(near, absf(e.time - me.time))
			gaps += near
			bumps += counts.bump
			swaps += counts.swap
			wins[race.order[0].who.name] = wins.get(race.order[0].who.name, 0) + 1
			print("  %s %d  %s   passes %d  bumps %d" % ["tidy  " if tidy else "clumsy", n, "  ".join(row), counts.swap, counts.bump])
		mean[tidy] = float(places) / races
	for name: String in ["BRICK", "MIKA", "GRANT"]:
		rival_falls += falls.get(name, 0)
	var each := rival_falls / (races * 6.0)
	print("  wins %s  falls %s" % [wins, falls])
	for t: Array in [
			["clumsy player's average place", mean[false], 2.0, 3.6], ["tidy player's average place", mean[true], 1.0, 2.0],
			["falls per rival per race", each, 0.05, 2.0], ["passes per race", swaps / (races * 2.0), 2.0, 40.0],
			["seconds to the nearest rival", gaps / (races * 2.0), 0.0, 2.5],
			["bumps per race", bumps / (races * 2.0), 0.5, 60.0]]:
		var ok: bool = t[1] >= t[2] and t[1] <= t[3]
		bad += 0 if ok else 1
		print("  %s %-34s %.2f   want %.1f to %.1f" % ["ok  " if ok else "FAIL", t[0], t[1], t[2], t[3]])
	print("RESULT: ", "PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
