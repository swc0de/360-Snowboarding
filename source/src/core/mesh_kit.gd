class_name MeshKit
extends RefCounted
## Builds low-poly meshes with vertex colours. Smooth normals by default,
## which gives the rounded shading of period hardware.

var verts := PackedVector3Array()
var normals := PackedVector3Array()   ## Worked out by `surface`, from the faces.
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var indices := PackedInt32Array()
var uv_rect := Rect2(0, 0, 1, 1)  ## Part of the texture new geometry is mapped to.
var bones := PackedInt32Array()     ## Four per vertex, only filled by `body`.
var weights := PackedFloat32Array()
var fixed := {}                   ## Vertex -> normal, where it should not follow the faces.
var _seams := PackedInt32Array()  ## Vertex pairs that share a normal across a texture seam.


func triangles() -> int:
	return indices.size() / 3


func vert(p: Vector3, c: Color, uv := Vector2.ZERO) -> int:
	verts.append(p)
	colors.append(c)
	uvs.append(uv_rect.position + uv * uv_rect.size)
	return verts.size() - 1


func tri(a: int, b: int, c: int) -> void:
	indices.append(a)      # one by one: no array to make, and it is called a great deal
	indices.append(b)
	indices.append(c)


## A flat four-sided face with its own vertices, so its edges stay hard.
## Corners run clockwise seen from the front.
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var i := vert(a, col, Vector2(0, 0))
	vert(b, col, Vector2(1, 0))
	vert(c, col, Vector2(1, 1))
	vert(d, col, Vector2(0, 1))
	tri(i, i + 1, i + 2)
	tri(i, i + 2, i + 3)


## A flat sheet cut into a grid, so light can fall off across it. `across` runs
## to the right and `down` towards the bottom, seen from the front.
func sheet(at: Vector3, across: Vector3, down: Vector3, nx: int, ny: int, col: Color, tiles := Vector2.ONE) -> void:
	var first := verts.size()
	for j in ny + 1:
		for i in nx + 1:
			var uv := Vector2(float(i) / nx, float(j) / ny)
			vert(at + across * uv.x + down * uv.y, col, uv * tiles)
	for j in ny:
		for i in nx:
			var a := first + j * (nx + 1) + i
			tri(a, a + 1, a + nx + 2)
			tri(a, a + nx + 2, a + nx + 1)


func box(center: Vector3, size: Vector3, col: Color, basis := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for y: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(center + basis * Vector3(q.x * h.x, y * h.y, q.y * h.z))
	face(p[4], p[5], p[6], p[7], col)  # top
	face(p[3], p[2], p[1], p[0], col)  # bottom
	face(p[5], p[4], p[0], p[1], col)  # -z
	face(p[7], p[6], p[2], p[3], col)  # +z
	face(p[4], p[7], p[3], p[0], col)  # -x
	face(p[6], p[5], p[1], p[2], col)  # +x


## Skins a tube through rings. Each ring is [centre, radius x, radius z, colour].
## Rings must run from top (high y) to bottom unless `flip` is set.
## The texture wraps once round, starting at +X and going towards +Z.
func loft(rings: Array, sides: int, cap_top := true, cap_bottom := true, turn := 0.0, flip := false) -> void:
	var first := verts.size()
	var row := sides + 1
	for r: Array in rings:
		var center: Vector3 = r[0]
		var v := inverse_lerp((rings[0][0] as Vector3).y, (rings[-1][0] as Vector3).y, center.y)
		for i in row:
			var a := TAU * (i + turn) / sides
			vert(center + Vector3(cos(a) * r[1], 0, sin(a) * r[2]), r[3], Vector2(float(i) / sides, v))
		_seams.append_array([verts.size() - row, verts.size() - 1])
	for k in rings.size() - 1:
		for i in sides:
			var a := first + k * row + i
			var b := a + 1
			var c := a + row
			var d := b + row
			if flip:
				_quad(a, b, d, c)
			else:
				_quad(a, c, d, b)
	if cap_top:
		_cap(first, rings[0], sides, not flip)
	if cap_bottom:
		_cap(first + (rings.size() - 1) * row, rings[-1], sides, flip)


## Like `loft`, for bodies. Each ring is [centre, front, back, side, colour, w]:
## how far it reaches forwards (+X), backwards and to each side, and how much of
## it follows bone 0, the rest following bone 1. `square` under 1 flattens the
## curve towards a box, which reads as muscle and cloth rather than pipe.
func body(rings: Array, sides: int, square := 0.85, cap_top := true, cap_bottom := false) -> void:
	var first := verts.size()
	var row := sides + 1
	for r: Array in rings:
		var center: Vector3 = r[0]
		var v := inverse_lerp((rings[0][0] as Vector3).y, (rings[-1][0] as Vector3).y, center.y)
		for i in row:
			var a := TAU * i / sides
			var x := signf(cos(a)) * pow(absf(cos(a)), square)
			var z := signf(sin(a)) * pow(absf(sin(a)), square)
			vert(center + Vector3(x * (r[1] if x > 0.0 else r[2]), 0, z * r[3]), r[4], Vector2(float(i) / sides, v))
			bones.append_array([0, 1, 0, 0])
			weights.append_array([r[5], 1.0 - r[5], 0.0, 0.0])
		_seams.append_array([verts.size() - row, verts.size() - 1])
	for k in rings.size() - 1:
		for i in sides:
			var a := first + k * row + i
			_quad(a, a + row, a + row + 1, a + 1)
	if cap_top:
		_cap(first, rings[0], sides, true)
	if cap_bottom:
		_cap(first + (rings.size() - 1) * row, rings[-1], sides, false)


## Everything added since the last `body` follows one bone only.
func follow(bone: int) -> void:
	while weights.size() < verts.size() * 4:
		bones.append_array([0, 1, 0, 0])
		weights.append_array([1.0, 0.0, 0.0, 0.0] if bone == 0 else [0.0, 1.0, 0.0, 0.0])


func _quad(a: int, b: int, c: int, d: int) -> void:
	tri(a, b, c)
	tri(a, c, d)


func _cap(start: int, ring: Array, sides: int, up: bool) -> void:
	for i in range(1, sides - 1):
		if up:
			tri(start, start + i, start + i + 1)
		else:
			tri(start, start + i + 1, start + i)


## Adds another kit's geometry, transformed.
func append(other: MeshKit, xf := Transform3D.IDENTITY) -> void:
	var base := verts.size()
	verts.append_array(xf * other.verts)
	colors.append_array(other.colors)
	uvs.append_array(other.uvs)
	for i in other._seams:
		_seams.append(base + i)
	for i: int in other.fixed:
		fixed[base + i] = xf.basis * (other.fixed[i] as Vector3)
	var more := other.indices.duplicate()
	if xf.basis.determinant() < 0.0:
		for i in range(0, more.size(), 3):
			var b := more[i + 1]
			more[i + 1] = more[i + 2]
			more[i + 2] = b
	for i in more.size():
		more[i] += base
	indices.append_array(more)


## Meshes store colour in 8 bits, so anything brighter than 1 is cut off. With
## `bright` set, such a colour is scaled to fit and how far it went over is kept
## in UV2.x, for shaders that multiply by COLOR.rgb * (1.0 + UV2.x). The hut and
## everything on the slopes use it. Riders are tuned to being cut off.
func build(bright := false) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface(bright))
	return mesh


## The arrays `build` makes a mesh of. Safe to work out on another thread.
func surface(bright := false) -> Array:
	normals.resize(verts.size())
	normals.fill(Vector3.ZERO)
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i + 1]
		var c := indices[i + 2]
		# Godot's front faces wind clockwise.
		var n := (verts[c] - verts[a]).cross(verts[b] - verts[a])
		normals[a] += n
		normals[b] += n
		normals[c] += n
	for i in range(0, _seams.size(), 2):
		var both := normals[_seams[i]] + normals[_seams[i + 1]]
		normals[_seams[i]] = both
		normals[_seams[i + 1]] = both
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 1e-12 else Vector3.UP
	for i: int in fixed:
		normals[i] = fixed[i]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	if bright:
		_keep_bright(arrays)
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	if bones.size() == verts.size() * 4:
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	return arrays


## Moves whatever is over 1 out of the colours and into UV2, if there is any.
func _keep_bright(arrays: Array) -> void:
	var over := PackedVector2Array()
	var fitted := colors.duplicate()
	for i in colors.size():
		var c := colors[i]
		var top := maxf(c.r, maxf(c.g, c.b))
		if top <= 1.0:
			continue
		if over.is_empty():
			over.resize(colors.size())
		over[i] = Vector2(top - 1.0, 0.0)
		fitted[i] = Color(c.r / top, c.g / top, c.b / top, c.a)
	if not over.is_empty():
		arrays[Mesh.ARRAY_COLOR] = fitted
		arrays[Mesh.ARRAY_TEX_UV2] = over
