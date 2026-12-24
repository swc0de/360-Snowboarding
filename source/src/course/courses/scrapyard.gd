class_name Scrapyard
extends CourseDef
## The trick park. A jump line, a long half-pipe, and one last kicker over the
## snowcats that were left where they died.


func _init() -> void:
	title = "SCRAPYARD"
	subtitle = "TRICK  PARK"
	park = true
	seed_value = 64
	par = 60.0
	control = trace(Vector2(0, 30), [Vector2(340, 0), Vector2(120, 10), Vector2(420, 0), Vector2(320, -10), Vector2(160, 0)])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 11), Vector2(70, 16), Vector2(380, 15), Vector2(460, 14), Vector2(860, 14),
		Vector2(960, 17), Vector2(1110, 16), Vector2(1190, 10), Vector2(1240, 2), Vector2(1360, 0),
	])
	width_keys = PackedVector2Array([Vector2(0, 16), Vector2(90, 24), Vector2(1360, 26)])
	ramps = [
		Ramp.new(104, -9.0, 9.0, 8.0, 1.7), Ramp.new(104, 7.0, 11.0, 9.0, 2.4),
		Ramp.new(200, -9.0, 11.0, 9.0, 2.6), Ramp.new(200, 8.0, 13.0, 9.0, 3.4),
		Ramp.new(306, 0.0, 15.0, 14.0, 4.0),
		Ramp.new(944, -10.0, 11.0, 9.0, 2.4), Ramp.new(944, 9.0, 12.0, 9.0, 3.0),
		Ramp.new(1052, 0.0, 17.0, 15.0, 4.6),
	]
	pipe = Vector4(440, 880, 11.0, 5.6)
	start_s = 24.0
	finish_s = 1180.0
	fences = [Vector3(40, 90, -1), Vector3(40, 90, 1), Vector3(1130, 1190, -1), Vector3(1130, 1190, 1)]
	forest_rows = 2
	forest_out = 40.0
	boulders = false
	pole_colors = [Color(0.98, 0.78, 0.05), Color(0.10, 0.10, 0.12)]
	look = {
		sun_dir = Vector3(-0.42, 0.74, -0.52),
		sun_color = Color(0.66, 0.60, 0.48),
		shade_color = Color(0.40, 0.50, 0.70),
		fog_color = Color(0.70, 0.82, 0.93),
		sky_low = Color(0.78, 0.89, 0.97),
		sky_mid = Color(0.36, 0.62, 0.90),
		sky_high = Color(0.12, 0.34, 0.74),
		ridge_far = Color(0.58, 0.70, 0.86),
		ridge_near = Color(0.30, 0.42, 0.60),
		ridge_light = Color(1.0, 0.99, 0.95),
		overcast = 0.0,
		glare = 0.7,
		flakes = 0.0,
		shadow_reach = 10.0,
		fog_near = 130.0,
		fog_far = 520.0,
	}


func shape(s: float, u: float) -> float:
	# Tables under the two big jumps, so a short flight lands softly.
	var mid := 1.0 - smoothstep(18.0, 28.0, absf(u))
	var h := 1.7 * smoothstep(321.0, 338.0, s) * (1.0 - smoothstep(350.0, 400.0, s))
	h += 2.0 * smoothstep(1069.0, 1088.0, s) * (1.0 - smoothstep(1100.0, 1150.0, s))
	return h * mid


func tree_density(s: float, u: float) -> float:
	return 0.25 if s > 5.0 and absf(u) > 46.0 else 0.0


func decorate(view: CourseView) -> void:
	Wrecks.graveyard(view, 900.0, 1130.0)
	Wrecks.buried_cat(view, 1078.0)
	Wrecks.pipe_lips(view)
	Scenery.crowd(view, 44.0, 90.0, -1)
	Scenery.crowd(view, 44.0, 90.0, 1)
	Scenery.crowd(view, 1134.0, 1190.0, -1)
	Scenery.crowd(view, 1134.0, 1190.0, 1)
