class_name Materials
extends RefCounted
## Shared materials.

static var _cache := {}


static func shader(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/shaders/%s.gdshader" % name)
	return m


static func prop(glow := 0.0, fill := 0.0) -> ShaderMaterial:
	var key := "prop%.2f/%.2f" % [glow, fill]
	if not _cache.has(key):
		var m := shader("prop")
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("fill", fill)
		_cache[key] = m
	return _cache[key]


## A prop with its own painted texture.
static func textured(tex: Texture2D, fill := 0.0) -> ShaderMaterial:
	var m := shader("prop")
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("fill", fill)
	return m


static func shader_tex(name: String, tex: Texture2D) -> ShaderMaterial:
	var m := shader(name)
	m.set_shader_parameter("tex", tex)
	return m
