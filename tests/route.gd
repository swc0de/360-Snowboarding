extends SceneTree
## A tidy rider takes the main line, then every shortcut.
## godot --headless --path . --script res://tests/route.gd -- COURSE

const DT := 1.0 / 120.0


func _initialize() -> void:
	var course := Courses.make(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "emberwood")
	var field := TerrainField.new()
	field.build(course)
	var view := CourseView.new()
	root.add_child(view)
	view.setup(field)
	var bad := 0
	var times := []
	for shortcuts: bool in ([false, true] if course.trails.size() else [false]):
		for u: float in [-3.0, 0.0, 3.0]:
			var r := RiderPhysics.new(field)
			r.place(course.start_s, u)
			var pilot := Pilot.new()
			pilot.line_u = u
			pilot.shortcuts = shortcuts
			var c := RiderControls.new()
			var stats := {"falls": 0, "bumps": 0, "air": 0.0, "top": 0.0}
			var log := PackedStringArray()
			r.crashed.connect(func(_i: float) -> void:
				stats.falls += 1
				log.append("fall s=%d u=%d" % [r.progress.x, r.progress.y]))
			r.bumped.connect(func(_i: float) -> void:
				stats.bumps += 1
				log.append("bump s=%d u=%d" % [r.progress.x, r.progress.y]))
			var t := 0.0
			var marks := PackedStringArray()
			var next := 0
			while r.progress.x < course.finish_s and t < 180.0:
				pilot.drive(r, c)
				r.step(c, DT)
				t += DT
				stats.air = maxf(stats.air, r.air_time)
				stats.top = maxf(stats.top, r.speed * 3.6)
				if next < course.splits.size() and r.progress.x >= course.splits[next]:
					marks.append("%.1f" % t)
					next += 1
			times.append(t)
			var ok: bool = t < 110.0 and stats.falls == 0
			bad += 0 if ok else 1
			print("  %s %s u=%+d  %.1f s  splits %s  falls %d  bumps %d  longest air %.1f s  top %d km/h  %s" % ["ok  " if ok else "FAIL", "shortcut " if shortcuts else "main line", u, t, marks, stats.falls, stats.bumps, stats.air, stats.top, log])
	if course.trails.is_empty():
		print("RESULT: ", "PASS" if bad == 0 else "FAILED")
		quit(1 if bad else 0)
		return
	var gain: float = times[1] - times[4]
	var fair := gain > 0.8 and gain < 5.0
	bad += 0 if fair else 1
	print("  %s the shortcut saves %.1f s" % ["ok  " if fair else "FAIL", gain])
	print("RESULT: ", "PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
