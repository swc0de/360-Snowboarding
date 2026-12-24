class_name Race
extends RefCounted
## Everyone on the hill: grid, contact, order and finishing. No drawing in here,
## so tests can run whole races quickly. Human players come first in `entries`.

signal passed(human: Entry, other: Entry, ahead: bool)   ## A player went by someone, or was gone by.
signal split_taken(entry: Entry, index: int)
signal finished(entry: Entry)

const GRID := [1.5, -1.5, 4.5, -4.5]
const REACH := 0.95           ## Two riders touch when their middles are this close.
const THINK_EVERY := 4

class Entry extends RefCounted:
	var who: Dictionary
	var rider: RiderPhysics
	var rival: Rival           ## Null for a player.
	var label := ""            ## Name on screen.
	var controls := RiderControls.new()
	var wait := 0.0            ## Reaction time left at the start.
	var time := 0.0            ## Finish time, 0 while still riding.
	var splits: Array[float] = []
	var rescues := 0
	var touch := 0.0           ## Time until another bump counts.

var field: TerrainField
var entries: Array[Entry] = []
var order: Array[Entry] = []
var humans := 1
var clock := 0.0
var running := false
## Entry -> number, the lowest leading. For modes that are not simply first to the line.
var rank := Callable()
var level := 0.05             ## Within this of each other, two riders keep their order.
var _tick := 0


func _init(terrain: TerrainField, players: Array[Dictionary], against: Array[Dictionary] = []) -> void:
	field = terrain
	humans = players.size()
	for who: Dictionary in players + against:
		var e := Entry.new()
		e.who = who
		e.label = who.name if humans == 1 or entries.size() >= humans else "P%d" % (entries.size() + 1)
		e.rider = RiderPhysics.new(field, Roster.tuning(who))
		entries.append(e)
	order = entries.duplicate()


## Puts everyone on the start line. A different seed gives a different race.
func line_up(seed_value: int) -> void:
	clock = 0.0
	running = false
	_tick = 0
	for i in entries.size():
		var e := entries[i]
		e.rider.place(field.course.start_s, 0.0 if entries.size() == 1 else GRID[i % GRID.size()])
		e.rider.locked = true
		e.rider.damage = 0.0
		e.time = 0.0
		e.rescues = 0
		e.touch = 0.0
		e.splits.clear()
		e.controls.clear()
		if i >= humans:
			e.rival = Rival.new(e.who, hash([seed_value, i]))
			e.rival.chase = entries[i % humans].rider
			for o in entries:
				if o != e:
					e.rival.others.append(o.rider)
			e.wait = 0.05 + 0.40 * absf(sin(seed_value * 12.9 + i * 78.2))
	order = entries.duplicate()


func go() -> void:
	running = true
	for i in humans:
		_release(entries[i])


func _release(e: Entry) -> void:
	e.rider.locked = false
	e.rider.vel = e.rider.fwd * 4.0


## 1 for the leader.
func place_of(e: Entry) -> int:
	return order.find(e) + 1


func step(players: Array[RiderControls], dt: float) -> void:
	_tick += 1
	if running:
		clock += dt
	for i in entries.size():
		var e := entries[i]
		if i >= humans:
			_drive_rival(e, i, dt)
		e.rider.step(players[i] if i < humans else e.controls, dt)
		e.touch = maxf(e.touch - dt, 0.0)
	if not running:
		return
	for i in entries.size():
		for j in range(i + 1, entries.size()):
			_contact(entries[i], entries[j])
	for e in entries:
		_track(e)
	_sort()


func _drive_rival(e: Entry, i: int, dt: float) -> void:
	var r := e.rider
	if r.locked:
		if running:
			e.wait -= dt
			if e.wait <= 0.0:
				_release(e)
		return
	if e.time > 0.0:
		# Over the line: spread out and pull up.
		e.controls.clear()
		var aim := field.course.to_world_xz(r.progress.x + 14.0, (i - 2) * 6.0 + 3.0)
		var to := Vector3(aim.x - r.pos.x, 0, aim.y - r.pos.z)
		e.controls.steer = clampf(-Vector3(r.fwd.x, 0, r.fwd.z).signed_angle_to(to, Vector3.UP) * 2.0, -0.6, 0.6)
		e.controls.brake = clock - e.time > 0.4 + i * 0.35
		if r.progress.x > field.course.length - 20.0:
			r.vel = Vector3.ZERO
	elif (_tick + i) % THINK_EVERY == 0:
		e.rival.think(r, e.controls, dt * THINK_EVERY)
	if lost(r):
		put_back(e)


## Off the mountain, or getting nowhere.
func lost(r: RiderPhysics) -> bool:
	return absf(r.progress.y) > field.course.band - 16.0 or r.stalled > 6.0 or r.wedged > 2.5


## Up to the start again without stopping the clock, for modes that go round.
func send_up(e: Entry) -> void:
	e.time = 0.0
	e.splits.clear()
	e.rider.place(field.course.start_s, _lane(e, field.course.start_s), 6.0)


## Back to the piste, rolling.
func put_back(e: Entry) -> void:
	e.rescues += 1
	var s := e.rider.progress.x
	e.rider.place(s, _lane(e, s), 8.0)


## The clearest of three lanes, the middle one if it will do.
func _lane(e: Entry, s: float) -> float:
	var best := 0.0
	var room := -1.0
	for u: float in [0.0, -3.0, 3.0]:
		var clear := 99.0
		for o in entries:
			if o != e:
				clear = minf(clear, Vector2(o.rider.progress.x - s, o.rider.progress.y - u).length())
		if clear > room + 1.0:
			room = clear
			best = u
	return best


## Shoulder to shoulder. The one leaning in keeps their feet more easily than
## the one being leaned on; a hard hit from the side puts them down.
func _contact(a: Entry, b: Entry) -> void:
	var p := a.rider
	var q := b.rider
	var d := q.pos - p.pos
	if absf(d.x) > REACH or absf(d.z) > REACH or absf(d.y) > 1.3:
		return
	if p.locked or q.locked or p.state == RiderPhysics.State.CRASH or q.state == RiderPhysics.State.CRASH:
		return
	d.y = 0.0
	var gap := d.length()
	if gap >= REACH:
		return
	var n := d / gap if gap > 0.01 else p.fwd.cross(Vector3.UP).normalized()
	var ma := p.tune.stat_balance
	var mb := q.tune.stat_balance
	var share := mb / (ma + mb)
	p.pos -= n * (REACH - gap) * share
	q.pos += n * (REACH - gap) * (1.0 - share)
	var from_a := p.vel.dot(n)
	var from_b := -q.vel.dot(n)
	var closing := from_a + from_b
	if closing <= 0.0:
		return
	p.vel -= n * closing * 1.5 * share
	q.vel += n * closing * 1.5 * (1.0 - share)
	if a.touch > 0.0 and b.touch > 0.0:
		return
	a.touch = 0.3
	b.touch = 0.3
	p.knock(closing, from_a > from_b)
	q.knock(closing, from_b >= from_a)


func _track(e: Entry) -> void:
	var n := e.splits.size()
	if n < field.course.splits.size() and e.rider.progress.x >= field.course.splits[n]:
		e.splits.append(clock)
		split_taken.emit(e, n)
	if e.time == 0.0 and e.rider.progress.x >= field.course.finish_s:
		e.time = clock
		finished.emit(e)


## Finishers by time, then everyone else by distance. A place only changes hands
## once someone is half a metre clear, so two riders level do not flicker.
func _sort() -> void:
	for i in range(order.size() - 1, 0, -1):
		var front := order[i - 1]
		var back := order[i]
		var swap := false
		if rank.is_valid():
			swap = rank.call(back) < rank.call(front) - level
		elif back.time > 0.0:
			swap = front.time == 0.0 or back.time < front.time
		elif front.time == 0.0:
			swap = back.rider.progress.x > front.rider.progress.x + 0.5
		if swap:
			order[i - 1] = back
			order[i] = front
			if clock > 2.0:
				if entries.find(front) < humans and front.time == 0.0:
					passed.emit(front, back, false)
				if entries.find(back) < humans and back.time == 0.0:
					passed.emit(back, front, true)
