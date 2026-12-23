class_name GameMode
extends RefCounted
## The rules of a run. This base class is a plain first-to-the-line run, which
## is all that Race and Versus need. The game calls these hooks; a mode answers
## by changing what the HUD shows and by ending the run.

var game: Node              ## src/core/main.gd
var key := "race"
var watched := false        ## A demo is riding: do not touch the records.


static func make(mode: Session.Mode) -> GameMode:
	var m: GameMode
	match mode:
		Session.Mode.TIME: m = TimeAttack.new()
		Session.Mode.TRICKS: m = TrickAttack.new()
		Session.Mode.GATES: m = GateChallenge.new()
		Session.Mode.TRAINING: m = Training.new()
		_: m = GameMode.new()
	m.key = Session.MODES[mode].key
	return m


## Once, when the hill is ready.
func setup() -> void:
	pass


## Every time the riders are lined up.
func reset() -> void:
	for seat: Seat in game.seats:
		seat.hud.best = Records.best(key, Session.course)


## Every physics step while riding.
func step(_dt: float) -> void:
	pass


## Every drawn frame.
func draw(_dt: float) -> void:
	pass


## Seconds for the TIME row.
func time_for(seat: Seat) -> float:
	return seat.entry.time if seat.entry.time > 0.0 else game.race.clock


## The seat went over the finish line.
func crossed(seat: Seat) -> void:
	var fresh := not watched and Records.submit(key, Session.course, seat.entry.time)
	if fresh:
		seat.hud.best = seat.entry.time
	seat.hud.new_best = fresh
	seat.hud.headline = Hud.clock(seat.entry.time)
	seat.hud.lines = [["NEW BEST TIME!" if fresh else "BEST " + Hud.clock(seat.hud.best), Hud.SUN], [_trick_line(seat), Hud.PAPER]]
	game.finish(seat)


## The seat passed split flags `n`. Return the time to compare with, or 0.
func split_time(_n: int) -> float:
	return 0.0


func skip() -> void:
	pass


static func _trick_line(seat: Seat) -> String:
	var line := "TRICKS %d" % seat.score.total
	if seat.score.best_name != "":
		line += "   BEST " + seat.score.best_name
	return line
