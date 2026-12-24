class_name TimeAttack
extends GameMode
## Alone on the hill with the ghost of the best run.

var ghost: Ghost


func setup() -> void:
	ghost = Ghost.new(game.field)
	game.stage.add_child(ghost)
	ghost.show_run(Records.load_ghost(Session.course))


func reset() -> void:
	super()
	ghost.restart()


func step(_dt: float) -> void:
	var seat: Seat = game.seats[0]
	if not seat.done:
		ghost.record(seat.rider)


func draw(dt: float) -> void:
	ghost.draw(game.race.clock, dt)


func split_time(n: int) -> float:
	var s: Array = ghost.run.get("splits", [])
	return s[n] if n < s.size() else 0.0


func crossed(seat: Seat) -> void:
	var old: float = ghost.run.get("time", 0.0)
	if (old == 0.0 or seat.entry.time < old) and not watched:
		var best := ghost.pack(seat.entry.time, seat.entry.splits, Session.riders[0], Session.boards[0])
		Records.save_ghost(Session.course, best)
		ghost.show_run(best)
	super(seat)
	if old > 0.0:
		var gap := seat.entry.time - old
		seat.hud.lines.insert(1, ["%s%.2f AGAINST THE GHOST" % ["+" if gap >= 0.0 else "-", absf(gap)], Hud.ICE if gap < 0.0 else Hud.RED])
