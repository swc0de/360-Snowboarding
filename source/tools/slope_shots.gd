extends SceneTree
## Dev only. Photographs every hill from fixed places, so that two versions can
## be compared, and counts what a rider's view costs to draw.
## godot --path . --fixed-fps 30 --resolution 1024x576 --script res://tools/slope_shots.gd -- [course ...] [out=/dir] [lines=240] [only=NAME] [at=S,U,H:S,U,H] [cost] [versus]
## `cost` rides the whole hill at rider height instead, and prints the build time, the most triangles and the most draw calls.

## name, where to stand (s, u, metres above the snow), what to look at (the same), field of view.
const SPOTS := {
	"emberwood": [
		["start", Vector3(8, 4, 4.0), Vector3(40, -5, 2.0), 62],
		["landmark", Vector3(1318, 2, 4.0), Vector3(1365, 0, 12.0), 66],
		["close", Vector3(258, 16, 2.4), Vector3(270, 27, 1.6), 58],
		["down", Vector3(400, 0, 4.0), Vector3(470, 0, 0.0), 62],
		["bridge", Vector3(296, 2, 3.0), Vector3(330, 0, 7.0), 62],
		["hut", Vector3(37, -9, 2.6), Vector3(25, -19, 2.6), 62],
		["trees", Vector3(210, -14, 2.2), Vector3(226, -34, 3.0), 58],
		["tower", Vector3(540, -14, 3.0), Vector3(566, -33, 7.0), 60],
		["creek", Vector3(470, 4, 3.0), Vector3(492, -14, 0.0), 62],
	],
	"lanternfall": [
		["start", Vector3(10, 3, 4.0), Vector3(50, 0, 2.5), 62],
		["landmark", Vector3(606, -6, 3.0), Vector3(652, 21, 16.0), 68],
		["close", Vector3(250, 0, 2.2), Vector3(262, 18, 3.0), 62],
		["down", Vector3(505, 3, 5.0), Vector3(620, 0, 6.0), 58],
		["roofs", Vector3(772, -22, 5.0), Vector3(830, -27, 0.5), 62],
		["roofs_side", Vector3(800, 4, 2.4), Vector3(825, -24, 3.0), 62],
		["square", Vector3(628, 10, 2.4), Vector3(668, -14, 4.0), 64],
	],
	"glassthroat": [
		["start", Vector3(12, 2, 4.0), Vector3(50, 4, 2.0), 62],
		["landmark", Vector3(1132, 2, 3.5), Vector3(1176, 0, 11.0), 66],
		["close", Vector3(262, 3, 2.4), Vector3(272, -14, 5.0), 62],
		["down", Vector3(640, 3, 5.0), Vector3(760, 0, 5.0), 58],
		["wall", Vector3(330, -5, 2.4), Vector3(345, 24, 6.0), 62],
		["river", Vector3(300, 6, 2.6), Vector3(325, 0, 0.0), 60],
		["shards", Vector3(364, 0, 2.0), Vector3(386, 8, 1.0), 60],
	],
	"kilowatt": [
		["start", Vector3(10, 3, 4.0), Vector3(56, 0, 2.5), 62],
		["landmark", Vector3(882, 2, 4.0), Vector3(948, 0, 8.0), 60],
		["close", Vector3(368, 12, 2.6), Vector3(376, 26, 7.0), 66],
		["down", Vector3(500, 2, 4.0), Vector3(600, 0, 1.0), 60],
		["inside", Vector3(938, -2, 2.6), Vector3(960, 6, 4.0), 68],
		["pylon", Vector3(620, -16, 3.0), Vector3(655, -38, 9.0), 64],
		["station_side", Vector3(915, -30, 5.0), Vector3(948, -10, 7.0), 64],
	],
	"whiteroom": [
		["start", Vector3(10, 3, 4.0), Vector3(50, 0, 2.0), 62],
		["landmark", Vector3(960, 4, 3.5), Vector3(1000, 34, 6.0), 66],
		["close", Vector3(108, -14, 2.6), Vector3(130, -30, 5.0), 62],
		["down", Vector3(400, 0, 4.0), Vector3(450, 0, 0.0), 62],
		["beacon", Vector3(54, 13, 2.2), Vector3(60, 21, 2.6), 60],
		["dome_close", Vector3(985, 10, 2.4), Vector3(1000, 34, 5.0), 66],
	],
	"blackvent": [
		["start", Vector3(10, 3, 4.0), Vector3(60, -4, 2.0), 62],
		["jump", Vector3(166, 1, 3.0), Vector3(200, 3, 0.5), 62],
		["weave", Vector3(400, 0, 3.0), Vector3(460, 0, 2.0), 62],
		["field", Vector3(676, 0, 3.0), Vector3(740, 0, 1.0), 66],
		["shortcut", Vector3(846, -8, 4.0), Vector3(920, -20, 3.0), 62],
		["landmark", Vector3(1246, 2, 3.5), Vector3(1312, 0, 11.0), 66],
		["channel", Vector3(1372, 0, 3.0), Vector3(1430, 0, 2.0), 66],
		["finish", Vector3(1690, 6, 3.5), Vector3(1770, -8, 3.0), 62],
	],
	"deadlode": [
		["start", Vector3(8, 4, 4.0), Vector3(60, -4, 3.0), 62],
		["jump", Vector3(170, 1, 3.0), Vector3(262, 0, 6.0), 62],
		["quarry", Vector3(400, -2, 3.0), Vector3(460, 2, 2.0), 66],
		["shortcut", Vector3(690, 8, 4.0), Vector3(790, 20, 3.0), 62],
		["trestle", Vector3(806, 4, 4.0), Vector3(862, 28, 3.0), 62],
		["landmark", Vector3(1016, 0, 5.0), Vector3(1086, 0, 7.0), 66],
		["mill", Vector3(1096, 0, 3.0), Vector3(1150, 0, 3.0), 70],
		["street", Vector3(1212, -2, 3.0), Vector3(1280, 2, 3.0), 66],
		["finish", Vector3(1646, 0, 5.0), Vector3(1720, 10, 2.0), 62],
	],
	"wreckwater": [
		["start", Vector3(8, 4, 4.0), Vector3(60, -3, 3.0), 62],
		["jump", Vector3(160, 1, 3.0), Vector3(215, -4, 0.0), 62],
		["headland", Vector3(300, 4, 3.5), Vector3(372, -22, -2.0), 66],
		["village", Vector3(560, 0, 3.0), Vector3(620, 4, 2.5), 62],
		["shortcut", Vector3(824, -9, 4.0), Vector3(910, -24, 4.0), 62],
		["ship", Vector3(960, 4, 3.0), Vector3(1020, -20, 5.0), 66],
		["landmark", Vector3(1108, -2, 3.0), Vector3(1180, 6, 5.0), 66],
		["harbour", Vector3(1400, 0, 3.5), Vector3(1470, 8, 2.0), 62],
		["finish", Vector3(1650, 0, 5.0), Vector3(1740, 6, 2.0), 62],
	],
	"scrapyard": [
		["start", Vector3(14, 3, 4.0), Vector3(60, 0, 2.0), 62],
		["landmark", Vector3(905, -8, 3.5), Vector3(935, -33, 2.0), 64],
		["close", Vector3(918, 20, 2.6), Vector3(926, 33, 2.0), 62],
		["down", Vector3(470, 0, 6.0), Vector3(600, 0, 1.0), 60],
		["pipe", Vector3(540, 3, 2.0), Vector3(560, -11, 4.0), 64],
		["buried", Vector3(1040, 12, 5.0), Vector3(1078, 0, 1.0), 60],
	],
	"proving": [
		["start", Vector3(10, 3, 4.0), Vector3(50, 0, 2.0), 62],
		["landmark", Vector3(880, 0, 4.0), Vector3(912, 0, 2.0), 62],
		["close", Vector3(220, 16, 2.2), Vector3(236, 32, 2.0), 60],
		["down", Vector3(60, 3, 6.0), Vector3(200, 0, 0.0), 60],
		["ramp", Vector3(140, -3, 2.2), Vector3(156, -10, 1.0), 60],
		["finish", Vector3(1225, 6, 3.0), Vector3(1262, 0, 4.0), 62],
	],
}

var _todo: Array[String] = []
var _out := "user://"
var _only := ""
var _lines := 420
var _cost := false
var _versus := false
var _at := []
var _game: Node
var _shots: Array = []
var _n := 0
var _build := 0.0
var _most := Vector2i.ZERO
var _where := Vector2i.ZERO


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a in SPOTS:
			_todo.append(a)
		elif a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5)
		elif a.begins_with("lines="):
			_lines = a.substr(6).to_int()
		elif a.begins_with("at="):
			for p in a.substr(3).split(":"):
				var f := p.split_floats(",")
				_at.append(Vector3(f[0], f[1], f[2]))
	_cost = "cost" in OS.get_cmdline_user_args()
	_versus = "versus" in OS.get_cmdline_user_args()
	if _todo.is_empty():
		_todo.assign(SPOTS.keys())


func _process(_dt: float) -> bool:
	_n += 1
	if _game == null:
		if _todo.is_empty():
			return true
		_open(_todo[0])
		return false
	for s: Seat in _game.seats:
		s.hud_screen.visible = false
		s.world.size = Vector2i(roundi(_lines * 16.0 / 9.0), _lines)
	for v: RiderView in _game._views:
		v.visible = false
	if _n < 6:
		return false
	_game.set_process(false)
	_game.set_physics_process(false)
	# Two frames for each: one to move the cameras, one to draw.
	if _n % 2 == 0:
		if _shots.is_empty():
			_close()
			return false
		var shot: Array = _shots[0]
		for s: Seat in _game.seats:
			s.camera.fov = shot[3]
			s.camera.look_at_from_position(_spot(shot[1]), _spot(shot[2]))
	elif _n > 7:
		_take(_shots.pop_front())
	return false


func _open(course: String) -> void:
	Session.mode = Session.Mode.VERSUS if _versus else Session.Mode.TIME
	Session.alone = not _versus
	Session.course = course
	var began := Time.get_ticks_usec()
	var field := TerrainField.new()
	field.build(Courses.make(course))
	var ground := Time.get_ticks_usec()
	if _cost:
		# Built once by itself, with nothing painted yet, as a player first meets it.
		var view := CourseView.new()
		root.add_child(view)
		view.setup(field)
		_build = (Time.get_ticks_usec() - ground) / 1e6
		view.free()
		print("%s  ground %.2f s  scenery %.2f s" % [course, (ground - began) / 1e6, _build])
	_game = (load("res://src/core/main.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	_n = 0
	_most = Vector2i.ZERO
	_shots.clear()
	if _cost:
		var s := 8.0
		while s < field.course.finish_s:
			_shots.append(["s%d" % s, Vector3(s, 0, 2.6), Vector3(s + 14.0, 0, 1.4), 74])
			s += 24.0
		for spot: Array in SPOTS[course]:
			_shots.append(spot)
	elif _at.size() == 2:
		_shots.append(["at", _at[0], _at[1], 62])
	else:
		for spot: Array in SPOTS[course]:
			if _only == "" or spot[0] in _only.split(","):
				_shots.append(spot)


func _spot(p: Vector3) -> Vector3:
	var field: TerrainField = _game.field
	var xz := field.course.to_world_xz(p.x, p.y)
	return Vector3(xz.x, field.height(xz.x, xz.y) + p.z, xz.y)


func _take(shot: Array) -> void:
	var cost := Vector2i.ZERO
	for s: Seat in _game.seats:
		var id: RID = s.world.get_viewport_rid()
		cost.x += RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		cost.y += RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	if cost.x > _most.x:
		_most.x = cost.x
		_where.x = int(shot[1].x)
	if cost.y > _most.y:
		_most.y = cost.y
		_where.y = int(shot[1].x)
	if _cost:
		return
	var file := "%s/%s_%s.png" % [_out, _todo[0], shot[0]]
	_game.seats[0].world.get_texture().get_image().save_png(file)
	print("%s  %d triangles  %d draw calls" % [file.get_file(), cost.x, cost.y])


func _close() -> void:
	if _cost:
		print("%s  most: %d triangles at %d m, %d draw calls at %d m%s" % [_todo[0], _most.x, _where.x, _most.y, _where.y, "  (split screen, both halves)" if _versus else ""])
		print("%s  in all: %d triangles" % [_todo[0], _all(_game.view)])
	_todo.pop_front()
	_game.free()
	_game = null


## Every triangle on the hill, near or far.
func _all(node: Node) -> int:
	var sum := 0
	for c in node.get_children():
		if c is MeshInstance3D and c.mesh is ArrayMesh:
			sum += c.mesh.surface_get_array_index_len(0) / 3
		elif c is MultiMeshInstance3D and c.multimesh.mesh is ArrayMesh:
			sum += c.multimesh.mesh.surface_get_array_index_len(0) / 3 * c.multimesh.instance_count
		sum += _all(c)
	return sum
