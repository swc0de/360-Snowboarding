class_name Pilot
extends RefCounted
## Rides the course line. Used by tests and the attract demo now,
## and the base for AI rivals later.

var line_u := 0.0
var look_time := 0.9
var tuck_limit := 0.25
var top := 99.0               ## Never mean to go faster than this, m/s.
var shortcuts := false     ## Take side trails.
var path: Array[Vector2] = []  ## (s, u) points to ride through, such as gates. Replaces line_u.
var trick_spin := 0        ## Degrees to turn on the next jump. Negative is to the left.
var trick_grab := ""       ## Grabs.LIST name to hold on the next jump.


func drive(r: RiderPhysics, c: RiderControls) -> void:
	c.clear()
	var ahead := 8.0 + r.speed * look_time
	var goal := r.field.course.to_world_xz(r.progress.x + ahead, line_at(r, r.progress.x + ahead))
	var to := Vector3(goal.x - r.pos.x, 0, goal.y - r.pos.z).normalized()
	var flat := Vector3(r.fwd.x, 0, r.fwd.z).normalized()
	if r.state == RiderPhysics.State.AIR:
		var going := Vector3(r.vel.x, 0, r.vel.z).normalized()
		var left := deg_to_rad(absi(trick_spin)) - r.spin_total * signf(trick_spin)
		if left > r.spin_rate * r.spin_rate / (2.0 * r.tune.air_yaw_stop) + 0.05:
			c.spin = true
			c.steer = signf(trick_spin)
		elif trick_spin == 0:
			# Fly straight: point the board where the rider is going.
			c.steer = clampf(-flat.signed_angle_to(going, Vector3.UP) * 1.5, -0.6, 0.6)
		var err := (r.up - r.land_normal).dot(going)
		c.lean = clampf(-err * 4.0, -1.0, 1.0)
		if trick_grab != "" and (r.land_time < 0.0 or r.land_time > 0.65) and not (r.grab == "" and r.land_time > 0.0 and r.land_time < 1.0):
			c.grab = Grabs.LIST[trick_grab].hand
			if r.grab == "":
				c.lean = Grabs.LIST[trick_grab].lean
		return
	var turn := -flat.signed_angle_to(to, Vector3.UP)
	c.steer = clampf(turn * 3.0, -0.8, 0.8)
	var limit := minf(corner_speed(r), top)
	c.tuck = absf(turn) < tuck_limit and r.speed < limit * 0.95
	c.brake = r.speed > limit * 1.08


func line_at(r: RiderPhysics, s: float) -> float:
	if path.size():
		for i in path.size():
			if s < path[i].x:
				if i == 0:
					return path[0].y
				return lerpf(path[i - 1].y, path[i].y, smoothstep(path[i - 1].x, path[i].x, s))
		return path[-1].y
	if shortcuts:
		for t in r.field.course.trails:
			if s > t.from_s() and s < t.to_s():
				return t.centre_at(s)
	return line_u


## How sharply the chosen line itself bends, for side trails that cut across.
func _bend(r: RiderPhysics, s: float) -> float:
	var course := r.field.course
	var trail: Trail
	if shortcuts:
		for t in course.trails:
			if s - 14.0 > t.from_s() and s + 14.0 < t.to_s():
				trail = t
	if trail == null:
		return course.curvature_at(s)
	var a := course.to_world_xz(s - 14.0, line_at(r, s - 14.0))
	var b := course.to_world_xz(s, line_at(r, s))
	var c := course.to_world_xz(s + 14.0, line_at(r, s + 14.0))
	return 0.6 * (b - a).angle_to(c - b) / 14.0   # a side trail is wide enough to cut a little


## Fastest speed that still holds the bends coming up, allowing for ice.
func corner_speed(r: RiderPhysics) -> float:
	var course := r.field.course
	var best := 99.0
	var reach := 10.0 + r.speed * 2.2
	var d := 5.0
	while d < reach:
		var s := r.progress.x + d
		var k := absf(_bend(r, s))
		if k > 0.001:
			var snow := course.snow(s, line_u)
			var grip := lerpf(r.tune.grip_packed, r.tune.grip_ice, snow.x) * 0.62
			# Distance left to slow down buys extra speed now.
			best = minf(best, sqrt(grip / k + 2.0 * 4.0 * d))
		d += 10.0
	return best
