class_name Blackvent
extends CourseDef
## Course 6. The upper slopes of a volcano that is only resting: a ridge off the
## crater's rim, a maze of old lava, ground too warm for snow to lie quietly on,
## and a channel the last flow left empty.

const ARCH_S := 1312.0
const FIELD := Vector2(646, 850)         ## The thermal field.
const CHANNEL := Vector2(1340, 1572)     ## The lava channel.
const LEVEE := 7.5                       ## How high its walls stand.

## Tongues of old lava beside the weave: (middle s, half its length, side, height).
const TONGUES: Array[Vector4] = [
	Vector4(384, 36, 1, 4.6), Vector4(432, 34, -1, 5.2), Vector4(490, 40, 1, 6.0),
	Vector4(556, 38, -1, 5.4), Vector4(612, 28, 1, 4.4),
]

## Steam vents and basins of meltwater: (s, u, size).
const VENTS: Array[Vector3] = [
	Vector3(668, 26, 1.0), Vector3(688, -27, 1.3), Vector3(706, 30, 0.8), Vector3(722, -32, 0.9), Vector3(736, 27, 1.4), Vector3(752, -26, 1.0),
	Vector3(776, 33, 1.1), Vector3(796, -30, 1.5), Vector3(818, 27, 0.9), Vector3(840, -36, 1.1), Vector3(1226, 27, 0.9), Vector3(1232, -30, 1.2),
]
const POOLS: Array[Vector3] = [Vector3(700, -28, 2.5), Vector3(752, 34, 3.0), Vector3(784, 26, 2.2), Vector3(812, -40, 3.0)]


func _init() -> void:
	title = "BLACKVENT"
	subtitle = "VOLCANO  STORMLIGHT"
	seed_value = 61
	par = 86.0
	control = trace(Vector2(0, 30), [
		Vector2(280, 16), Vector2(120, -54), Vector2(120, 76), Vector2(120, -62),
		Vector2(200, 18), Vector2(350, -96), Vector2(140, 20), Vector2(240, 42), Vector2(390, -16),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 10), Vector2(80, 15.5), Vector2(340, 14.5), Vector2(630, 14), Vector2(740, 12.5),
		Vector2(850, 14), Vector2(1180, 14.5), Vector2(1330, 14.5), Vector2(1560, 15), Vector2(1660, 17), Vector2(1780, 12),
		Vector2(1840, 3), Vector2(1960, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 15), Vector2(90, 18), Vector2(330, 16), Vector2(384, 13), Vector2(616, 13), Vector2(690, 20),
		Vector2(836, 20), Vector2(910, 14), Vector2(1130, 14), Vector2(1200, 16), Vector2(1270, 15), Vector2(ARCH_S, 13.5), Vector2(1360, 12.5),
		Vector2(1548, 12.5), Vector2(1610, 21), Vector2(1790, 22), Vector2(1960, 24),
	])
	drops = [Vector2(306, 1.8), Vector2(1440, 1.6)]
	ramps = [
		Ramp.new(196, 5.0, 9.0, 8.0, 1.7),
		Ramp.new(524, 0.0, 9.0, 9.0, 1.8),
		Ramp.new(806, -7.0, 10.0, 9.0, 2.3),
		Ramp.new(1212, 0.0, 11.0, 11.0, 2.4),
		Ramp.new(1628, -8.0, 12.0, 9.0, 2.7), Ramp.new(1628, 8.0, 14.0, 9.0, 3.6),
	]
	# Along the crest of a lava ridge inside the long left-hander, and off its end.
	var crest := Cutoff.new(Vector2(826, -8), Vector2(1196, -2), Vector2(0.38, 0.38),
		PackedVector2Array([Vector2(826, 7), Vector2(930, 5.2), Vector2(1100, 5.2), Vector2(1196, 7)]),
		PackedVector2Array([Vector2(826, 0), Vector2(912, 0.4), Vector2(960, 4.3), Vector2(1014, 3.8), Vector2(1072, 4.7), Vector2(1092, 4.9),
			Vector2(1102, 0.6), Vector2(1196, 0)]))
	crest.drift = 5.5
	crest.powder = 0.0
	crest.edge = 3.4
	trails = [crest]
	start_s = 24.0
	finish_s = 1794.0
	splits = [636.0, 1196.0]
	paints = ["basalt", "hexed", "gas"]
	clear = [Vector2(ARCH_S - 44.0, ARCH_S + 40.0)]
	forest_rows = 0
	hoardings = false
	boulders = false
	lodge = false
	pole_gap = 11.0
	pole_colors = [Color(1.0, 0.40, 0.05), Color(0.98, 0.84, 0.10)]
	look = {
		sun_dir = Vector3(-0.62, 0.30, -0.72),
		sun_color = Color(0.38, 0.27, 0.18),
		shade_color = Color(0.53, 0.56, 0.65),
		fog_color = Color(0.36, 0.35, 0.38),
		sky_low = Color(0.34, 0.30, 0.31),
		sky_mid = Color(0.23, 0.22, 0.25),
		sky_high = Color(0.13, 0.13, 0.16),
		ridge_far = Color(0.32, 0.30, 0.33),
		ridge_near = Color(0.15, 0.14, 0.16),
		ridge_light = Color(0.70, 0.55, 0.45),
		mist = Color(0.33, 0.31, 0.33),
		glow_light = Color(1.10, 0.62, 0.34),
		fill = Color(0.86, 0.84, 0.88),
		sun_disc = 0.0,
		overcast = 1.0,
		cloud_gaps = 0.16,
		afterglow = Color(0.86, 0.42, 0.15),
		rock = "basalt",
		rock_scale = Vector2(0.11, 0.12),
		rock_beds = 0.8,
		ash = 0.8,
		flakes = 1.2,
		wind = Vector3(3.0, -1.9, 1.2),
		fog_near = 90.0,
		fog_far = 440.0,
	}


func bake() -> void:
	super()
	(trails[0] as Cutoff).lay(self)


## A slow, uneven wave from -1 to 1. The same every time.
static func rough(x: float) -> float:
	return 0.55 * sin(x * 0.31 + 1.7) + 0.30 * sin(x * 0.73 + 0.4) + 0.15 * sin(x * 1.57)


## How high a tongue of lava stands at a point beside the piste.
func tongue(s: float, d: float, side: float) -> float:
	var h := 0.0
	for t in TONGUES:
		if side * t.z < 0.0 or absf(s - t.x) > t.y:
			continue
		var along := 1.0 - smoothstep(0.35, 1.0, absf(s - t.x) / t.y)
		var foot := 2.6 + 0.7 * rough(s * 0.9 + t.x)
		h = maxf(h, t.w * along * (1.0 + 0.22 * rough(s * 1.3)) * smoothstep(foot, foot + 4.6, d) * (1.0 - 0.62 * smoothstep(9.0, 19.0, d)))
	return h


## 1 where the shortcut's ridge stands clear, with low ground on both sides of it.
static func hollow(s: float) -> float:
	return smoothstep(864.0, 930.0, s) * (1.0 - smoothstep(1116.0, 1172.0, s))


func flank(s: float, d: float, side: float) -> float:
	var h := super.flank(s, d, side)
	# The ridge off the rim falls away on both hands, then rises far enough out
	# that anyone who leaves it can still ride back.
	if s > 60.0 and s < 366.0:
		var ridge := smoothstep(60.0, 110.0, s) * (1.0 - smoothstep(296.0, 366.0, s))
		var fall := -6.0 * smoothstep(1.0, 18.0, d) + 17.0 * smoothstep(24.0, 58.0, d)
		h = lerpf(h, fall, ridge)
	# Warm ground lies nearly flat.
	if s > FIELD.x - 14.0 and s < FIELD.y + 38.0:
		var warm := smoothstep(FIELD.x - 14.0, FIELD.x + 28.0, s) * (1.0 - smoothstep(FIELD.y - 14.0, FIELD.y + 38.0, s))
		h = lerpf(h, 0.0022 * d * d + 0.5 * maxf(d - 34.0, 0.0), warm)
	if side < 0.0 and s > 864.0 and s < 1172.0:
		h = lerpf(h, 0.4 * smoothstep(2.0, 12.0, d) + 0.55 * maxf(d - 52.0, 0.0), hollow(s))
	# The channel's banks, piled up by the flow itself, and lower ground behind.
	if s > CHANNEL.x - 18.0 and s < CHANNEL.y + 14.0:
		var walled := smoothstep(CHANNEL.x - 18.0, CHANNEL.x + 10.0, s) * (1.0 - smoothstep(CHANNEL.y - 18.0, CHANNEL.y + 14.0, s))
		var top := LEVEE * (1.0 + 0.16 * rough(s * 0.6 + side * 9.0))
		h = lerpf(h, top * smoothstep(1.4, 8.6, d) - 3.4 * smoothstep(12.0, 22.0, d) + 0.45 * maxf(d - 30.0, 0.0), walled)
	return h + tongue(s, d, side)


func shape(s: float, u: float) -> float:
	if s < 680.0 or s > 1714.0:
		return 0.0
	var h := 0.0
	var w := key_at(width_keys, s)
	var mid := 1.0 - smoothstep(w - 1.0, w + 9.0, absf(u))
	if s > 680.0 and s < 782.0:       # blisters in the warm ground, ridden as rollers
		h += sin((s - 680.0) * TAU / 34.0) * 0.72 * zone(s, 680, 782) * mid
	if s > 1472.0 and s < 1556.0:     # where the lava's skin buckled
		h += sin((s - 1472.0) * TAU / 28.0) * 0.42 * zone(s, 1472, 1556) * mid
	if s > 1642.0 and s < 1714.0:     # a landing for the last jump
		h += 1.2 * smoothstep(1642.0, 1656.0, s) * (1.0 - smoothstep(1664.0, 1710.0, s)) * mid
	return h


func snow(s: float, u: float) -> Vector2:
	var w := key_at(width_keys, s)
	# Steam melts the snow and the cold takes it back: a sheet of ice on either hand
	# of the thermal field, and a clean line that swings between them.
	var line := 5.0 * sin((s - FIELD.x) * 0.036)
	var ice := 0.0 if s < 672.0 or s > 836.0 else 0.9 * zone(s, 672, 836) * smoothstep(3.6, 6.4, absf(u - line)) * (1.0 - smoothstep(w - 1.0, w + 6.0, absf(u)))
	# The channel's floor is frozen down its middle; the edges still hold snow.
	if s > 1356.0 and s < 1546.0:
		ice = maxf(ice, 0.8 * zone(s, 1356, 1546) * (1.0 - smoothstep(3.0, 6.0, absf(u + 3.0 * sin(s * 0.042)))))
	# Powder lies where the wind does not get: behind each tongue, and in the hollow.
	var powder := 0.0
	for t in TONGUES:
		var past := s - t.x
		if past > t.y * 0.2 and past < t.y + 26.0:
			powder = maxf(powder, 0.85 * smoothstep(t.y * 0.2, t.y * 0.6, past) * (1.0 - smoothstep(t.y + 6.0, t.y + 26.0, past)) * smoothstep(6.0, 10.0, u * t.z))
	if u < 0.0 and s > 864.0 and s < 1172.0 and not on_trail(s, u):
		powder = maxf(powder, 0.95 * hollow(s) * smoothstep(w - 5.0, w + 1.0, -u))
	return Vector2(ice, minf(powder, 1.0 - ice))


func rock(s: float, u: float) -> float:
	var side := signf(u)
	var d := absf(u) - key_at(width_keys, s)
	if d < 0.4:
		return 0.0
	# Rock stands bare wherever the ground is steep, and in flows down the open slopes.
	var steep := absf(flank(s, d + 1.2, side) - flank(s, maxf(d - 1.2, 0.0), side)) / 2.4
	var r := smoothstep(0.56, 1.05, steep + 0.16 * rough(s * 2.1 + d))
	if d > 9.0:
		var flow := 0.5 * rough(s * 0.16 + side * 5.0) + 0.5 * rough(d * 0.24 + s * 0.09) + 0.22 * rough(s * 1.1 - d * 0.8)
		r = maxf(r, 0.85 * smoothstep(0.16, 0.46, flow) * smoothstep(9.0, 20.0, d))
	for t in trails:
		if s < t.from_s() + 40.0 or s > t.to_s() - 60.0:
			continue
		var off := absf(u - (t as Cutoff).bed_at(s)) - key_at(t.half, s)
		if s > t.from_s() + 40.0 and s < t.to_s() - 60.0 and off > -1.0:
			r = maxf(r, 0.9 * smoothstep(0.0, 1.4, off) * (1.0 - smoothstep(t.edge - 0.6, t.edge + 1.6, off)) * smoothstep(1.4, 2.8, key_at(t.lift, s)))
	r *= smoothstep(0.2, 1.2, d)
	# And where the ground is too warm for snow to stay.
	if s < 655.0 or s > 1245.0:      # the first and last of them, and their reach
		return r
	for v in VENTS:
		if absf(s - v.x) > 5.4 * v.z + 0.8 or absf(u - v.y) > 5.4 * v.z + 0.8:
			continue
		var far := Vector2(s - v.x, u - v.y).length() + 0.8 * rough(s * 1.7 + u * 2.3)
		r = maxf(r, 0.95 * (1.0 - smoothstep(2.6 * v.z, 5.4 * v.z, far)) * smoothstep(0.8, 2.6, d))
	for v in POOLS:
		if absf(s - v.x - 3.4) > v.z * 1.3 + 7.2 or absf(u - v.y) > v.z * 1.3 + 3.8:
			continue
		var far := Vector2(maxf(absf(s - v.x - 3.4) - 3.4, 0.0), u - v.y).length() + 0.8 * rough(s * 1.3 - u * 2.1)
		r = maxf(r, 0.95 * (1.0 - smoothstep(v.z * 1.3, v.z * 1.3 + 3.0, far)) * smoothstep(0.8, 2.6, d))
	return r


## A little warmth on the snow at the feet of the arch.
func glow(s: float, u: float) -> float:
	return 0.22 * exp(-(pow((s - ARCH_S) / 9.0, 2.0) + pow((absf(u) - 21.0) / 5.0, 2.0)))


func tree_density(_s: float, _u: float) -> float:
	return 0.0


func decorate(view: CourseView) -> void:
	var puffs := []
	Volcano.arch(view, ARCH_S)
	# The rim: teeth of black rock with the crater breathing behind them.
	for q: Array in [[6, -24, 5.5, -0.15], [16, -27, 7.5, 0.10], [27, -25, 5.0, -0.1], [38, -28, 8.5, 0.14], [50, -26, 4.6, 0.0], [62, -30, 6.0, -0.12], [8, 27, 4.4, 0.12], [22, 30, 6.4, -0.1], [84, 33, 4.0, 0.1]]:
		Volcano.horn(view, q[0], q[1], q[2], q[3], int(q[0]) + 200)
	for q: Vector2 in [Vector2(12, -40), Vector2(34, -44), Vector2(58, -42)]:
		puffs.append([view.frame(q.x, q.y).origin, 26.0, 12.0, 0.40, 8])
	for side: float in [-1.0, 1.0]:
		Volcano.rope(view, 96.0, 291.0, side, 4.4)
	Volcano.mast(view, 118.0, -28.0, 7)
	Volcano.mast(view, 640.0, 31.0, 9)
	Volcano.mast(view, 1742.0, 36.0, 8)
	Volcano.seismic(view, 252.0, 25.0, 5)
	# Old lava beside the weave.
	var dice := RandomNumberGenerator.new()
	dice.seed = 6100
	for t in TONGUES:
		for i in 13:
			var s := t.x + dice.randf_range(-0.92, 0.92) * t.y
			var d := dice.randf_range(5.6, 16.0)
			var u := (key_at(width_keys, s) + d) * t.z
			if dice.randf() < 0.24:
				Volcano.horn(view, s, u, dice.randf_range(2.2, 4.6), dice.randf_range(-0.25, 0.25), int(s) * 3 + i)
			else:
				Volcano.clinker(view, s, u, dice.randf_range(0.6, 1.7), int(s) * 3 + i)
	for q: Array in [[408, 1, 7.0, 3, 5.5], [462, -1, 8.0, 4, 7.0], [534, 1, 9.0, 4, 6.5], [590, -1, 7.0, 3, 5.0]]:
		Volcano.columns(view, q[0], (key_at(width_keys, q[0]) + 13.0) * q[1], -0.5 * q[1], q[2], q[3], q[4], int(q[0]))
	for q: Array in [[366, -20, 2.4], [446, 20, 2.0], [518, -21, 2.6], [606, 22, 2.2], [660, -28, 2.8], [886, 24, 2.6], [1206, -23, 2.4], [1246, 24, 2.8]]:
		Volcano.ropes(view, q[0], q[1], q[2], int(q[0]))
	# The warm ground.
	for q in VENTS:
		puffs.append(Volcano.vent(view, q.x, q.y, q.z, int(q.x)))
	for q in POOLS:
		puffs.append_array(Volcano.pools(view, q.x, q.y, q.z, int(q.x)))
	for q: Array in [[652, 30, 5.0], [664, 38, 6.5], [676, -36, 5.5], [694, 40, 4.2], [716, -42, 7.0], [730, 38, 5.6], [768, -38, 4.8], [790, 40, 6.2], [826, 34, 5.2], [846, 29, 6.0], [866, 36, 4.4], [578, 30, 5.0], [596, 34, 6.2]]:
		Volcano.dead_tree(view, q[0], q[1], q[2], int(q[0]))
	Volcano.warning(view, 648.0, -25.5, 0.45, 1)
	Volcano.warning(view, 1262.0, 21.0, -0.4, 2)
	Volcano.snowcat(view, 762.0, -31.5, 0.6, 14)
	# Beside the ridge, before and after the arch, and down to the finish.
	for run: Vector4 in [Vector4(92, 290, 12, 24), Vector4(330, 372, 14, 22), Vector4(1204, 1284, 10, 22), Vector4(1584, 1656, 9, 18), Vector4(1760, 1900, 14, 26)]:
		var along := run.x
		while along < run.y:
			for side: float in [-1.0, 1.0]:
				var u := (key_at(width_keys, along) + dice.randf_range(run.z, run.w)) * side
				match dice.randi_range(0, 6):
					0, 1: Volcano.horn(view, along, u, dice.randf_range(2.4, 6.5), dice.randf_range(-0.3, 0.1) * side, int(along))
					2: Volcano.columns(view, along, u + 3.0 * side, -0.5 * side, dice.randf_range(6.0, 10.0), 3, dice.randf_range(3.6, 6.4), int(along))
					3: Volcano.ropes(view, along, u, dice.randf_range(1.8, 2.6), int(along))
					_: Volcano.clinker(view, along, u, dice.randf_range(0.8, 2.0), int(along))
			along += dice.randf_range(15.0, 25.0)
	# Round the outside of the long bend, and in the hollow behind the shortcut.
	var at := 872.0
	while at < 1196.0:
		for side: float in [-1.0, 1.0]:
			var u := key_at(width_keys, at) + dice.randf_range(8.0, 16.0) if side > 0.0 else -(trails[0] as Cutoff).bed_at(at) + dice.randf_range(18.0, 28.0)
			if side < 0.0 and (at < 930.0 or at > 1110.0):
				continue
			match dice.randi_range(0, 5):
				0: Volcano.horn(view, at, u * side, dice.randf_range(2.6, 5.6), dice.randf_range(-0.3, 0.1) * side, int(at))
				1: Volcano.columns(view, at, u * side, -0.6 * side, dice.randf_range(6.0, 10.0), 4, dice.randf_range(4.0, 7.0), int(at))
				2: Volcano.ropes(view, at, u * side, dice.randf_range(1.8, 2.8), int(at))
				3: Volcano.dead_tree(view, at, u * side, dice.randf_range(3.6, 6.4), int(at))
				_: Volcano.clinker(view, at, u * side, dice.randf_range(0.9, 2.2), int(at))
		at += dice.randf_range(9.0, 17.0)
	# The channel's banks.
	var s := CHANNEL.x + 6.0
	while s < CHANNEL.y - 4.0:
		for side: float in [-1.0, 1.0]:
			var w := key_at(width_keys, s)
			var k := dice.randf()
			if k < 0.42:
				Volcano.horn(view, s, (w + dice.randf_range(9.5, 13.0)) * side, dice.randf_range(2.0, 4.8), -side * dice.randf_range(0.05, 0.35), int(s) + 900)
			elif k < 0.62:
				Volcano.columns(view, s, (w + 9.6) * side, -PI * 0.5 * side, dice.randf_range(6.0, 9.0), 3, dice.randf_range(3.0, 4.6), int(s) + 900)
			else:
				Volcano.clinker(view, s, (w + dice.randf_range(7.5, 12.0)) * side, dice.randf_range(0.8, 1.9), int(s) + 900)
		s += dice.randf_range(6.5, 10.5)
	# The camp.
	for q: Array in [[1700, -35, 0.45, true, 1], [1722, -46, 0.3, false, 2], [1744, -35, 0.5, true, 3], [1772, -44, 0.3, false, 4]]:
		var pipe := Volcano.hut(view, q[0], q[1], q[2], q[3], q[4])
		if q[3]:
			puffs.append([pipe, 5.0, 1.6, 0.5, 6])
	Volcano.tunnel(view, 1662.0, -38.0, 0.3, 5)
	Volcano.ropes(view, 1640.0, -34.0, 2.6, 1640)
	for q: Array in [[1618, 31, 4.0], [1630, -30, 3.2], [1684, 38, 5.0], [1700, 33, 3.0], [1758, 40, 5.5], [1784, 36, 3.4], [1800, -31, 4.0], [1812, 34, 4.8]]:
		Volcano.horn(view, q[0], q[1], q[2], 0.12, int(q[0]))
	Volcano.columns(view, 1730.0, 42.0, -0.5, 10.0, 4, 6.0, 1730)
	Volcano.columns(view, 1830.0, -36.0, 0.4, 9.0, 4, 6.5, 1828)
	Volcano.seismic(view, 1716.0, 32.0, 6)
	Volcano.warning(view, 1606.0, -27.0, 0.4, 3)
	Scenery.arrow_sign(view, 866.0, -22.5, -0.7)
	Scenery.crowd(view, 1724.0, 1800.0, 1)
	Scenery.crowd(view, 1764.0, 1800.0, -1)
	Scenery.crowd(view, 40.0, 78.0, 1)
	# Steam is gathered by the stretch, so that what is out of sight costs nothing.
	var near := {}
	for v: Array in puffs:
		var key := Vector2i(floori(v[0].x / 90.0), floori(v[0].z / 90.0))
		if not near.has(key):
			near[key] = []
		near[key].append(v)
	for key: Vector2i in near:
		Volcano.steam(view, near[key])
