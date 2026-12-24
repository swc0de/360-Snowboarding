class_name Tour
extends RefCounted
## A championship: every race slope once, the same riders throughout, points for
## each place. Only the sums; src/modes/championship.gd rides it.

const POINTS: Array[int] = [10, 6, 3, 1]

class Line extends RefCounted:
	var label := ""
	var tag := Color.WHITE
	var human := false
	var got: Array[int] = []      ## Points, race by race.
	var total := 0
	var wins := 0
	var time := 0.0               ## All races added up. Settles a tie that wins do not.

var lines: Array[Line] = []       ## In the order the riders have in every Race.
var before := ""                  ## The slope that was picked for other modes.


## Races finished so far.
func ridden() -> int:
	return lines[0].got.size() if lines.size() else 0


func over() -> bool:
	return ridden() >= Courses.RACES.size()


## Where the next race is.
func course() -> String:
	return Courses.RACES[mini(ridden(), Courses.RACES.size() - 1)]


func enter(race: Race) -> void:
	if lines.size():
		return
	for i in race.entries.size():
		var l := Line.new()
		l.label = race.entries[i].label
		l.tag = race.entries[i].who.tag
		l.human = i < race.humans
		lines.append(l)


## Hands out the points as the race stands. Whoever is still on the hill gets
## the place they hold, and the time they were heading for.
func settle(race: Race) -> void:
	for i in race.entries.size():
		var e := race.entries[i]
		var place := race.place_of(e)
		var l := lines[i]
		l.got.append(POINTS[place - 1])
		l.total += POINTS[place - 1]
		l.wins += 1 if place == 1 else 0
		l.time += e.time if e.time > 0.0 else race.clock + (race.field.course.finish_s - e.rider.progress.x) / 15.0


## Best first: points, then races won, then the quicker over all of them.
func table() -> Array[Line]:
	var out := lines.duplicate()
	out.sort_custom(func(a: Line, b: Line) -> bool:
		if a.total != b.total:
			return a.total > b.total
		if a.wins != b.wins:
			return a.wins > b.wins
		return a.time < b.time)
	return out
