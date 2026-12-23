class_name MeshKit
extends RefCounted
## Builds low-poly meshes with vertex colours. Smooth normals by default,
## which gives the rounded shading of period hardware.

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var indices := PackedInt32Array()
var uv_rect := Rect2(0, 0, 1, 1)  ## Part of the texture new geometry is mapped to.
var _seams := PackedInt32Array()  ## Vertex pairs that share a normal across a texture seam.


func triangles() -> int:
	return indices.size() / 3


func vert(p: Vector3, c: Color, uv := Vector2.ZERO) -> int:
	verts.append(p)
	colors.append(c)
	uvs.append(uv_rect.position + uv * uv_rect.size)
	normals.append(Vector3.ZERO)
	return verts.size() - 1


func tri(a: int, b: int, c: int) -> void:
	indices.append_array([a, b, c])


## A flat four-sided face with its own vertices, so its edges stay hard.
## Corners run clockwise seen from the front.
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var i := vert(a, col, Vector2(0, 0))
	vert(b, col, Vector2(1, 0))
	vert(c, col, Vector2(1, 1))
	vert(d, col, Vector2(0, 1))
	tri(i, i + 1, i + 2)
	tri(i, i + 2, i + 3)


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
	for i in other.verts.size():
		vert(xf * other.verts[i], other.colors[i])
		uvs[-1] = other.uvs[i]
	for i in other._seams:
		_seams.append(base + i)
	var mirrored := xf.basis.determinant() < 0.0
	for i in range(0, other.indices.size(), 3):
		if mirrored:
			tri(base + other.indices[i], base + other.indices[i + 2], base + other.indices[i + 1])
		else:
			tri(base + other.indices[i], base + other.indices[i + 1], base + other.indices[i + 2])


func build() -> ArrayMesh:
	for i in normals.size():
		normals[i] = Vector3.ZERO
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
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
