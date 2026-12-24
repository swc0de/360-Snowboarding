class_name Portrait
extends RefCounted
## Takes pictures of small meshes, level and from the front, to put on cards.
## Works on plain arrays, so it can run on any thread.


## `tex` is a square RGBA picture, `side` pixels across. `px` is pixels to a metre
## and `foot` the row that lies on the ground. `skip` is a part of the texture to
## leave out. With `round_off`, faces turned to the right are shaded.
static func take(k: MeshKit, tex: PackedByteArray, side: int, size: Vector2i, px: float, foot: int, skip := Rect2(), round_off := 0.0, blank := Color(0.10, 0.13, 0.13)) -> Image:
	var w := size.x
	var h := size.y
	var out := PackedByteArray()
	out.resize(w * h * 4)
	for i in w * h:
		out[i * 4] = blank.r8
		out[i * 4 + 1] = blank.g8
		out[i * 4 + 2] = blank.b8
	var depth := PackedFloat32Array()
	depth.resize(w * h)
	depth.fill(-1e9)
	for t in range(0, k.indices.size(), 3):
		var a := k.indices[t]
		var b := k.indices[t + 1]
		var c := k.indices[t + 2]
		if skip.has_point(k.uvs[a]):
			continue
		var pa := k.verts[a]
		var pb := k.verts[b]
		var pc := k.verts[c]
		var ax := w * 0.5 + pa.x * px
		var ay := foot - pa.y * px
		var bx := w * 0.5 + pb.x * px
		var by := foot - pb.y * px
		var cx := w * 0.5 + pc.x * px
		var cy := foot - pc.y * px
		var area := (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
		if absf(area) < 0.05:
			continue
		var turn := 0.97 if area > 0.0 else 0.42       # seen from behind it is an underside
		if round_off > 0.0:
			if area < 0.0:
				continue
			turn = 1.0 - round_off * clampf(0.5 + 0.7 * (pc - pa).cross(pb - pa).normalized().x, 0.0, 1.0)
		var ca := k.colors[a] * turn
		var cb := k.colors[b] * turn
		var cc := k.colors[c] * turn
		var ua := k.uvs[a]
		var ub := k.uvs[b]
		var uc := k.uvs[c]
		for y in range(maxi(floori(minf(ay, minf(by, cy))), 0), mini(ceili(maxf(ay, maxf(by, cy))) + 1, h)):
			for x in range(maxi(floori(minf(ax, minf(bx, cx))), 0), mini(ceili(maxf(ax, maxf(bx, cx))) + 1, w)):
				var fx := x + 0.5
				var fy := y + 0.5
				var kb := ((fx - ax) * (cy - ay) - (fy - ay) * (cx - ax)) / area
				var kc := ((bx - ax) * (fy - ay) - (by - ay) * (fx - ax)) / area
				var ka := 1.0 - kb - kc
				if ka < 0.0 or kb < 0.0 or kc < 0.0:
					continue
				var z := pa.z * ka + pb.z * kb + pc.z * kc
				var at := y * w + x
				if z <= depth[at]:
					continue
				var uv := ua * ka + ub * kb + uc * kc
				var q := (clampi(int(uv.y * side), 0, side - 1) * side + clampi(int(uv.x * side), 0, side - 1)) * 4
				if tex[q + 3] < 110:
					continue
				depth[at] = z
				at *= 4
				out[at] = mini(int(tex[q] * (ca.r * ka + cb.r * kb + cc.r * kc)), 255)
				out[at + 1] = mini(int(tex[q + 1] * (ca.g * ka + cb.g * kb + cc.g * kc)), 255)
				out[at + 2] = mini(int(tex[q + 2] * (ca.b * ka + cb.b * kb + cc.b * kc)), 255)
				out[at + 3] = 255
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out)
