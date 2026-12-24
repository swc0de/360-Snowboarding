class_name Snowfall
extends MultiMeshInstance3D
## Falling snow. Positions are computed on the graphics card.

var _mat: ShaderMaterial


func _init(flakes := 420) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	mm.mesh = quad
	mm.instance_count = flakes
	for i in flakes:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(randf(), randf(), randf())))
	multimesh = mm
	_mat = Materials.shader("snowfall")
	_mat.set_shader_parameter("puff", Textures.get_tex("puff"))
	_mat.render_priority = 5
	material_override = _mat
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)


func set_size(k: float) -> void:
	_mat.set_shader_parameter("flake", k)


func set_wind(v: Vector3) -> void:
	_mat.set_shader_parameter("wind", v)


func set_view_velocity(v: Vector3) -> void:
	_mat.set_shader_parameter("eye_velocity", v)


## How many of the flakes are volcanic ash, 0 to 1.
func set_ash(share: float) -> void:
	_mat.set_shader_parameter("ash", share)
