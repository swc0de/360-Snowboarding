class_name Training
extends GameMode
## One move at a time on the practice slope. Each lesson ends when the rider has
## really done it. The slope repeats for as long as it takes, and any lesson can
## be skipped, so nobody gets stuck.

## name, what to do with keys, what to do with a pad. Actions stand for their keys.
const LESSONS := [
	["CARVE", "HOLD {steer_left}, THEN HOLD {steer_right}. NO {dig}.", "LEAN THE STICK LEFT, THEN RIGHT"],
	["DIG IN", "HOLD {dig} WHILE YOU TURN", "HOLD {dig} WHILE YOU TURN"],
	["TUCK", "HOLD {tuck} UNTIL YOU PASS 75 KM/H", "HOLD {tuck} UNTIL YOU PASS 75 KM/H"],
	["BRAKE", "HOLD {brake} UNTIL YOU ARE UNDER 25 KM/H", "HOLD {brake} UNTIL YOU ARE UNDER 25 KM/H"],
	["JUMP", "HOLD {jump} TO LOAD UP, THEN LET GO", "HOLD {jump} TO LOAD UP, THEN LET GO"],
	["LAND IT", "TAKE A RAMP. HOLD {lean_forward} TO MATCH THE SLOPE", "TAKE A RAMP. PUSH UP TO MATCH THE SLOPE"],
	["SPIN", "JUMP, HOLD {dig} + {steer_right} FOR A HALF TURN", "JUMP, HOLD {dig} + STICK FOR A HALF TURN"],
	["GRAB", "HOLD {grab_front} OR {grab_rear} IN THE AIR, LET GO TO LAND", "HOLD {grab_front} OR {grab_rear} IN THE AIR, LET GO TO LAND"],
	["BIG SPIN", "WIND UP: {jump} + {dig} + {steer_right}. LAND A 360", "WIND UP: {jump} + {dig} + STICK. LAND A 360"],
]

var at := 0
var _left := 0.0
var _right := 0.0
var _held := 0.0
var _fast := false
var _pause := 0.0       # A moment to enjoy it before the next one.
var _done := false


func setup() -> void:
	var r: RiderPhysics = game.seats[0].rider
	r.jumped.connect(func(power: float) -> void:
		if at == 4 and power > 0.7:
			_pass())
	r.landed.connect(_landed)


func _landed(q: RiderPhysics.Landing, _impact: float) -> void:
	if q == RiderPhysics.Landing.NONE:
		return
	var r: RiderPhysics = game.seats[0].rider
	if at == 5 and q == RiderPhysics.Landing.CLEAN and r.airtime_last > 0.7:
		_pass()
	elif at == 6 and TrickScore.turns(r) >= 180:
		_pass()
	elif at == 7 and not TrickScore.grabs(r).is_empty():
		_pass()
	elif at == 8 and TrickScore.turns(r) >= 360:
		_pass()


func reset() -> void:
	super()
	_left = 0.0
	_right = 0.0
	_held = 0.0
	_fast = false
	_show()


func step(dt: float) -> void:
	var r: RiderPhysics = game.seats[0].rider
	if _pause > 0.0:
		_pause -= dt
		if _pause <= 0.0:
			at += 1
			_held = 0.0
			_fast = false
			_done = at >= LESSONS.size()
			_show()
		return
	if _done:
		return
	var riding := r.state == RiderPhysics.State.GROUND
	match at:
		0:
			if riding and absf(r.edge) > 0.25 and absf(r.edge) < 0.82:
				if r.edge < 0.0:
					_left += dt
				else:
					_right += dt
			if _left > 0.7 and _right > 0.7:
				_pass()
		1:
			_held = _held + dt if riding and absf(r.edge) > 0.93 else 0.0
			if _held > 0.35:
				_pass()
		2:
			if r.speed * 3.6 > 75.0 and r.low > 0.8:
				_pass()
		3:
			_fast = _fast or r.speed * 3.6 > 45.0
			if _fast and riding and r.speed * 3.6 < 25.0 and r.braking > 0.5:
				_pass()


func _pass() -> void:
	if _pause > 0.0 or _done:
		return
	_pause = 1.3
	var seat: Seat = game.seats[0]
	seat.audio.play("score", 0.6, 1.2)
	seat.hud.shout("GOT IT!", Hud.SUN, LESSONS[at][0])


func skip() -> void:
	if not _done and _pause <= 0.0:
		_pause = 0.01


func crossed(seat: Seat) -> void:
	game.race.send_up(seat.entry)
	seat.snap()
	_fast = false


## Writes in the keys the player really has.
static func _spell(text: String, pad: bool) -> String:
	var names := {}
	for action: String in Bindings.DEFAULTS:
		names[action] = Bindings.name_of(action, pad)
	return text.format(names)


func _show() -> void:
	var hud: Hud = game.seats[0].hud
	hud.best = 0.0
	if _done:
		hud.third = ["LESSON", "DONE"]
		hud.panel = ["YOU KNOW IT ALL", "RIDE AS LONG AS YOU LIKE", "RIDE AS LONG AS YOU LIKE", false]
	else:
		hud.third = ["LESSON", "%d/%d" % [at + 1, LESSONS.size()]]
		hud.panel = [LESSONS[at][0], _spell(LESSONS[at][1], false), _spell(LESSONS[at][2], true), true]
	hud.panel_age = 0.0
