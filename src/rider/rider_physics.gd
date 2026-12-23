class_name RiderPhysics
extends RefCounted
## The board on the snow. No nodes and no engine physics, so the player, AI
## riders, ghosts and headless tests all run exactly the same code.

enum State { GROUND, AIR, CRASH }
enum Landing { NONE, CLEAN, SKETCHY, CRASH }
## How a fall started: hit something, caught an edge, over the nose, off the tail.
enum Fall { WALL, EDGE, NOSE, TAIL }

signal jumped(power: float)
signal landed(quality: Landing, impact: float)
signal crashed(impact: float)
signal bumped(impact: float)

const BODY_RADIUS := 0.45

var tune: RiderTuning
var field: TerrainField

var state := State.GROUND
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var fwd := Vector3.FORWARD   ## Direction of travel along the board.
var up := Vector3.UP         ## Top of the board.
var stance := 1              ## 1 = regular, -1 = riding switch.
var locked := false          ## Held at the start.

# Readouts for animation, sound, effects and tests.
var speed := 0.0
var edge := 0.0              ## -1 to 1, the actual edge after response lag.
var slip := 0.0              ## Angle between board and travel.
var spray := 0.0             ## 0 to 1, how much snow is being thrown.
var load := 1.0              ## Leg load in g.
var charge := 0.0            ## 0 to 1 jump charge.
var low := 0.0               ## 0 to 1 how far down the rider is.
var braking := 0.0
var wobble := 0.0            ## Seconds of unsteadiness left.
var air_time := 0.0
var airtime_last := 0.0
var spin_rate := 0.0
var crash_time := 0.0
var safe_time := 0.0         ## No crashes straight after recovery.
var land_time := -1.0        ## Predicted seconds to touchdown, or -1.
var land_normal := Vector3.UP
var land_severity := 0.0
var land_tilt := 0.0         ## Last landing: degrees off the slope.
var land_yaw := 0.0          ## Last landing: degrees off the direction of travel.
var land_impact := 0.0       ## Last landing: speed into the snow, m/s.
var ground := GroundSample.new()
var progress := Vector2.ZERO ## (s, u) course position.
var damage := 0.0            ## 0 to 1. Falls and rough landings add up; clean riding heals.
var fall := Fall.WALL
var knocked_out := false     ## This fall filled the damage meter: a slow recovery.

# Tricks. These keep their values after landing, until the next take-off.
var wind := 0.0              ## -1 to 1, shoulders wound up for a spin.
var spin_total := 0.0        ## Radians turned since take-off, signed.
var grab := ""               ## Grab in progress (Grabs.LIST), or "".
var grab_reach := 0.0        ## 0 to 1, hand on the board at 1.
var grabs_held := {}         ## Grab name to seconds held.
var took_off_switch := false

var _probe := GroundSample.new()
var _index := 0
var _tick := 0
var _was_charging := false
var _jumped := false
var _kick := 0.0             # Nose-up rotation still carried from the lip, rad/s.
var _wobble_phase := 0.0
var _kick_axis := Vector3.RIGHT
var _spun := false           # Spin button used in this jump.
var stalled := 0.0           ## Seconds without getting anywhere. The game puts the rider back on course.
var _stall_mark := 0.0
var wedged := 0.0            ## Seconds on their feet, trying to ride, and hardly moving.
var _rub := 0.0              # Time left turning away from something just touched.
var _rub_away := Vector3.ZERO
var _taps := 0               # Jump presses while down, to get up sooner.


func _init(terrain: TerrainField, tuning: RiderTuning = null) -> void:
	field = terrain
	tune = tuning if tuning else RiderTuning.new()


func place(s: float, u: float, start_speed := 0.0) -> void:
	var xz := field.course.to_world_xz(s, u)
	var t := field.course.tangent_at(s)
	field.sample(xz.x, xz.y, ground)
	pos = Vector3(xz.x, ground.height, xz.y)
	up = ground.normal
	fwd = _on_plane(Vector3(t.x, 0, t.y), up)
	vel = fwd * start_speed
	speed = start_speed
	state = State.GROUND
	stance = 1
	edge = 0.0
	slip = 0.0
	spray = 0.0
	load = 1.0
	charge = 0.0
	low = 0.0
	wobble = 0.0
	air_time = 0.0
	spin_rate = 0.0
	safe_time = 0.0
	land_time = -1.0
	knocked_out = false
	_reset_trick()
	_was_charging = false
	_index = field.course.nearest_index_global(xz)
	_update_progress()
	stalled = 0.0
	wedged = 0.0
	_stall_mark = progress.x
	_rub = 0.0


func step(c: RiderControls, dt: float) -> void:
	_tick += 1
	if locked:
		low = move_toward(low, 1.0 if (c.charge or c.tuck) else 0.0, dt * 5.0)
		return
	wobble = maxf(wobble - dt, 0.0)
	safe_time = maxf(safe_time - dt, 0.0)
	match state:
		State.GROUND:
			_ground(c, dt)
		State.AIR:
			_air(c, dt)
		State.CRASH:
			_tumble(c, dt)
	_collide()
	var was := progress
	_update_progress()
	_fence(was)
	_turn_away(dt)
	stalled += dt
	if c.brake or absf(progress.x - _stall_mark) > 4.0:
		stalled = 0.0
		_stall_mark = progress.x
	speed = vel.length()
	# A short burst does not count as getting free, so this drains, not resets.
	if state == State.GROUND and speed < 1.5 and not c.brake:
		wedged += dt
	else:
		wedged = maxf(wedged - dt * 3.0, 0.0)
	damage = maxf(damage - dt * 0.012, 0.0)


# --- On the snow ------------------------------------------------------------

func _ground(c: RiderControls, dt: float) -> void:
	field.sample(pos.x, pos.z, ground)
	var n := ground.normal
	fwd = _on_plane(fwd, n)
	up = n

	# Crouch, charge and release.
	if c.charge:
		charge = minf(charge + dt / tune.charge_time, 1.0)
	elif _was_charging and charge > 0.0:
		_was_charging = false
		_jump(n)
		return
	_was_charging = c.charge
	var winding := c.charge and c.spin and absf(c.steer) > 0.3
	wind = move_toward(wind, signf(c.steer) if winding else 0.0, dt / tune.wind_time)
	grab_reach = move_toward(grab_reach, 0.0, dt * 6.0)
	var is_low := c.charge or c.tuck
	low = move_toward(low, 1.0 if is_low else 0.0, dt * 6.0)
	braking = move_toward(braking, 1.0 if c.brake else 0.0, dt * 6.0)

	var ice := ground.ice
	var powder := ground.powder
	var unsteady := clampf(wobble * 1.4, 0.0, 1.0)

	# Edge follows the stick with some weight behind it. Letting go is quicker.
	# Winding up is done with the shoulders, so it does not dig the edge in.
	var want := c.steer * (0.25 if winding else 1.0)
	if unsteady > 0.0:
		_wobble_phase += dt * 15.0
		want = clampf(want * (1.0 - 0.45 * unsteady) + sin(_wobble_phase) * 0.42 * unsteady, -1.0, 1.0)
	var rate := lerpf(tune.edge_rate, tune.edge_rate_powder, powder) * tune.stat_turn
	if absf(want) < absf(edge) or want * edge < 0.0:
		rate *= 1.5
	edge = move_toward(edge, want, rate * dt)

	# Steering. Below CARVE_END the board rides its sidecut. Above it the nose is
	# forced round faster than the snow can turn the rider, and the board slips.
	var right := fwd.cross(n)
	var v_f := vel.dot(fwd)
	var v_s := vel.dot(right)
	var v := vel.length()
	slip = atan2(v_s, absf(v_f)) if v > 0.5 else 0.0
	var e := absf(edge)
	var carve := minf(e / RiderTuning.CARVE_END, 1.0)
	var dig := maxf((e - RiderTuning.CARVE_END) / (1.0 - RiderTuning.CARVE_END), 0.0)
	var turn := tune.carve_acc * carve / (v + tune.carve_v0) + tune.dig_rate * dig
	turn *= tune.stat_turn * lerpf(1.0, tune.low_turn, low) * signf(edge)
	# On ice a slipping board keeps sliding; elsewhere it swings back into line.
	turn += tune.align * (1.0 - 0.5 * ice) * slip
	# An idle board drifts to the fall line: gently at speed, firmly when stalled.
	var g_tan := Vector3.DOWN * tune.gravity
	g_tan -= n * g_tan.dot(n)
	if g_tan.length_squared() > 0.05:
		var pull := lerpf(1.8, 0.10, clampf(v / 9.0, 0.0, 1.0)) * (1.0 - e)
		turn += g_tan.normalized().dot(right) * pull
	fwd = fwd.rotated(n, -turn * dt)
	right = fwd.cross(n)
	v_f = vel.dot(fwd)
	v_s = vel.dot(right)

	# Forces.
	var g_n := tune.gravity * n.y
	var mu := lerpf(lerpf(tune.glide_packed, tune.glide_ice, ice), tune.glide_powder, powder)
	var grip := lerpf(lerpf(tune.grip_packed, tune.grip_ice, ice), tune.grip_powder, powder)
	grip *= 1.0 - 0.35 * unsteady
	var side := grip * _tanh(v_s / tune.slip_ref)
	var acc := g_tan - right * side
	if v > 0.05:
		var along := vel / v
		var drag := lerpf(tune.drag_stand, tune.drag_low, low) / tune.stat_speed * v * v
		drag += mu * g_n
		drag += powder * (tune.powder_drag + tune.powder_drag_v * v) * (1.0 + 0.6 * e)
		drag += tune.brake_acc * braking * grip / tune.grip_packed
		acc -= along * minf(drag, v / dt)
	# A little skating push so nobody is ever stranded on a flat.
	if v < 5.0 and not c.brake:
		acc += fwd * 2.6 * (1.0 - v / 5.0)

	vel += acc * dt
	var thrown := absf(side * v_s) / 60.0 + braking * v / 22.0
	thrown += powder * v / 60.0 * (1.0 + 2.0 * e) + carve * v / 170.0
	spray = lerpf(spray, clampf(thrown * (1.0 - 0.55 * ice), 0.0, 1.0), minf(dt * 14.0, 1.0))

	# Rolled backwards: the other end of the board is now the nose.
	if v_f < -0.8:
		fwd = -fwd
		stance = -stance
		edge = -edge

	_follow(dt, g_n)


## Move, then decide between staying on the snow and leaving it.
func _follow(dt: float, g_n: float) -> void:
	var before := pos
	pos += vel * dt
	field.sample(pos.x, pos.z, _probe)
	var rise := _probe.height - pos.y
	if rise > 0.75:
		# The upright back of a ramp, or similar. Treat it as a wall.
		pos = before
		_hit_wall(-Vector3(vel.x, 0, vel.z).normalized())
		return
	var n := _probe.normal
	var v_n := vel.dot(n)
	# The surface fell away faster than gravity and the knees could follow.
	if v_n > (g_n + tune.stick) * dt + 0.002 or rise < -0.3:
		_take_off()
		return
	pos.y = _probe.height
	var before_speed := vel.length()
	vel -= n * v_n
	if v_n > -2.5 and vel.length_squared() > 0.01:
		vel *= before_speed / vel.length()  # smooth ground redirects, it does not brake
	elif v_n < -tune.crash_impact:
		_crash(-v_n, Fall.TAIL)
		return
	var g_load := clampf(1.0 - v_n / (dt * maxf(g_n, 1.0)), 0.0, 5.0)
	load = lerpf(load, g_load, minf(dt * 12.0, 1.0))
	up = n


func _jump(n: Vector3) -> void:
	var power := lerpf(tune.jump_min, tune.jump_max, charge) * tune.stat_jump
	vel += (n * 0.6 + Vector3.UP * 0.4).normalized() * power
	jumped.emit(charge)
	charge = 0.0
	_take_off()
	_jumped = true


func _take_off() -> void:
	state = State.AIR
	air_time = 0.0
	spin_rate = 0.0
	land_time = -1.0
	_kick = -1.0
	_jumped = false
	var wound := wind
	_reset_trick()
	wind = wound
	spin_rate = wound * 3.4
	took_off_switch = stance < 0
	_leave_pipe()


## Real pipe walls end upright. This one leans, so send the rider up rather
## than out over the deck, and down again onto the same wall.
func _leave_pipe() -> void:
	var pipe := field.course.pipe
	if pipe.w == 0.0 or progress.x < pipe.x + 10.0 or progress.x > pipe.y - 10.0:
		return
	if absf(progress.y) < pipe.z * 0.72 or absf(progress.y) > pipe.z + 1.5:
		return
	var t := field.course.tangent_at(progress.x)
	var out := Vector3(-t.y, 0, t.x) * signf(progress.y)
	var going := vel.dot(out)
	if going > 0.8:
		vel += out * (-0.7 - going) + Vector3.UP * going * 0.25
		vel.y = minf(vel.y, tune.pipe_pop * tune.stat_jump)


func _reset_trick() -> void:
	wind = 0.0
	spin_total = 0.0
	grab = ""
	grab_reach = 0.0
	grabs_held = {}
	took_off_switch = false
	_spun = false


# --- In the air -------------------------------------------------------------

func _air(c: RiderControls, dt: float) -> void:
	air_time += dt
	if _was_charging and not c.charge:
		_was_charging = false
		if not _jumped and air_time <= tune.late_pop:
			_jump(up)
			air_time = tune.late_pop
		charge = 0.0
	low = move_toward(low, 1.0 if (c.charge or c.tuck) else 0.35, dt * 5.0)
	braking = move_toward(braking, 0.0, dt * 6.0)
	edge = move_toward(edge, 0.0, dt * 3.0)
	spray = move_toward(spray, 0.0, dt * 6.0)
	load = move_toward(load, 0.0, dt * 6.0)

	vel.y -= tune.gravity * dt
	vel -= vel * vel.length() * 0.0009 * dt

	if _tick % 6 == 0 or land_time < 0.0:
		_predict()
	if _kick < 0.0:
		# A lip that throws the board up also starts it rotating backwards.
		# Leaning forward cancels it; ignoring it means landing on the tail.
		_kick = maxf((land_normal - up).dot(fwd), 0.0) * tune.air_kick
		_kick_axis = fwd.cross(up).normalized()
	_reach(c, dt)
	var free := 1.0 - grab_reach   # A hand on the board cannot help with balance.

	# Turn and pitch are the rider's job. Self-levelling only gets part way.
	var wound := maxf(wind * signf(c.steer), 0.0)
	var spin := c.steer * (tune.air_yaw + tune.air_yaw_wound * wound) * tune.stat_turn
	_spun = _spun or (c.spin and absf(c.steer) > 0.3)
	if not c.spin:
		# Plain steering only angles the board. Spinning has to be asked for,
		# otherwise every hop out of a turn would end sideways.
		var going := _on_plane(vel, up)
		if going.dot(fwd) < 0.0:
			going = -going
		var off := fwd.signed_angle_to(going, up)
		var most := tune.air_spot if _spun else tune.air_straighten
		spin = clampf((c.steer * tune.air_steer - off) * 5.0, -most, most)
	spin_rate = move_toward(spin_rate, spin, (tune.air_yaw_acc if c.spin else tune.air_yaw_stop) * dt)
	spin_total += spin_rate * dt
	fwd = fwd.rotated(up, -spin_rate * dt)
	# Leaning is towards or away from the direction of flight, wherever the
	# board happens to be pointing.
	var right := _on_plane(vel, up).cross(up).normalized()
	var lean := c.lean if grab == "" else 0.0  # the stick is choosing the grab
	if absf(lean) > 0.05:
		var tilt := -lean * tune.air_pitch * dt
		up = up.rotated(right, tilt)
		fwd = fwd.rotated(right, tilt)
	if _kick > 0.0:
		up = up.rotated(_kick_axis, _kick * dt)
		fwd = fwd.rotated(_kick_axis, _kick * dt)
		_kick *= 1.0 - minf(dt * (1.0 + 4.0 * absf(lean)), 1.0)
	var axis := up.cross(land_normal)
	if axis.length_squared() > 1e-6:
		var full := up.angle_to(land_normal)
		var help := tune.air_assist * tune.stat_balance * (1.0 - 0.8 * absf(lean)) * (0.4 + 0.6 * free)
		var angle := minf(full, full * help * dt)
		up = up.rotated(axis.normalized(), angle).normalized()
		fwd = fwd.rotated(axis.normalized(), angle)
	fwd = _on_plane(fwd, up)
	# There is no roll control, so a sideways tilt levels itself out, except in
	# mid-spin, where it would quietly cancel a mistake in pitch.
	var settle := 6.0 * (1.0 - clampf(absf(spin_rate) / 3.0, 0.0, 1.0))
	var level := _on_plane(land_normal, fwd)
	if up.dot(level) > -0.9:
		up = up.slerp(level, minf(dt * settle, 1.0)).normalized()
	fwd = _on_plane(fwd, up)

	pos += vel * dt
	field.sample(pos.x, pos.z, _probe)
	if pos.y <= _probe.height:
		if _probe.height - pos.y > 1.2 + maxf(-vel.y, 0.0) * dt * 2.0:
			pos -= vel * dt
			_hit_wall(-Vector3(vel.x, 0, vel.z).normalized())
			return
		_land()


## Hand to board and back. The stick picks the grab as the button goes down;
## changing grab means letting go first.
func _reach(c: RiderControls, dt: float) -> void:
	if c.grab and grab == "" and air_time > 0.05:
		grab = Grabs.pick(c.grab, c.lean)
	if grab == "":
		return
	var g: Dictionary = Grabs.LIST[grab]
	if c.grab == g.hand:
		grab_reach = minf(grab_reach + dt / (g.reach / tune.stat_balance), 1.0)
		if grab_reach >= 1.0:
			grabs_held[grab] = grabs_held.get(grab, 0.0) + dt
	else:
		grab_reach -= dt / 0.18
		if grab_reach <= 0.0:
			grab_reach = 0.0
			grab = ""


## March the flight path to find when and on what slope the board comes down.
func _predict() -> void:
	var p := pos
	var v := vel
	const STEP_T := 0.08
	for i in 60:
		v.y -= tune.gravity * STEP_T
		p += v * STEP_T
		field.sample(p.x, p.z, _probe)
		if p.y <= _probe.height:
			land_time = (i + 1) * STEP_T
			land_normal = _probe.normal
			return
	land_time = 99.0


func _land() -> void:
	var n := _probe.normal
	pos.y = _probe.height
	var impact := maxf(-vel.dot(n), 0.0)
	var along := vel + n * impact
	var tilt := rad_to_deg(up.angle_to(n))
	var flat := _on_plane(fwd, n)
	var yaw := 0.0
	if along.length() > 3.0:
		yaw = rad_to_deg(flat.angle_to(along))
	var backwards := yaw > 90.0
	if backwards:
		yaw = 180.0 - yaw

	var give := tune.stat_balance * (1.0 - tune.damage_cost * damage)
	# Board angle is the skill. A harder impact makes the same mistake cost more,
	# and only a truly huge drop hurts when the angle is right.
	var mistake := maxf(tilt / tune.crash_tilt_deg, yaw / tune.crash_yaw_deg)
	mistake *= 0.75 + 0.5 * impact / tune.heavy_impact
	mistake += maxf(absf(spin_rate) - tune.air_spot, 0.0) * tune.spin_cost + grab_reach * tune.grab_cost
	var severity := maxf(mistake, impact / tune.crash_impact) / give
	land_severity = severity
	land_tilt = tilt
	land_yaw = yaw
	land_impact = impact
	airtime_last = air_time
	state = State.GROUND
	spin_rate = 0.0
	land_time = -1.0
	charge = 0.0
	load = 1.0 + impact * 0.35
	if severity >= 1.0 and safe_time <= 0.0:
		vel = along
		var kind := Fall.TAIL
		if yaw / tune.crash_yaw_deg > tilt / tune.crash_tilt_deg:
			kind = Fall.EDGE
		elif up.dot(along) > 0.0:
			kind = Fall.NOSE
		_crash(impact, kind)
		return
	fwd = flat
	up = n
	if backwards:
		fwd = -fwd
		stance = -stance
	vel = along
	# Tiny skips over bumps are riding, not landings.
	if air_time < 0.28 and severity < 0.7:
		landed.emit(Landing.NONE, impact)
	elif severity < tune.clean:
		landed.emit(Landing.CLEAN, impact)
	else:
		var bad := inverse_lerp(tune.clean, 1.0, minf(severity, 1.0))
		vel *= lerpf(0.93, 0.70, bad)
		wobble = lerpf(0.45, 1.25, bad)
		damage = minf(damage + lerpf(0.05, 0.16, bad), 1.0)
		landed.emit(Landing.SKETCHY, impact)
	spray = clampf(impact / 9.0, 0.2, 1.0)


# --- Going wrong ------------------------------------------------------------

func _crash(impact: float, kind := Fall.WALL) -> void:
	state = State.CRASH
	fall = kind
	_taps = 0
	grab = ""
	grab_reach = 0.0
	wind = 0.0
	crash_time = 0.0
	wobble = 0.0
	charge = 0.0
	edge = 0.0
	braking = 0.0
	_was_charging = false
	damage = minf(damage + 0.24, 1.0)
	knocked_out = damage >= 0.999
	vel *= 0.8
	vel.y += minf(impact * 0.15, 2.5)
	crashed.emit(impact)


func _tumble(c: RiderControls, dt: float) -> void:
	crash_time += dt
	if c.charge and not _was_charging:
		_taps += 1
	_was_charging = c.charge
	vel.y -= tune.gravity * dt
	pos += vel * dt
	field.sample(pos.x, pos.z, ground)
	var n := ground.normal
	spray = 0.0
	if pos.y <= ground.height:
		if ground.height - pos.y > 1.5:
			pos -= vel * dt
			vel = -vel * 0.2
			return
		pos.y = ground.height
		var v_n := vel.dot(n)
		if v_n < 0.0:
			vel -= n * v_n * (1.25 if v_n < -2.0 else 1.0)
		var v := vel.length()
		if v > 0.01:
			vel -= vel / v * minf(8.5 * dt, v)
		spray = clampf(v / 14.0, 0.0, 1.0)
		up = up.lerp(n, minf(dt * 5.0, 1.0)).normalized()
		# Tapping jump gets the rider up sooner. A knock-out takes its time.
		var rested := crash_time + 0.16 * mini(_taps, 6) - (1.9 if knocked_out else 0.0)
		if crash_time > 0.8 and ((rested > 1.3 and v < 6.0) or rested > 2.4):
			_stand_up(n)


func _stand_up(n: Vector3) -> void:
	state = State.GROUND
	safe_time = 1.2
	_was_charging = false
	charge = 0.0
	if knocked_out:
		knocked_out = false
		damage = 0.5
	up = n
	var t := field.course.tangent_at(progress.x)
	fwd = _on_plane(Vector3(t.x, 0, t.y), n)
	vel = fwd * maxf(vel.length() * 0.7, 3.5)
	load = 1.6


func _collide() -> void:
	var o := field.hit_obstacle(pos.x, pos.z, BODY_RADIUS)
	if o == Vector3.ZERO or pos.y - field.height(o.x, o.y) > 7.0:
		return
	var away := Vector3(pos.x - o.x, 0, pos.z - o.y)
	away = away.normalized() if away.length_squared() > 1e-6 else -fwd
	pos.x = o.x + away.x * (o.z + BODY_RADIUS + 0.02)
	pos.z = o.y + away.z * (o.z + BODY_RADIUS + 0.02)
	if state == State.GROUND:
		field.sample(pos.x, pos.z, _probe)
		pos.y = _probe.height
	_hit_wall(away)


## Log fences are a line in course space. Stop the rider leaving the
## piste through one, unless they are above it. Anyone who ends up behind one is
## let back in: a fence must never be a trap.
func _fence(was: Vector2) -> void:
	var side := signf(progress.y)
	var line := absf(field.course.fence_at(progress.x, side))
	if line == 0.0 or was.y * side < 0.0 or absf(was.y) > line:
		return
	var now := absf(progress.y)
	if now > line - BODY_RADIUS:
		if pos.y - field.height(pos.x, pos.z) > 1.25:
			return
		var t := field.course.tangent_at(progress.x)
		var away := Vector3(-t.y, 0, t.x) * -side
		var xz := field.course.to_world_xz(progress.x, (line - BODY_RADIUS) * side)
		pos.x = xz.x
		pos.z = xz.y
		if state != State.AIR:
			field.sample(pos.x, pos.z, _probe)
			pos.y = _probe.height
		_update_progress()
		_rub = 0.4
		_rub_away = away
		if vel.dot(away) < -0.6:
			_hit_wall(away)


## A slow rider pressed against something turns to slide past it down the hill,
## rather than leaning on it for ever.
func _turn_away(dt: float) -> void:
	_rub = maxf(_rub - dt, 0.0)
	if _rub == 0.0 or state != State.GROUND or vel.length() > 9.0:
		return
	var t := field.course.tangent_at(progress.x)
	var along := Vector3(-_rub_away.z, 0, _rub_away.x)
	var down := along.dot(Vector3(t.x, 0, t.y))
	# Dead square on: go round on the side nearer the piste.
	if absf(down) < 0.12:
		down = along.dot(Vector3(t.y, 0, -t.x)) * signf(progress.y)
	var way := _on_plane(along * (1.0 if down >= 0.0 else -1.0) + _rub_away * 0.3, up)
	var off := fwd.signed_angle_to(way, up)
	fwd = fwd.rotated(up, clampf(off, -5.0 * dt, 5.0 * dt))
	vel += way * 5.0 * dt


func _hit_wall(away: Vector3) -> void:
	_rub = 0.4
	_rub_away = Vector3(away.x, 0, away.z).normalized()
	var into := -vel.dot(away)
	if into <= 0.0:
		return
	vel += away * into * 1.25
	if state == State.CRASH:
		return
	if into > 8.0 * tune.stat_balance and safe_time <= 0.0:
		vel *= 0.45
		_crash(into)
	else:
		wobble = maxf(wobble, 0.5)
		damage = minf(damage + into * 0.008, 1.0)
		bumped.emit(into)


## Contact with another rider. `leaning` is true for whoever went into it harder.
func knock(closing: float, leaning: bool) -> void:
	if closing < 0.6:
		return
	bumped.emit(closing)
	damage = minf(damage + closing * 0.010, 1.0)
	var limit := (11.0 if leaning else 6.0) * tune.stat_balance
	if closing > limit and safe_time <= 0.0:
		_crash(closing)
	else:
		wobble = maxf(wobble, clampf(closing * (0.06 if leaning else 0.14), 0.15, 0.9))


# --- Helpers ----------------------------------------------------------------

func _update_progress() -> void:
	var p := Vector2(pos.x, pos.z)
	_index = field.course.nearest_index(p, _index)
	progress = field.course.to_course(p, _index)


static func _on_plane(v: Vector3, n: Vector3) -> Vector3:
	var flat := v - n * v.dot(n)
	if flat.length_squared() < 1e-8:
		flat = n.cross(Vector3.RIGHT)
	return flat.normalized()


static func _tanh(x: float) -> float:
	return tanh(x)
