class_name SunGlare
extends Node2D
## Glare from a low sun: a warm bloom and a short string of lens ghosts. Fades
## when the hill or the trees come between.

const GHOSTS := [[0.45, 26.0, 0.10], [0.75, 12.0, 0.14], [1.25, 44.0, 0.07], [1.6, 18.0, 0.12]]

var camera: Camera3D
var field: TerrainField
var strength := 0.0
var _seen := 0.0
var _at := Vector2.ZERO


func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func update(dt: float) -> void:
	visible = strength > 0.0
	if not visible:
		return
	var sun: Vector3 = (field.course.look.sun_dir as Vector3).normalized()
	var eye := camera.global_position
	var facing := -camera.global_basis.z.dot(sun)
	var want := 0.0
	if facing > 0.25:
		_at = camera.unproject_position(eye + sun * 100.0)
		want = smoothstep(0.35, 0.95, facing)
		for d: float in [12.0, 24.0, 40.0, 60.0, 85.0, 120.0]:
			var p := eye + sun * d
			if field.contains(p.x, p.z) and field.height(p.x, p.z) > p.y:
				want = 0.0
	_seen = lerpf(_seen, want, 1.0 - exp(-7.0 * dt))
	queue_redraw()


func _draw() -> void:
	if _seen < 0.01:
		return
	var view := get_viewport_rect().size
	var unit := view.y / 240.0
	var puff := Textures.get_tex("puff")
	var k := _seen * strength
	var blob := func(at: Vector2, r: float, c: Color) -> void:
		draw_texture_rect(puff, Rect2(at - Vector2.ONE * r * unit, Vector2.ONE * 2.0 * r * unit), false, c)
	blob.call(_at, 150.0, Color(1.0, 0.62, 0.30, 0.34 * k))
	blob.call(_at, 46.0, Color(1.0, 0.85, 0.60, 0.55 * k))
	var axis := view * 0.5 - _at
	for g: Array in GHOSTS:
		blob.call(_at + axis * g[0] * 1.3, g[1], Color(1.0, 0.72, 0.45, g[2] * k))
