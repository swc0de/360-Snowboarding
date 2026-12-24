class_name Peaks
extends RefCounted
## Paints the mountains round the horizon. They are a real landscape of ridges
## and gullies, looked at from the piste a column of pixels at a time: snow lies
## where it is not too steep, rock shows where it is, forest climbs the lower
## slopes, and everything is lit from where that hill's sun stands.

const W := 1536          ## All the way round.
const H := 96
const HIGH := 8.0        ## Degrees above the horizon at the top of the picture.
const LOW := -6.5        ## And at the bottom.
const RINGS := 130


static func paint(look: Dictionary) -> Image:
	var broad := FastNoiseLite.new()
	broad.seed = 7
	broad.noise_type = FastNoiseLite.TYPE_SIMPLEX
	broad.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	broad.frequency = 0.062
	broad.fractal_octaves = 5
	broad.fractal_gain = 0.42
	broad.fractal_weighted_strength = 0.3
	var warp := FastNoiseLite.new()
	warp.seed = 19
	warp.frequency = 0.09
	warp.fractal_octaves = 2
	var speck := FastNoiseLite.new()
	speck.seed = 31
	speck.frequency = 1.3
	speck.fractal_octaves = 2

	var sun: Vector3 = (look.sun_dir as Vector3).normalized()
	# A sun low ahead would leave every face we see in shade; lift it a little.
	sun = Vector3(sun.x * 1.25, maxf(sun.y, 0.34), sun.z * 0.75).normalized()
	var haze: Color = look.fog_color
	var near: Color = look.ridge_near
	var bright: Color = look.ridge_light
	var dusk: Color = (look.ridge_far as Color).lerp(near, 0.30)
	var rock_dark := near.darkened(0.22)
	var rock_lit := near.lerp(bright, 0.42)
	var forest := near.darkened(0.45)
	var blank: Color = look.ridge_far

	var out := PackedByteArray()
	out.resize(W * H * 4)
	for i in W * H:
		out[i * 4] = blank.r8
		out[i * 4 + 1] = blank.g8
		out[i * 4 + 2] = blank.b8

	var heights := PackedFloat32Array()
	heights.resize((W + 1) * RINGS)
	var dist := PackedFloat32Array()
	var reach := PackedFloat32Array()        # how high the land may stand at each distance
	for j in RINGS:
		var t := float(j) / (RINGS - 1)
		var r := 7.0 + 23.0 * pow(t, 1.35)
		dist.append(r)
		reach.append(0.95 * smoothstep(7.0, 9.5, r) * (1.0 - smoothstep(11.0, 13.5, r)) + 4.1 * smoothstep(12.0, 21.0, r))
	for i in W:
		var az := TAU * i / W
		var dx := sin(az)
		var dz := -cos(az)
		for j in RINGS:
			var x := dx * dist[j]
			var z := dz * dist[j]
			var v := broad.get_noise_2d(x + warp.get_noise_2d(x, z) * 2.4, z + warp.get_noise_2d(z + 50.0, x) * 2.4) * 0.5 + 0.5
			heights[i * RINGS + j] = -1.0 + reach[j] * (0.35 * v + 0.65 * v * v)
	for j in RINGS:
		heights[W * RINGS + j] = heights[j]

	for i in W:
		var az := TAU * i / W
		var ahead := Vector3(sin(az), 0, -cos(az))
		var right := Vector3(cos(az), 0, sin(az))
		var floor_px := float(H)
		var crest := 0.0
		for j in range(1, RINGS - 1):
			var at := i * RINGS + j
			var h := heights[at]
			var r := dist[j]
			var el := rad_to_deg(atan2(h, r))
			var top := (HIGH - el) / (HIGH - LOW) * H
			if top >= floor_px:
				continue
			# The lie of the land here, across and away.
			var side := maxi(i - 1, 0) * RINGS + j if i > 0 else (W - 1) * RINGS + j
			var sx := (heights[at + RINGS] - heights[side]) / (2.0 * r * TAU / W)
			var sz := (heights[at + 1] - heights[at - 1]) / (dist[j + 1] - dist[j - 1])
			var n := (Vector3.UP - right * sx - ahead * sz).normalized()
			var sunny := smoothstep(0.30, 0.62, n.dot(sun))
			var grain := speck.get_noise_2d(ahead.x * r * 2.0, h * 9.0 + ahead.z * r)
			var steep := sqrt(sx * sx + sz * sz)
			var white := smoothstep(1.02, 0.74, steep + grain * 0.5 - (h - 0.6) * 0.10)
			var c := rock_dark.lerp(rock_lit, sunny).lerp(dusk.lerp(bright, sunny), white)
			var trees := smoothstep(-0.18, -0.34, h + grain * 0.22)
			c = c.lerp(forest.lerp(near, sunny * 0.35), trees * 0.9)
			# Air: more of it with distance, and most of all down in the valley.
			c = c.lerp(haze, clampf(smoothstep(9.0, 34.0, r) * 0.50 + smoothstep(0.35, -0.85, h) * 0.75, 0.0, 1.0))
			var from := maxi(floori(top), 0)
			for y in range(from, mini(ceili(floor_px), H)):
				var o := (y * W + i) * 4
				out[o] = c.r8
				out[o + 1] = c.g8
				out[o + 2] = c.b8
				out[o + 3] = 255
			floor_px = floorf(top)
			crest = top
			if floor_px <= 0.0:
				break
		# The skyline ends part of the way up a pixel.
		if crest > 0.0:
			out[(floori(crest) * W + i) * 4 + 3] = int(255.0 * (1.0 - crest + floorf(crest)))
	# What lies below the nearest hills is lost in haze.
	for i in W:
		for y in range(H - 1, -1, -1):
			var o := (y * W + i) * 4
			if out[o + 3]:
				break
			out[o] = haze.r8
			out[o + 1] = haze.g8
			out[o + 2] = haze.b8
			out[o + 3] = 255
	return Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, out)
