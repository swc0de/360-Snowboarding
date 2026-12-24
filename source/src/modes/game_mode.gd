class_name GameMode
extends RefCounted
## The rules of a run. This base class is a plain first-to-the-line run, which
## is all that Race and Versus need. The game calls these hooks; a mode answers
## by changing what the HUD shows and by ending the run.

var game: Node              ## src/core/main.gd
var key := "race"
var watched := false        ## A demo is riding: do not touch the records.
var again := "RACE AGAIN"   ## What the button does once it is over.
var restarts := true        ## Whether a run can be started over.
var splits := true          ## Whether the gap at the split flags means anything.


static func make(mode: Session.Mode) -> GameMode:
	var m: GameMode
	match mode:
		Session.Mode.TIME: m = TimeAttack.new()
		Session.Mode.TRICKS: m = TrickAttack.new()
		Session.Mode.GATES: m = GateChallenge.new()
		Session.Mode.TRAINING: m = Training.new()
		Session.Mode.CHAMPIONSHIP: m = Championship.new()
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


## The window has changed shape.
func layout(_area: Rect2) -> void:
	pass


## The button was pressed after the results.
func next() -> void:
	game.restart()


## Back to the hut.
func leave() -> void:
	pass


## Every physics step while riding.
func step(_dt: float) -> void:
	pass


## Every drawn frame.
func draw(_dt: float) -> void:
	pass


## Seconds for the TIME row.
func time_for(seat: Seat) -> float:
	return seat.entry.time if seat.entry.time > 0.0 else game.race.clock


## Seconds added to a rider's time so far.
func handicap(_e: Race.Entry) -> float:
	return 0.0


## How a rider did, for the standings.
func result_of(e: Race.Entry) -> String:
	return Hud.clock(e.time + handicap(e)) if e.time > 0.0 else "RIDING"


## The riders nobody is playing.
func rivals() -> Array[Race.Entry]:
	return game.race.entries.slice(game.race.humans)


## A rival went over the finish line.
func rival_crossed(_e: Race.Entry) -> void:
	pass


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
