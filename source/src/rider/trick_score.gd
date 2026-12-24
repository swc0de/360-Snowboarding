class_name TrickScore
extends RefCounted
## Names and scores what a rider does in the air. Points only count once landed.

signal scored(name: String, points: int, note: String)

const SPIN := {180: 200, 360: 500, 540: 900, 720: 1500, 900: 2200, 1080: 3200}
const REPEAT := [1.0, 0.7, 0.5, 0.35, 0.25]   ## The same trick again is worth less.
const MIN_HOLD := 0.15                       ## Seconds a grab must be held to count.

var rider: RiderPhysics
var total := 0
var best := 0
var best_name := ""
var _done := {}


func _init(r: RiderPhysics) -> void:
	rider = r
	r.landed.connect(_on_landed)


func reset() -> void:
	total = 0
	best = 0
	best_name = ""
	_done.clear()


## Degrees turned, to the nearest half turn.
static func turns(r: RiderPhysics) -> int:
	return roundi(absf(r.spin_total) / PI) * 180


static func grabs(r: RiderPhysics) -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in r.grabs_held:
		if r.grabs_held[id] >= MIN_HOLD:
			out.append(id)
	return out


## What the trick would be called if it ended now, or "".
static func name_of(r: RiderPhysics) -> String:
	var parts := PackedStringArray()
	if turns(r) > 0:
		parts.append(str(turns(r)))
	var g := grabs(r)
	for i in mini(g.size(), 2):
		parts.append(g[i])
	return " ".join(parts)


static func points_of(r: RiderPhysics) -> float:
	var deg := turns(r)
	var spin := float(SPIN.get(deg, 3200 + (deg - 1080) * 5 if deg > 1080 else 0))
	var hold := 0.0
	for id in grabs(r):
		hold += Grabs.LIST[id].points * clampf(0.6 + 0.6 * r.grabs_held[id], 0.6, 1.5)
	var sum := spin + hold
	if spin > 0.0 and hold > 0.0:
		sum *= 1.3
	return sum * (1.2 if r.took_off_switch else 1.0)


func _on_landed(q: RiderPhysics.Landing, _impact: float) -> void:
	var name := name_of(rider)
	if name == "" or q == RiderPhysics.Landing.NONE:
		return
	var times: int = _done.get(name, 0)
	_done[name] = times + 1
	var clean := q == RiderPhysics.Landing.CLEAN
	var got: float = points_of(rider) * REPEAT[mini(times, REPEAT.size() - 1)] * (1.25 if clean else 0.5)
	var points := roundi(got / 10.0) * 10
	total += points
	if points > best:
		best = points
		best_name = name
	var note := "CLEAN" if clean else "SKETCHY"
	if rider.took_off_switch:
		note = "SWITCH  " + note
	scored.emit(name, points, note)
