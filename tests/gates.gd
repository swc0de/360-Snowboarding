extends SceneTree
## Lays the gates on every race course and sends a rider through them. The
## slalom has to be long enough to matter and possible to ride clean.
## godot --headless --path . --script res://tests/gates.gd

const DT := 1.0 / 120.0


func _initialize() -> void:
	var bad := 0
	for name in Courses.RACES:
		var course := Courses.make(name)
		var field := TerrainField.new()
		field.build(course)
		var gates := GateChallenge.lay(course)
		var r := RiderPhysics.new(field)
		r.place(course.start_s, 0.0)
		var pilot := Pilot.new()
		pilot.path = gates
		pilot.look_time = 0.55
		pilot.top = 23.0       # a slalom wants a quick, tidy pace, not a flat-out one
		var c := RiderControls.new()
		var next := 0
		var missed := PackedStringArray()
		var falls := [0]
		r.crashed.connect(func(_i: float) -> void: falls[0] += 1)
		var t := 0.0
		while r.progress.x < course.finish_s and t < 180.0:
			pilot.drive(r, c)
			r.step(c, DT)
			t += DT
			while next < gates.size() and r.progress.x >= gates[next].x:
				if absf(r.progress.y - gates[next].y) > GateChallenge.HALF:
					missed.append("%d" % gates[next].x)
				next += 1
		var ok: bool = gates.size() >= 14 and missed.size() <= 2 and t < 110.0
		bad += 0 if ok else 1
		print("  %s %-12s %d gates, %d missed %s, %.1f s, falls %d" % ["ok  " if ok else "FAIL", name, gates.size(), missed.size(), missed, t, falls[0]])
	print("RESULT: ", "PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
