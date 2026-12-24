class_name TrickAttack
extends GameMode
## A fixed time to score as much as possible. Reach the bottom early and it is
## straight back to the top. The rivals are at it too, and the most points wins.

const LIMIT := 90.0

var scores: Array[TrickScore] = []     ## One for each rider, in the order of the race.


func setup() -> void:
	again = "AGAIN"
	splits = false
	var race: Race = game.race
	for i in race.entries.size():
		scores.append(game.seats[i].score if i < race.humans else TrickScore.new(race.entries[i].rider))
	race.rank = func(e: Race.Entry) -> float: return -points(e)
	race.level = 0.5


func points(e: Race.Entry) -> int:
	return scores[game.race.entries.find(e)].total


func reset() -> void:
	super()
	for s in scores:
		s.reset()
	for e in rivals():
		brief(e.rival)
	game.seats[0].hud.best_text = "BEST  %d" % int(game.seats[0].hud.best) if game.seats[0].hud.best > 0.0 else ""


## Tells a rival what this is about: jumps, not the clock.
static func brief(r: Rival) -> void:
	r.showing = true
	r.shortcuts = false
	r.waits = false
	r.push = 0.12


func left() -> float:
	return LIMIT - game.race.clock


func time_for(_seat: Seat) -> float:
	return maxf(left(), 0.0)


func result_of(e: Race.Entry) -> String:
	return str(points(e))


func step(dt: float) -> void:
	var seat: Seat = game.seats[0]
	for n: int in [3, 2, 1]:
		if left() <= n and left() + dt > n:
			seat.audio.play("count", 0.6)
	# A trick already in the air still counts.
	if left() <= 0.0 and not seat.done and seat.rider.state != RiderPhysics.State.AIR:
		_end(seat)


## Rivals stop on the same terms, even when the player is already home.
func draw(_dt: float) -> void:
	if left() > 0.0:
		return
	for e in rivals():
		if e.time == 0.0 and e.rider.state != RiderPhysics.State.AIR:
			e.time = game.race.clock


func crossed(seat: Seat) -> void:
	game.race.send_up(seat.entry)
	seat.snap()
	seat.hud.shout("BACK TO THE TOP", Hud.ICE)


func rival_crossed(e: Race.Entry) -> void:
	if left() > 0.0:
		game.race.send_up(e)
		game.view_of(e).reset()


func _end(seat: Seat) -> void:
	var total := seat.score.total
	seat.entry.time = game.race.clock
	var fresh := not watched and Records.submit(key, Session.course, total, true)
	seat.hud.new_best = fresh
	if fresh:
		seat.hud.best = total
	seat.hud.headline = "%d POINTS" % total
	seat.hud.lines = [["NEW BEST SCORE!" if fresh else "BEST %d" % int(seat.hud.best), Hud.SUN]]
	if seat.score.best_name != "":
		seat.hud.lines.append(["BEST TRICK  %s  %d" % [seat.score.best_name, seat.score.best], Hud.PAPER])
	game.finish(seat)
