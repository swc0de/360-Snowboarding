class_name TrickAttack
extends GameMode
## A fixed time to score as much as possible. Reach the bottom early and it is
## straight back to the top.

const LIMIT := 90.0


func reset() -> void:
	super()
	game.seats[0].hud.best_text = "BEST  %d" % int(game.seats[0].hud.best) if game.seats[0].hud.best > 0.0 else ""


func time_for(_seat: Seat) -> float:
	return maxf(LIMIT - game.race.clock, 0.0)


func step(_dt: float) -> void:
	var seat: Seat = game.seats[0]
	var left: float = LIMIT - game.race.clock
	for n: int in [3, 2, 1]:
		if left <= n and left + _dt > n:
			seat.audio.play("count", 0.6)
	# A trick already in the air still counts.
	if left <= 0.0 and not seat.done and seat.rider.state != RiderPhysics.State.AIR:
		_end(seat)


func crossed(seat: Seat) -> void:
	game.race.send_up(seat.entry)
	seat.snap()
	seat.hud.shout("BACK TO THE TOP", Hud.ICE)


func _end(seat: Seat) -> void:
	var total := seat.score.total
	var fresh := not watched and Records.submit(key, Session.course, total, true)
	seat.hud.new_best = fresh
	if fresh:
		seat.hud.best = total
	seat.hud.headline = "%d POINTS" % total
	seat.hud.lines = [["NEW BEST SCORE!" if fresh else "BEST %d" % int(seat.hud.best), Hud.SUN]]
	if seat.score.best_name != "":
		seat.hud.lines.append(["BEST TRICK  %s  %d" % [seat.score.best_name, seat.score.best], Hud.PAPER])
	game.finish(seat)
