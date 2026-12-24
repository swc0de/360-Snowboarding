extends SceneTree
## Physics checks. Run: godot --headless --path . --script res://tests/measure.gd
## One section only: add `-- carving` (speeds, carving, jumping, landing, slope, solid, tricks, falls).
## Prints the numbers behind the feel and fails if one leaves its intended range.

const DT := 1.0 / 120.0
var fails := 0
var fields := {}


func _initialize() -> void:
	var sections := {"speeds": speeds, "carving": carving, "jumping": jumping, "landing": landing_rules, "slope": slope_run, "solid": solid, "tricks": tricks, "falls": falls}
	var only := OS.get_cmdline_user_args()
	for key: String in sections:
		if only.is_empty() or key in only:
			sections[key].call()
	print("\nRESULT: ", "PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)


func check(label: String, value: float, lo: float, hi: float) -> void:
	var ok := value >= lo and value <= hi
	if not ok:
		fails += 1
	print("  %s %-46s %8.2f   want %.2f to %.2f" % ["ok  " if ok else "FAIL", label, value, lo, hi])


func plane(deg: float, kind := Vector2.ZERO, jump: Ramp = null) -> TerrainField:
	var key := "%s %s %s" % [deg, kind, jump]
	if not fields.has(key):
		var c := PlaneCourse.new(deg, kind, jump)
		c.bake()
		var f := TerrainField.new()
		f.build(c)
		# Perfectly even, so results only reflect the board.
		for i in f.heights.size():
			f.heights[i] = c.height_at(f.course_s[i])
			f.ice[i] = kind.x
			f.powder[i] = kind.y
		fields[key] = f
	return fields[key]


func rider(f: TerrainField, v: float, s := 40.0) -> RiderPhysics:
	var r := RiderPhysics.new(f)
	r.place(s, 0, v)
	return r


func run(r: RiderPhysics, c: RiderControls, t: float) -> void:
	for i in int(t / DT):
		r.step(c, DT)


func speeds() -> void:
	print("\nTop speed after 25 s on 15 degrees, km/h")
	var c := RiderControls.new()
	var out := {}
	for k: Array in [["packed", Vector2.ZERO], ["ice", Vector2(1, 0)], ["powder", Vector2(0, 1)]]:
		for tuck: bool in [false, true]:
			var r := rider(plane(15, k[1]), 10)
			c.tuck = tuck
			run(r, c, 25)
			out[k[0] + (" tuck" if tuck else "")] = r.speed * 3.6
	check("packed, standing", out["packed"], 90, 115)
	check("packed, tucked", out["packed tuck"], 115, 145)
	check("ice, standing", out["ice"], out["packed"] + 2, 125)
	check("powder, standing", out["powder"], 50, 80)
	var r2 := rider(plane(15), 0)
	c.tuck = false
	var t := 0.0
	while r2.speed < 60 / 3.6 and t < 30:
		r2.step(c, DT)
		t += DT
	check("seconds from rest to 60 km/h", t, 4, 8.5)


## Ride straight at speed, then hold a stick position. Report turn rate and speed cost.
func carving() -> void:
	print("\nTurning at 80 km/h on 12 degrees, over 1.2 s")
	print("  snow    stick   turned deg   radius m   speed kept %   slip deg   spray")
	var c := RiderControls.new()
	var res := {}
	for k: Array in [["packed", Vector2.ZERO], ["ice", Vector2(1, 0)], ["powder", Vector2(0, 1)]]:
		for stick: float in [0.25, 0.5, 0.75, 1.0]:
			var r := rider(plane(12, k[1]), 22.2)
			var coast := rider(plane(12, k[1]), 22.2)
			c.clear()
			run(coast, c, 1.2)
			c.steer = stick
			var d0 := r.vel
			var path := 0.0
			var top_slip := 0.0
			var top_spray := 0.0
			for i in int(1.2 / DT):
				r.step(c, DT)
				path += r.speed * DT
				top_slip = maxf(top_slip, absf(r.slip))
				top_spray = maxf(top_spray, r.spray)
			var ang := rad_to_deg(d0.angle_to(r.vel))
			var kept := r.speed / coast.speed * 100.0
			res["%s %.2f" % [k[0], stick]] = [ang, kept, rad_to_deg(top_slip), top_spray]
			print("  %-7s %.2f   %8.1f   %8.1f   %10.1f   %10.1f   %6.2f" % [k[0], stick, ang, path / deg_to_rad(maxf(ang, 0.1)), kept, rad_to_deg(top_slip), top_spray])
	check("gentle carve keeps speed, %", res["packed 0.50"][1], 95, 101)
	check("full carve keeps speed, %", res["packed 0.75"][1], 88, 98)
	check("dig costs speed, %", res["packed 1.00"][1], 60, 85)
	check("dig turns tighter than carve, ratio", res["packed 1.00"][0] / res["packed 0.75"][0], 1.2, 2.2)
	check("dig sprays more than carve, ratio", res["packed 1.00"][3] / res["packed 0.75"][3], 2, 99)
	check("gentle holds on ice, slip deg", res["ice 0.25"][2], 0, 8)
	check("full carve breaks loose on ice, slip deg", res["ice 0.75"][2], 9, 60)
	check("ice turns less than packed, ratio", res["ice 0.75"][0] / res["packed 0.75"][0], 0.2, 0.7)
	check("powder turns less than packed, ratio", res["powder 0.75"][0] / res["packed 0.75"][0], 0.6, 0.97)
	# Low stance
	var a := rider(plane(12), 22.2)
	c.clear()
	c.steer = 0.75
	c.tuck = true
	var d := a.vel
	run(a, c, 1.2)
	check("tucked turn vs standing, ratio", rad_to_deg(d.angle_to(a.vel)) / res["packed 0.75"][0], 0.45, 0.75)
	# Response: time from full left to full right edge.
	var b := rider(plane(12), 22.2)
	c.clear()
	c.steer = -0.75
	run(b, c, 1.0)
	c.steer = 0.75
	var t := 0.0
	while b.edge < 0.7 and t < 2:
		b.step(c, DT)
		t += DT
	check("edge to edge, seconds", t, 0.22, 0.45)
	# Brake
	var e := rider(plane(12), 22.2)
	c.clear()
	c.brake = true
	t = 0.0
	while e.speed > 3.0 and t < 9:
		e.step(c, DT)
		t += DT
	check("braking from 80 km/h, seconds", t, 1.8, 4.0)


func jumping() -> void:
	print("\nJumps")
	for charge_t: float in [0.05, 0.7]:
		var r := rider(plane(12), 20)
		var c := RiderControls.new()
		c.charge = true
		run(r, c, charge_t)
		c.charge = false
		var t := 0.0
		r.step(c, DT)
		while r.state == RiderPhysics.State.AIR and t < 5:
			r.step(c, DT)
			t += DT
		if charge_t < 0.1:
			check("tap hop, air seconds", t, 0.25, 0.6)
		else:
			check("full ollie, air seconds", t, 0.8, 1.25)
	var skilled_worst := 0.0
	var lazy_large := 0.0
	var lazy_small := 0.0
	print("  ramp at 80 km/h on 14 degrees, no air input:")
	for h: Array in [["small 1.3 m", 9.0, 1.3], ["medium 2.3 m", 11.0, 2.3], ["large 3.6 m", 14.0, 3.6]]:
		for pop: bool in [false, true]:
			for skilled: bool in [false, true]:
				var f := plane(14, Vector2.ZERO, Ramp.new(100, 0, h[1], 14, h[2]))
				var r := rider(f, 22.2, 60)
				var c := RiderControls.new()
				var p := Pilot.new()
				var got := [0, 0.0]
				r.landed.connect(func(q: int, _i: float) -> void: got[0] = q)
				r.crashed.connect(func(_i: float) -> void: got[0] = 3)
				var air := 0.0
				var flew := false
				for i in 1200:
					if skilled:
						p.drive(r, c)
					c.tuck = false
					c.charge = pop and not flew and r.progress.x > 82 and r.progress.x < 100 + h[1] - 0.6
					r.step(c, DT)
					if r.state == RiderPhysics.State.AIR:
						flew = true
						air += DT
					elif flew:
						break
				if skilled:
					skilled_worst = maxf(skilled_worst, r.land_severity)
				elif h[0].begins_with("large"):
					lazy_large = maxf(lazy_large, r.land_severity)
				elif h[0].begins_with("small") and not pop:
					lazy_small = r.land_severity
				print("    %-13s pop %-5s pitch input %-5s air %.2f s  tilt %4.1f  impact %4.1f  severity %.2f  %s" % [h[0], pop, skilled, air, r.land_tilt, r.land_impact, r.land_severity, RiderPhysics.Landing.keys()[got[0]]])
	check("matched by hand, worst severity", skilled_worst, 0, 0.65)
	check("small ramp with no input severity", lazy_small, 0, 0.55)
	check("large ramp with no input severity", lazy_large, 0.95, 1.4)


func landing_rules() -> void:
	print("\nLanding rules (3 m drop on 14 degrees at 70 km/h, board error in degrees)")
	var rows := {}
	for test: Array in [["matched", 0, 0], ["nose up 25", 25, 0], ["nose up 60", 60, 0], ["sideways 30", 0, 30], ["sideways 90", 0, 90], ["backwards 180", 0, 180]]:
		var r := rider(plane(14), 19.4)
		r.pos.y += 1.0
		r.state = RiderPhysics.State.AIR
		r.tune.air_assist = 0.0
		var right := r.fwd.cross(r.up)
		r.fwd = r.fwd.rotated(right, deg_to_rad(test[1])).rotated(r.up, deg_to_rad(test[2]))
		r.up = r.up.rotated(right, deg_to_rad(test[1]))
		var before := r.speed
		var c := RiderControls.new()
		while r.state == RiderPhysics.State.AIR:
			r.step(c, DT)
		rows[test[0]] = r
		print("    %-14s severity %.2f  speed kept %3.0f %%  state %s  stance %d" % [test[0], r.land_severity, r.speed / before * 100, RiderPhysics.State.keys()[r.state], r.stance])
	check("matched landing severity", rows["matched"].land_severity, 0, 0.42)
	check("25 deg out wobbles", rows["nose up 25"].wobble, 0.3, 2)
	check("60 deg out crashes", rows["nose up 60"].state, 2, 2)
	check("landing backwards rides switch", rows["backwards 180"].stance, -1, -1)


func slope_run() -> void:
	print("\nFull runs of the test slope")
	var t0 := Time.get_ticks_msec()
	var c := ProvingGround.new()
	c.bake()
	var f := TerrainField.new()
	f.build(c)
	print("  built in %d ms, grid %d x %d, length %.0f m, drop %.0f m" % [Time.get_ticks_msec() - t0, f.nx, f.nz, c.length, -c.base_height[-1]])
	var steps := 0
	var used := 0
	for u: float in [0.0, -9.0, 8.0]:
		var r := RiderPhysics.new(f)
		r.place(c.start_s, 0)
		var ctl := RiderControls.new()
		var p := Pilot.new()
		p.line_u = u
		var n := {"crash": 0, "sketchy": 0, "clean": 0, "air": 0.0, "top": 0.0, "longest": 0.0, "off": 0.0}
		r.crashed.connect(func(i: float) -> void:
			n.crash += 1
			print("    crash at s=%.0f u=%.0f impact %.1f severity %.2f tilt %.0f yaw %.0f" % [r.progress.x, r.progress.y, i, r.land_severity, r.land_tilt, r.land_yaw]))
		r.landed.connect(func(q: int, _i: float) -> void:
			if q == RiderPhysics.Landing.CLEAN: n.clean += 1
			if q == RiderPhysics.Landing.SKETCHY: n.sketchy += 1
			n.longest = maxf(n.longest, r.airtime_last))
		var t := 0.0
		var next := 100.0
		var trace := ""
		var tick := Time.get_ticks_usec()
		while r.progress.x < c.finish_s and t < 180:
			p.drive(r, ctl)
			r.step(ctl, DT)
			steps += 1
			t += DT
			n.top = maxf(n.top, r.speed)
			if absf(r.progress.y) > n.off:
				n.off = absf(r.progress.y)
				n["off_at"] = roundi(r.progress.x)
			if r.state == RiderPhysics.State.AIR:
				n.air += DT
			if r.progress.x > next:
				trace += " %d:%d" % [next, r.speed * 3.6]
				next += 100
			if not is_finite(r.pos.x):
				break
		used += Time.get_ticks_usec() - tick
		print("  line u=%+.0f  %.1f s  top %.0f km/h  %s" % [u, t, n.top * 3.6, n])
		print("    speed by distance:%s" % trace)
		check("finishes", t, 40, 90)
		check("widest point from the line, m", n.off, 0, 38)
		check("crashes", n.crash, 0, 0)
	print("  physics cost %.1f us per rider step" % (float(used) / steps))


## Nobody gets out through a fence at any speed or angle, and nobody is trapped
## behind one. Falls fill the damage
## meter and clean riding empties it.
func solid() -> void:
	print("\nFences and damage")
	var course := ProvingGround.new()
	course.bake()
	var f := TerrainField.new()
	f.build(course)
	var through := 0
	var tries := 0
	var stuck := 0
	for fence in course.fences:
		for outside: bool in [false, true]:
			for kmh: float in [15.0, 45.0, 80.0, 120.0]:
				for deg: float in [8.0, 30.0, 70.0]:
					var s := (fence.x + fence.y) * 0.5
					var line := absf(course.fence_at(s, fence.z))
					var r := RiderPhysics.new(f)
					r.place(s, (line + (2.0 if outside else -2.0)) * fence.z, 0.0)
					var toward := -1.0 if outside else 1.0
					# Positive u is to the right of travel; turn that way or the other.
					r.fwd = r.fwd.rotated(r.up, -deg_to_rad(deg) * fence.z * toward)
					r.vel = r.fwd * kmh / 3.6
					r.speed = r.vel.length()
					var c := RiderControls.new()
					tries += 1
					for i in int(2.0 / DT):
						r.step(c, DT)
						var at := absf(course.fence_at(r.progress.x, fence.z))
						if at == 0.0:
							break
						var beyond := (absf(r.progress.y) - at) * toward
						if not outside and beyond > 0.1 and r.pos.y - f.height(r.pos.x, r.pos.z) < 1.0:
							through += 1
							break
					run(r, c, 6.0)
					if r.speed < 1.0:
						stuck += 1
	print("  %d approaches" % tries)
	check("riders through a fence", through, 0, 0)
	check("riders left standing against a fence", stuck, 0, 0)
	var r2 := RiderPhysics.new(f)
	r2.place(60, 0, 15)
	r2._crash(9.0)
	var hurt := r2.damage
	check("damage from one fall", hurt, 0.15, 0.35)
	run(r2, RiderControls.new(), 10.0)
	check("damage healed by 10 s of riding", hurt - r2.damage, 0.08, 0.2)


## Rides one jump with the test pilot doing a trick. Returns the outcome.
func trick(kmh: float, ramp: Ramp, spin: int, grab: String, wind_up: bool, hold_on := false) -> Dictionary:
	var r := rider(plane(14, Vector2.ZERO, ramp), kmh / 3.6, 60)
	var c := RiderControls.new()
	var p := Pilot.new()
	p.trick_spin = spin
	p.trick_grab = grab
	var score := TrickScore.new(r)
	var out := {quality = 0, air = 0.0, name = "", points = 0, rider = r}
	score.scored.connect(func(n: String, pts: int, _q: String) -> void:
		out.name = n
		out.points = pts)
	r.landed.connect(func(q: int, _i: float) -> void: out.quality = q)
	r.crashed.connect(func(_i: float) -> void: out.quality = 3)
	var flew := false
	var lip := 100 + ramp.length - 0.6 if ramp else 100.0
	for i in 1500:
		p.drive(r, c)
		c.tuck = false
		if r.state == RiderPhysics.State.AIR:
			flew = true
			out.air += DT
			if hold_on:
				c.grab = Grabs.LIST[grab].hand
				if r.grab == "": c.lean = Grabs.LIST[grab].lean
		elif flew:
			break
		else:
			c.steer = 0.0
			c.brake = false
			c.charge = r.progress.x > lip - 20.0 and r.progress.x < lip
			if c.charge and wind_up and spin != 0:
				c.spin = true
				c.steer = signf(spin)
		r.step(c, DT)
	return out


func tricks() -> void:
	print("\nTricks, ridden by the test pilot")
	var jumps := {
		"flat, 60": [60.0, null], "small, 80": [80.0, Ramp.new(100, 0, 9, 14, 1.3)],
		"medium, 80": [80.0, Ramp.new(100, 0, 11, 14, 2.3)], "large, 100": [100.0, Ramp.new(100, 0, 14, 14, 3.6)],
	}
	var most := {}
	for key: String in jumps:
		for wound: bool in [false, true]:
			var line := ""
			for deg: int in [180, 360, 540, 720, 900, 1080]:
				var o := trick(jumps[key][0], jumps[key][1], deg, "", wound)
				line += "  %d %s" % [deg, ["-", "CLEAN", "sketchy", "CRASH"][o.quality]]
				if o.quality == 1 and o.name == str(deg):
					most[key + (" wound" if wound else "")] = deg
			print("    %-11s wind-up %-5s %s" % [key, wound, line])
	check("flat ground, biggest clean spin", most.get("flat, 60", 0), 180, 180)
	check("flat ground wound up", most.get("flat, 60 wound", 0), 180, 360)
	check("small ramp wound up", most.get("small, 80 wound", 0), 360, 720)
	check("large ramp without winding up", most.get("large, 100", 0), 360, 720)
	check("large ramp wound up", most.get("large, 100 wound", 0), 1080, 1080)
	var o1 := trick(80, jumps["small, 80"][1], 1080, "", true)
	check("1080 off a small ramp falls", o1.quality, 3, 3)
	var left := trick(80, jumps["small, 80"][1], -360, "", true)
	check("spins go left as well", left.rider.spin_total, -7.0, -5.6)

	var worst := 0
	var line2 := ""
	for id: String in Grabs.LIST:
		var g := trick(80, jumps["medium, 80"][1], 0, id, false)
		worst = maxi(worst, g.quality)
		line2 += "  %s %d (%s)" % [id, g.points, ["-", "clean", "sketchy", "crash"][g.quality]]
		check("%s is named" % id, 1.0 if g.name == id else 0.0, 1, 1)
	print("   %s" % line2)
	check("grabs let go in time land, worst result", worst, 1, 1)
	var held := trick(80, jumps["medium, 80"][1], 0, "INDY", false, true)
	check("holding a grab into the snow is not clean", held.quality, 2, 3)
	var both := trick(100, jumps["large, 100"][1], 540, "INDY", true)
	print("    540 with a grab: %s, %d points, %s" % [both.name, both.points, ["-", "clean", "sketchy", "crash"][both.quality]])
	check("spin and grab together, points", both.points, 900, 3000)

	# Scoring: repeats fade, falls score nothing.
	var r := rider(plane(14), 15)
	var s := TrickScore.new(r)
	var got: Array[int] = []
	s.scored.connect(func(_n: String, pts: int, _q: String) -> void: got.append(pts))
	for i in 3:
		r._reset_trick()
		r.spin_total = PI
		r.landed.emit(RiderPhysics.Landing.CLEAN, 5.0)
	check("second 180 is worth less, ratio", float(got[1]) / got[0], 0.6, 0.8)
	r._crash(9.0)
	check("a fall adds nothing", s.total, got[0] + got[1] + got[2], got[0] + got[1] + got[2])


func falls() -> void:
	print("\nFalls")
	# Board error at a fixed drop decides the kind of fall.
	for t: Array in [["sideways", 0, 90, RiderPhysics.Fall.EDGE], ["nose first", -65, 0, RiderPhysics.Fall.NOSE], ["tail first", 65, 0, RiderPhysics.Fall.TAIL]]:
		var r := rider(plane(14), 19.4)
		r._take_off()
		r.pos.y += 1.0
		r.tune.air_assist = 0.0
		r.tune.air_straighten = 0.0
		var right := r.fwd.cross(r.up)
		r.fwd = r.fwd.rotated(right, deg_to_rad(t[1])).rotated(r.up, deg_to_rad(t[2]))
		r.up = r.up.rotated(right, deg_to_rad(t[1]))
		var c := RiderControls.new()
		for i in 600:
			r.step(c, DT)
			if r.state != RiderPhysics.State.AIR:
				break
		check("%s falls as %s" % [t[0], RiderPhysics.Fall.keys()[t[3]]], r.fall if r.state == RiderPhysics.State.CRASH else -1, t[3], t[3])
	var down := func(tapping: bool, hurt: float) -> Array:
		var r := rider(plane(14), 20)
		r.damage = hurt
		r._crash(9.0)
		var out := r.knocked_out
		var c := RiderControls.new()
		var t := 0.0
		while r.state == RiderPhysics.State.CRASH and t < 9.0:
			c.charge = tapping and fmod(t, 0.2) < 0.1
			r.step(c, DT)
			t += DT
		return [t, out, r.damage]
	var idle: Array = down.call(false, 0.0)
	var quick: Array = down.call(true, 0.0)
	var ko: Array = down.call(false, 0.9)
	check("seconds down", idle[0], 1.3, 2.6)
	check("seconds saved by tapping jump", idle[0] - quick[0], 0.4, 1.6)
	check("seconds down when knocked out", ko[0], idle[0] + 0.5, 4.0)
	check("knock-out only at full damage", 1.0 if ko[1] and not idle[1] else 0.0, 1, 1)
	check("damage after a knock-out", ko[2], 0.4, 0.6)
	var sev := func(hurt: float) -> float:
		var r := rider(plane(14), 19.4)
		r._take_off()
		r.pos.y += 1.0
		r.damage = hurt
		var right := r.fwd.cross(r.up)
		r.fwd = r.fwd.rotated(right, deg_to_rad(28.0))
		r.up = r.up.rotated(right, deg_to_rad(28.0))
		var c := RiderControls.new()
		while r.state == RiderPhysics.State.AIR:
			r.step(c, DT)
		return r.land_severity
	check("same landing when badly hurt, severity ratio", sev.call(1.0) / sev.call(0.0), 1.15, 1.5)
