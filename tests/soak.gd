extends SceneTree
## Riders with random hands. Looks for places to get stuck, falls through the
## snow and bad numbers. godot --headless --path . --script res://tests/soak.gd -- SEED

const DT := 1.0 / 120.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var first := args[0].to_int() if args.size() else 0
	var course := Courses.make(OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args().size() and OS.get_cmdline_user_args()[-1] in Courses.NAMES else "proving")
	var field := TerrainField.new()
	field.build(course)
	var view := CourseView.new()
	root.add_child(view)
	view.setup(field)  # places trees, huts and gates as obstacles
	var bad := 0
	for n in range(first, first + 5):
		var rng := RandomNumberGenerator.new()
		rng.seed = n
		var r := RiderPhysics.new(field)
		r.place(course.start_s, rng.randf_range(-6, 6))
		var c := RiderControls.new()
		var stats := {"crashes": 0, "rescues": 0, "bumps": 0}
		r.crashed.connect(func(_i: float) -> void: stats.crashes += 1)
		r.bumped.connect(func(_i: float) -> void: stats.bumps += 1)
		var t := 0.0
		var hold := 0.0
		var slow := 0.0
		var worst_slow := 0.0
		var deepest := 0.0
		var mark := r.progress.x
		var mark_t := 0.0
		var least := INF
		var least_s := 0.0
		while r.progress.x < course.finish_s and t < 400.0:
			hold -= DT
			if hold <= 0.0:
				hold = rng.randf_range(0.1, 1.8)
				c.steer = clampf(rng.randfn(0.0, 0.7), -1, 1)
				c.lean = clampf(rng.randfn(0.0, 0.6), -1, 1)
				c.tuck = rng.randf() < 0.4
				c.charge = rng.randf() < 0.35
				c.brake = rng.randf() < 0.08
				c.spin = rng.randf() < 0.3
				c.grab = rng.randi_range(0, 2) if rng.randf() < 0.4 else 0
			r.step(c, DT)
			t += DT
			if not (is_finite(r.pos.length()) and is_finite(r.vel.length()) and is_finite(r.fwd.length())):
				print("  BAD NUMBERS seed ", n)
				bad += 1
				break
			if t - mark_t >= 15.0:
				if r.progress.x - mark < least:
					least = r.progress.x - mark
					least_s = mark
				mark = r.progress.x
				mark_t = t
			slow = slow + DT if r.speed < 1.0 and not c.brake else 0.0
			worst_slow = maxf(worst_slow, slow)
			deepest = maxf(deepest, field.height(r.pos.x, r.pos.z) - r.pos.y)
			if absf(r.progress.y) > course.band - 16.0 or r.stalled > 6.0 or r.wedged > 2.5:
				stats.rescues += 1
				r.place(r.progress.x, 0.0, 8.0)
		var ok := t < 400.0 and worst_slow < 4.0 and deepest < 0.6
		bad += 0 if ok else 1
		print("  %s seed %d  finished in %.0f s  %s  longest stall %.1f s  deepest %.2f m  least progress in 15 s %.0f m at s=%.0f" % ["ok  " if ok else "FAIL", n, t, stats, worst_slow, deepest, least, least_s])
	print("RESULT: ", "PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
