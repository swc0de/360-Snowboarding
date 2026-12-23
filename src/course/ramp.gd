class_name Ramp
extends RefCounted
## A built jump. Adds height on top of the mountain, with an exact lip.

const SIDE := 1.1  ## Width of the sloped flank, in metres.

var center_s: float      ## Course distance of the ramp's foot.
var offset_u: float      ## Lateral position on the course.
var length: float
var half_width: float
var height: float
var origin := Vector2.ZERO  ## World XZ of the foot.
var dir := Vector2(0, -1)   ## World XZ heading.


func _init(s: float, u: float, ramp_length: float, width: float, lip: float) -> void:
	center_s = s
	offset_u = u
	length = ramp_length
	half_width = width * 0.5
	height = lip


## Returns (added height, d/dt along the ramp, d/dw across it), or null when outside.
func add_at(x: float, z: float) -> Vector3:
	var dx := x - origin.x
	var dz := z - origin.y
	var t := dx * dir.x + dz * dir.y
	if t <= 0.0 or t >= length:
		return Vector3.ZERO
	var w := dx * -dir.y + dz * dir.x
	var over := absf(w) - half_width
	if over >= SIDE:
		return Vector3.ZERO
	# Curved entry, straight final third, so the lip throws predictably.
	var k := t / length
	var y: float
	var dy: float
	if k < 0.65:
		y = k * k / 0.65 * 0.5
		dy = k / 0.65
	else:
		y = k - 0.325
		dy = 1.0
	y /= 0.675
	dy /= 0.675 * length
	var side := 1.0
	var dside := 0.0
	if over > 0.0:
		side = 1.0 - over / SIDE
		dside = -signf(w) / SIDE
	return Vector3(y * side * height, dy * side * height, y * dside * height)


## True on the usable face, for colouring and for tests.
func contains(x: float, z: float) -> bool:
	return add_at(x, z).x > 0.0
