class_name Trail
extends RefCounted
## A side route off the main piste, in course space. On the inside of a bend it
## is shorter and so steeper than the piste, which is what makes it a shortcut.

var centre: PackedVector2Array   ## (s, metres right of the centreline)
var half: PackedVector2Array     ## (s, half-width)
var lift: PackedVector2Array     ## (s, metres above the piste's own level)
var powder := 0.35
var edge := 7.0                  ## Metres over which the trail blends into the hill.


func _init(c: PackedVector2Array, w: PackedVector2Array, l: PackedVector2Array) -> void:
	centre = c
	half = w
	lift = l


func from_s() -> float:
	return centre[0].x


func to_s() -> float:
	return centre[-1].x


func centre_at(s: float) -> float:
	return CourseDef.key_at(centre, s)


## 1 on the trail, falling to 0 beyond its edges.
func weight(s: float, u: float) -> float:
	if s <= from_s() or s >= to_s():
		return 0.0
	var ends := smoothstep(from_s(), from_s() + 14.0, s) * (1.0 - smoothstep(to_s() - 14.0, to_s(), s))
	return ends * (1.0 - smoothstep(0.0, edge, absf(u - centre_at(s)) - CourseDef.key_at(half, s)))
