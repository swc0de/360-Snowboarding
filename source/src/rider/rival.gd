class_name Rival
extends Pilot
## A racing opponent. Uses the same controls and physics as the player: when it
## is quicker it is because it stays low and tidy, when it is slower it has
## stood up, swung wide or made a mistake.

enum Slip { NONE, WIDE, SKID, FLINCH, LEAN }

var who: Dictionary
var others: Array[RiderPhysics] = []
var chase: RiderPhysics          ## The player. Rivals ease off or push a little to stay in touch.
var effort := 0.7                ## 0 to 1 this moment.
var slip := Slip.NONE
var slips := 0                   ## Mistakes made this run.
var waits := true                ## Eases off or pushes on to stay near the player.
var push := 0.0                  ## Extra effort for the day, on top of the usual pace.
var seed_value := 0              ## Habits for the day come from this.
var showing := false             ## Out for points: goes from ramp to ramp and tricks off each.

var _rng := RandomNumberGenerator.new()
var _home := 0.0                 # Favourite distance from the centreline.
var _phase := 0.0
var _dodge := 0.0
var _slip_time := 0.0
var _slip_side := 1.0
var _next_slip := 5.0
var _was_air := false
var _picked := false
var _form := 0.0                 # Good or bad day.
var _limit := 7.0


func _init(profile: Dictionary, dice: int) -> void:
	who = profile
	seed_value = dice
	_rng.seed = dice
	_home = _rng.randf_range(-4.5, 4.5)
	_phase = _rng.randf() * TAU
	_form = _rng.randf_range(-0.20, 0.16)
	shortcuts = _rng.randf() < who.gamble
	_next_slip = _rng.randf_range(4.0, 14.0)


## Call about 30 times a second.
func think(r: RiderPhysics, c: RiderControls, dt: float) -> void:
	var course := r.field.course
	var gap := (chase.progress.x - r.progress.x) if chase else 0.0
	# Close enough to race: within reason, wait for a slow player and chase a fast one.
	var tow := clampf(gap / 60.0, 0.0, 1.0) * 0.36 + clampf(gap / 45.0, -1.0, 0.0) * 0.56
	effort = clampf(who.pace + _form + push + (tow if waits else 0.0), 0.10, 0.96)
	_limit = maxf(CourseDef.key_at(course.width_keys, r.progress.x + r.speed) * 0.5, 3.0)
	_watch_traffic(r, dt)
	_pick_trick(r)
	drive(r, c)
	if r.state == RiderPhysics.State.GROUND:
		var pace := lerpf(19.0, 41.0, effort)
		c.tuck = c.tuck and r.speed < pace
		if r.speed > pace * 1.12:
			c.brake = true
		if showing:
			_load_up(r, c)
	elif r.state == RiderPhysics.State.CRASH:
		# Taps jump to get up, some quicker than others.
		c.charge = fmod(r.crash_time, 0.5) < 0.12 and r.crash_time > 0.9 - 0.6 * effort
	_slip_up(r, c, dt)


func line_at(r: RiderPhysics, s: float) -> float:
	if path.size():      # through the gates, giving way no more than a gate allows
		return super(r, s) + clampf(_dodge, -1.2, 1.2)
	if shortcuts:
		for t in r.field.course.trails:
			if s > t.from_s() and s < t.to_s():
				return t.centre_at(s)
	# Long carves on the open slope, straightening out in bends, and a line that
	# leans to the inside of what is coming.
	var bend := r.field.course.curvature_at(s)
	var swing: float = who.carve * (1.0 - smoothstep(0.002, 0.007, absf(bend))) * (1.15 - 0.6 * effort)
	var u := _home + sin(s * TAU / 105.0 + _phase) * swing + clampf(bend * 900.0, -5.0, 5.0)
	u = clampf(u, -_limit, _limit)
	var next := _next_ramp(r) if showing else null
	if next:
		# Lined up well before the foot, and straight until the lip.
		u = lerpf(u, next.offset_u, smoothstep(70.0, 30.0, next.center_s - s))
		return u + _dodge * smoothstep(5.0, 40.0, next.center_s - r.progress.x)
	return u + _dodge


## The ramp this rider means to take. Where several stand side by side, each has a favourite.
func _next_ramp(r: RiderPhysics) -> Ramp:
	var first: Ramp
	var taste := 9.0
	for ramp in r.field.course.ramps:
		if ramp.center_s + ramp.length < r.progress.x or first and ramp.center_s > first.center_s + 8.0:
			continue
		var t := absf(ramp.offset_u - _home * 1.6)
		if first == null or ramp.center_s < first.center_s - 8.0 or t < taste:
			first = ramp
			taste = t
	return first


## Crouches on the way up a ramp and springs off the end of it.
func _load_up(r: RiderPhysics, c: RiderControls) -> void:
	var ramp := _next_ramp(r)
	if ramp == null or absf(r.progress.y - ramp.offset_u) > ramp.half_width:
		return
	var left := ramp.center_s + ramp.length - r.progress.x
	c.charge = left < r.speed * 0.8 and left > r.speed * 0.05 + 0.3


## Go round whoever is just ahead rather than through them.
func _watch_traffic(r: RiderPhysics, dt: float) -> void:
	var want := 0.0
	for o in others:
		var ahead := o.progress.x - r.progress.x
		var side := o.progress.y - r.progress.y
		if ahead > 0.3 and ahead < 5.0 + r.speed * 0.5 and absf(side) < 2.2 and r.speed > o.speed - 1.0:
			var way := -signf(side) if absf(side) > 0.15 else (1.0 if o.progress.y < 0.0 else -1.0)
			# Not off the edge of the piste.
			if absf(r.progress.y + way * 3.0) > _limit + 3.5:
				way = -way
			want = way * 3.2
	_dodge = move_toward(_dodge, want, dt * 7.0)


func _pick_trick(r: RiderPhysics) -> void:
	var air := r.state == RiderPhysics.State.AIR
	if air and not _was_air:
		trick_spin = 0
		trick_grab = ""
	if showing:
		if air and not _was_air:
			_picked = false
		if air and not _picked and r.air_time > 0.05 and r.land_time > 0.0:
			_picked = true
			_plan_trick(r.land_time)
		_was_air = air
		return
	if air and trick_grab == "" and trick_spin == 0 and r.air_time > 0.05 and r.air_time < 0.12 and _rng.randf() < who.show * 0.4:
		if r.land_time > 1.7:
			trick_spin = 360 if _rng.randf() < 0.5 else -360
		elif r.land_time > 1.05:
			trick_spin = 180 if _rng.randf() < 0.5 else -180
		if r.land_time > 1.1:
			trick_grab = Grabs.LIST.keys()[_rng.randi_range(0, Grabs.LIST.size() - 1)]
	_was_air = air


## As much as there is time for, or a little less: the bold go for more.
func _plan_trick(time: float) -> void:
	var most := 0
	for t: float in [0.95, 1.5, 2.1, 2.7]:
		most += 1 if time > t else 0
	if most > 0 and _rng.randf() > 0.35 + who.show * 0.6:
		most -= 1
	trick_spin = most * 180 * (1 if _rng.randf() < 0.5 else -1)
	if time > 1.0 and _rng.randf() < 0.55 + who.show * 0.4:
		trick_grab = Grabs.LIST.keys()[_rng.randi_range(0, Grabs.LIST.size() - 1)]


## People get it wrong, more often with someone on their shoulder.
func _slip_up(r: RiderPhysics, c: RiderControls, dt: float) -> void:
	var pressed := chase != null and absf(chase.progress.x - r.progress.x) < 9.0
	if slip == Slip.NONE:
		if r.state != RiderPhysics.State.CRASH:
			_next_slip -= dt * (1.0 + (1.0 - who.nerve) * 1.4 if pressed else 1.0)
		# Nerves show most in the air.
		var due := 2.5 if r.state == RiderPhysics.State.AIR and r.land_time > 0.6 else 0.0
		if _next_slip > due or r.speed < 9.0:
			return
		_next_slip = maxf(_rng.randfn(60.0 / who.slips, 4.0), 3.0)
		slips += 1
		_slip_side = 1.0 if _rng.randf() < 0.5 else -1.0
		if r.state == RiderPhysics.State.AIR:
			slip = Slip.LEAN
			# Often only a wobble; sometimes the landing is gone.
			_slip_time = 1.2 if _rng.randf() > 0.25 + who.nerve * 0.4 else 0.3
		else:
			slip = [Slip.WIDE, Slip.SKID, Slip.FLINCH][_rng.randi_range(0, 2)]
			_slip_time = _rng.randf_range(0.5, 1.1)
		return
	_slip_time -= dt
	match slip:
		Slip.WIDE:      # turns too late
			c.steer *= 0.1
			c.tuck = false
		Slip.SKID:      # digs in far too hard
			c.steer = signf(c.steer) if absf(c.steer) > 0.1 else _slip_side
			c.tuck = false
		Slip.FLINCH:    # grabs the brakes
			c.brake = true
			c.tuck = false
		Slip.LEAN:      # loses the landing
			c.lean = _slip_side
			c.grab = 0
	if _slip_time <= 0.0 or (slip == Slip.LEAN and r.state != RiderPhysics.State.AIR):
		slip = Slip.NONE
