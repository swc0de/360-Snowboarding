extends SceneTree
## Rides the half-pipe from wall to wall. Every wall should give real air, and
## the rider should come down inside the pipe and on their feet.
## godot --headless --path . --script res://tests/pipe.gd

const DT := 1.0 / 120.0


func _initialize() -> void:
	var course := Courses.make("scrapyard")
	var field := TerrainField.new()
	field.build(course)
	var pipe := course.pipe
	var bad := 0
	for jump: bool in [false, true]:
		for kmh: float in [40.0, 55.0]:
			var r := RiderPhysics.new(field)
			r.place(pipe.x + 20.0, 0.0, kmh / 3.6)
			var c := RiderControls.new()
			var side := 1.0
			var airs: Array[float] = []
			var out := [0]
			var falls := [0]
			var high := 0.0
			r.crashed.connect(func(_i: float) -> void: falls[0] += 1)
			r.landed.connect(func(_q: int, _i: float) -> void:
				if r.airtime_last > 0.35:
					airs.append(r.airtime_last)
					if absf(r.progress.y) > pipe.z + 1.0:
						out[0] += 1)
			var t := 0.0
			while r.progress.x < pipe.y - 25.0 and t < 60.0:
				c.clear()
				var flat := Vector3(r.fwd.x, 0, r.fwd.z).normalized()
				var tan := course.tangent_at(r.progress.x)
				var right := Vector3(-tan.y, 0, tan.x)
				if r.state == RiderPhysics.State.AIR:
					high = maxf(high, r.pos.y - field.height(r.pos.x, r.pos.z))
					# Bring the nose round to point back into the pipe.
					side = -signf(r.progress.y)
					var going := Vector3(r.vel.x, 0, r.vel.z).normalized()
					c.steer = clampf(-flat.signed_angle_to(going, Vector3.UP) * 1.5, -0.6, 0.6)
				else:
					# Across the pipe at an angle, over to the other wall.
					var want := (Vector3(tan.x, 0, tan.y) + right * side * 0.95).normalized()
					c.steer = clampf(-flat.signed_angle_to(want, Vector3.UP) * 3.0, -0.74, 0.74)
					if absf(r.progress.y) > pipe.z * 0.86 and signf(r.progress.y) == side:
						side = -side
					c.charge = jump and absf(r.progress.y) < pipe.z * 0.90 and signf(r.progress.y) == side
				r.step(c, DT)
				t += DT
			var best: float = airs.max() if airs.size() else 0.0
			var ok: bool = airs.size() >= 4 and out[0] == 0 and falls[0] <= 1 and best > 0.9 and best < 2.4
			bad += 0 if ok else 1
			print("  %s %s in at %d km/h: %d airs %s, longest %.2f s, %.1f m up, %d outside, %d falls, %.0f s" % ["ok  " if ok else "FAIL", "jumping" if jump else "rolling", kmh, airs.size(), airs.map(func(a: float) -> String: return "%.1f" % a), best, high, out[0], falls[0], t])
	print("RESULT: ", "PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
