class_name ProvingGround
extends CourseDef
## Stage 2 test slope. One long run that visits every surface and situation
## the physics has to handle, in teaching order.


func _init() -> void:
	title = "PROVING GROUND"
	seed_value = 41
	control = PackedVector2Array([
		Vector2(0, 30), Vector2(0, -40), Vector2(0, -140), Vector2(28, -250),
		Vector2(-22, -370), Vector2(-60, -470), Vector2(-10, -590), Vector2(50, -690),
		Vector2(44, -800), Vector2(22, -910), Vector2(8, -1030), Vector2(20, -1150),
		Vector2(20, -1290), Vector2(20, -1390),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 8), Vector2(70, 17), Vector2(330, 16),
		Vector2(420, 20), Vector2(560, 18), Vector2(680, 13), Vector2(800, 14),
		Vector2(900, 21), Vector2(1040, 17), Vector2(1200, 15), Vector2(1290, 5),
		Vector2(1400, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 14), Vector2(120, 24), Vector2(420, 20), Vector2(560, 17),
		Vector2(760, 25), Vector2(860, 29), Vector2(1000, 24), Vector2(1280, 26), Vector2(1400, 30),
	])
	ramps = [
		Ramp.new(150, -10.0, 10.0, 8.0, 1.8),  # early side kicker, to learn tricks on
		Ramp.new(232, 0.0, 9.0, 9.0, 1.3),     # small, on the straight
		Ramp.new(905, -9.0, 11.0, 8.0, 2.3),   # medium line
		Ramp.new(905, 8.0, 14.0, 8.0, 3.6),    # large line, side by side
		Ramp.new(1020, 9.0, 11.0, 8.0, 2.2),   # one more before the finale
		Ramp.new(1120, 0.0, 12.0, 12.0, 2.5),  # finale
	]
	start_s = 24.0
	finish_s = 1262.0
	banks = [Vector4(84, 236, 1, 3.4), Vector4(372, 548, -1, 3.8), Vector4(596, 806, 1, 3.4),
		Vector4(846, 1024, -1, 3.6), Vector4(1064, 1236, 1, 3.4)]
	fences = [Vector3(44, 340, -1), Vector3(388, 548, 1), Vector3(596, 840, -1),
		Vector3(850, 1040, 1), Vector3(1060, 1250, -1)]
	# Overcast afternoon: flat bright snow, black forest, cold grey distance.
	look = {
		sun_dir = Vector3(-0.55, 0.72, 0.30),
		sun_color = Color(0.42, 0.40, 0.36),
		shade_color = Color(0.62, 0.66, 0.72),
		fog_color = Color(0.63, 0.68, 0.70),
		sky_low = Color(0.80, 0.80, 0.77),
		sky_mid = Color(0.58, 0.60, 0.62),
		sky_high = Color(0.66, 0.67, 0.68),
		ridge_far = Color(0.52, 0.58, 0.62),
		ridge_near = Color(0.27, 0.33, 0.37),
		ridge_light = Color(0.86, 0.87, 0.86),
		overcast = 1.0,
		fog_near = 130.0,
		fog_far = 520.0,
	}


func shape(s: float, u: float) -> float:
	var h := 0.0
	# Rollers, 700 to 800 m: long enough to pump, sharp enough to launch when fast.
	if s > 690.0 and s < 822.0:
		var fade := smoothstep(690.0, 706.0, s) * (1.0 - smoothstep(806.0, 822.0, s))
		h += sin((s - 690.0) * TAU / 33.0) * 0.72 * fade * (1.0 - smoothstep(20.0, 30.0, absf(u)))
	# A ridge splitting the powder bowl from the piste.
	if s > 340.0 and s < 560.0:
		h += 1.6 * exp(-pow((u - 15.0) / 5.0, 2.0)) * smoothstep(340.0, 380.0, s) * (1.0 - smoothstep(520.0, 560.0, s))
	# Table after the big ramps, then a steeper landing.
	if s > 919.0 and s < 990.0:
		h += 1.5 * smoothstep(919.0, 934.0, s) * (1.0 - smoothstep(944.0, 990.0, s)) * (1.0 - smoothstep(18.0, 28.0, absf(u)))
	return h


func snow(s: float, u: float) -> Vector2:
	var ice := 0.0
	var powder := 0.0
	# Left lane of the early run is powder, so the difference is felt straight away.
	powder = maxf(powder, _zone(s, 130, 320) * smoothstep(-6.0, -10.0, u))
	# Ice through the tight bends.
	ice = maxf(ice, _zone(s, 545, 665) * (1.0 - smoothstep(9.0, 12.0, absf(u - 2.0))))
	# A second ice sheet to cross on the way to the finale.
	ice = maxf(ice, _zone(s, 1035, 1090) * smoothstep(-2.0, 2.0, u))
	return Vector2(ice, powder)


func _zone(s: float, a: float, b: float) -> float:
	return smoothstep(a, a + 8.0, s) * (1.0 - smoothstep(b - 8.0, b, s))


func tree_density(s: float, u: float) -> float:
	var w := key_at(width_keys, s)
	var a := absf(u)
	if a < w + 7.0 or s < 5.0:
		return 0.0
	return clampf((a - w - 5.0) / 26.0, 0.12, 0.85)
