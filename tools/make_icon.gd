extends SceneTree
## Draws icon.png in code. godot --headless --path . --script res://tools/make_icon.gd


func _initialize() -> void:
	const N := 256
	const SS := 3
	var big := Image.create(N * SS, N * SS, false, Image.FORMAT_RGBA8)
	for y in N * SS:
		for x in N * SS:
			var u := float(x) / (N * SS)
			var v := float(y) / (N * SS)
			var corner := Vector2(maxf(absf(u - 0.5) - 0.36, 0), maxf(absf(v - 0.5) - 0.36, 0)).length()
			if corner > 0.13:
				big.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var c := Color(0.13, 0.24, 0.56).lerp(Color(0.99, 0.70, 0.46), smoothstep(0.0, 0.62, v))
			if Vector2(u - 0.71, v - 0.29).length() < 0.095:
				c = Color(1.0, 0.96, 0.80)
			var peak := 0.30 + absf(u - 0.40) * 0.95
			if v > peak:
				c = Color(0.97, 0.98, 1.0) if u > 0.40 + sin(v * 30.0) * 0.02 else Color(0.42, 0.55, 0.86)
			if v > 0.40 + u * 0.55:
				c = Color(0.93, 0.96, 1.0)
			# One hard carve down the face.
			var line := v - (0.50 + u * 0.50 + sin(u * 7.0) * 0.045)
			if absf(line) < 0.030:
				c = Color(1.0, 0.42, 0.06)
			elif absf(line - 0.055) < 0.020:
				c = Color(0.06, 0.09, 0.24)
			big.set_pixel(x, y, c)
	big.resize(N, N, Image.INTERPOLATE_LANCZOS)
	big.save_png("res://icon.png")
	quit()
