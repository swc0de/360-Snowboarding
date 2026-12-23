extends SceneTree
## A clumsy human: late reactions, over-steering, never touches air control on
## purpose. Reports why they fall. godot --headless --path . --script res://tests/novice.gd

const DT := 1.0 / 120.0


func _initialize() -> void:
	var course := Courses.make(OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args().size() and OS.get_cmdline_user_args()[-1] in Courses.NAMES else "proving")
	var field := TerrainField.new()
	field.build(course)
	var view := CourseView.new()
	root.add_child(view)
	view.setup(field)
	var why := {"tilt": 0, "yaw": 0, "impact": 0, "tree": 0}
	var times := 0.0
	const RUNS := 12
	for n in RUNS:
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + n
		var r := RiderPhysics.new(field)
		r.place(course.start_s, 0)
		var pilot := Pilot.new()
		var ideal := RiderControls.new()
		var c := RiderControls.new()
		r.crashed.connect(func(_i: float) -> void:
			var k := "tree"
			if r.state == RiderPhysics.State.CRASH and r.land_severity >= 1.0 and r.air_time > 0.0:
				var tilt := r.land_tilt / r.tune.crash_tilt_deg
				var yaw := r.land_yaw / r.tune.crash_yaw_deg
				k = "tilt" if tilt > yaw else "yaw"
				if r.land_impact / r.tune.crash_impact >= 1.0: k = "impact"
				r.land_severity = 0.0
			why[k] += 1
			print("    seed %d s=%d u=%d %s tilt %d yaw %d hit %d air %.2f" % [n, r.progress.x, r.progress.y, k, r.land_tilt, r.land_yaw, r.land_impact, r.air_time]))
		var t := 0.0
		var next := 0.0
		var jump_until := -1.0
		while r.progress.x < course.finish_s and t < 200.0:
			if t >= next:
				# Decides three times a second, from what was true just now, with heavy hands.
				next = t + rng.randf_range(0.22, 0.42)
				var was := r.state
				r.state = RiderPhysics.State.GROUND
				pilot.line_u = rng.randf_range(-9, 9)
				pilot.drive(r, ideal)
				r.state = was
				c.steer = clampf(ideal.steer * rng.randf_range(0.8, 2.2) + rng.randfn(0, 0.12), -1, 1)
				c.tuck = ideal.tuck and rng.randf() < 0.6
				c.brake = ideal.brake
				if rng.randf() < 0.06:
					jump_until = t + rng.randf_range(0.2, 0.9)
			c.charge = t < jump_until
			r.step(c, DT)
			t += DT
		times += t
	var total: int = why.tilt + why.yaw + why.impact + why.tree
	print("  crashes per run %.1f  by cause %s  average time %.0f s" % [float(total) / RUNS, why, times / RUNS])
	var ok := float(total) / RUNS <= 2.5
	print("RESULT: ", "PASS" if ok else "FAILED (want at most 2.5 falls a run)")
	quit(0 if ok else 1)
