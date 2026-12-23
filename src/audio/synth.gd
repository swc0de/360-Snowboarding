class_name Synth
extends RefCounted
## Builds every sound from noise and sine waves at start-up.

const RATE := 22050


static func _wav(data: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var peak := 0.001
	for v in data:
		peak = maxf(peak, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(data[i] / peak * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = data.size()
	return w


## Fold the tail over the head so the loop has no seam.
static func _seamless(d: PackedFloat32Array, fold: int) -> PackedFloat32Array:
	var n := d.size() - fold
	for i in fold:
		var t := float(i) / fold
		d[i] = d[i] * sqrt(t) + d[n + i] * sqrt(1.0 - t)
	d.resize(n)
	return d


## Band-limited noise loop. `low` and `high` are filter speeds from 0 to 1;
## `grain` roughens it with fast random level changes.
static func noise_loop(seconds: float, low: float, high: float, grain: float, grain_rate: float, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var fold := 2000
	var n := int(seconds * RATE) + fold
	var d := PackedFloat32Array()
	d.resize(n)
	var a := 0.0
	var a2 := 0.0
	var b := 0.0
	var g := 1.0
	var g_to := 1.0
	for i in n:
		a += (rng.randf_range(-1.0, 1.0) - a) * high
		a2 += (a - a2) * high
		b += (a2 - b) * low
		if rng.randf() < grain_rate:
			g_to = 1.0 - grain * rng.randf()
		g += (g_to - g) * 0.02
		d[i] = (a2 - b) * g
	return _wav(_seamless(d, fold), true)


## Ice: thin scrape with ringing, glassy partials.
static func ice_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var fold := 2000
	var n := RATE + fold
	var d := PackedFloat32Array()
	d.resize(n)
	var freq := [2350.0, 3170.0, 4480.0]
	var y1 := [0.0, 0.0, 0.0]
	var y2 := [0.0, 0.0, 0.0]
	for i in n:
		var x := rng.randf_range(-1.0, 1.0)
		var hit := x * (3.0 if rng.randf() < 0.004 else 0.25)
		var sum := x * 0.10
		for k in 3:
			var r := 0.985
			var y: float = hit + 2.0 * r * cos(TAU * freq[k] / RATE) * y1[k] - r * r * y2[k]
			y2[k] = y1[k]
			y1[k] = y
			sum += y * 0.10
		d[i] = sum
	return _wav(_seamless(d, fold), true)


## Falling sine body plus a filtered noise slap.
static func thud(seconds: float, pitch: float, drop: float, noise: float, tone: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pitch * 10.0)
	var n := int(seconds * RATE)
	var d := PackedFloat32Array()
	d.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * (pitch * exp(-t * drop) + 32.0) / RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * tone
		d[i] = (sin(phase) * exp(-t * 9.0) + lp * noise * exp(-t * 14.0)) * minf(t * 900.0, 1.0)
	return _wav(d, false)


## Short pitched blip for countdown and checkpoints.
static func blip(pitch: float, seconds: float) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := minf(t * 300.0, 1.0) * exp(-t * 5.0 / seconds)
		d[i] = (sin(TAU * pitch * t + 1.6 * sin(TAU * pitch * 2.0 * t) * env)) * env
	return _wav(d, false)


## A log fire: a low murmur with dry snaps scattered over it.
static func fire_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var fold := 3000
	var n := int(4.5 * RATE) + fold
	var d := PackedFloat32Array()
	d.resize(n)
	var low := 0.0
	var snap := 0.0
	var fade := 0.99
	var bite := 0.4
	var hiss := 0.0
	for i in n:
		var white := rng.randf_range(-1.0, 1.0)
		low += (white - low) * 0.02
		if rng.randf() < 0.0005:
			snap = rng.randf_range(0.15, 1.0)
			fade = rng.randf_range(0.965, 0.994)
			bite = rng.randf_range(0.25, 0.8)
		snap *= fade
		hiss += (white - hiss) * bite
		d[i] = low * 0.9 * (0.8 + 0.2 * sin(i * 0.0011)) + hiss * snap * 0.8
	return _wav(_seamless(d, fold), true)
