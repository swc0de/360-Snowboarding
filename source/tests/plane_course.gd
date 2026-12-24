class_name PlaneCourse
extends CourseDef
## A long, featureless slope of one snow type, for controlled measurements.

var kind := Vector2.ZERO


func _init(degrees := 15.0, snow_kind := Vector2.ZERO, jump: Ramp = null) -> void:
	title = "PLANE"
	kind = snow_kind
	band = 60.0
	control = PackedVector2Array([Vector2(0, 0), Vector2(0, -600), Vector2(0, -1200)])
	slope_keys = PackedVector2Array([Vector2(0, degrees), Vector2(2000, degrees)])
	width_keys = PackedVector2Array([Vector2(0, 110), Vector2(2000, 110)])
	if jump:
		ramps = [jump]


func snow(_s: float, _u: float) -> Vector2:
	return kind
