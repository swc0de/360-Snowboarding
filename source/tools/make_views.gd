extends SceneTree
## Dev only. Photographs each course for the hut window, and saves them small.
## godot --path . --fixed-fps 30 --resolution 1024x576 --script res://tools/make_views.gd -- [course] [out=/dir]

## Where to stand (s, u, height above the snow) and what to look at (s, u, height).
const SPOTS := {
	"emberwood": [Vector3(1303, 3, 5.0), Vector3(1365, 0, 9.0)],
	"lanternfall": [Vector3(505, 3, 5.5), Vector3(620, 0, 8.0)],
	"glassthroat": [Vector3(640, 3, 6.0), Vector3(760, 0, 8.0)],
	"kilowatt": [Vector3(873, 3, 6.0), Vector3(948, 0, 7.0)],
	"whiteroom": [Vector3(960, 3, 5.0), Vector3(1060, 0, 6.0)],
	"blackvent": [Vector3(1240, 3, 5.0), Vector3(1312, 0, 11.0)],
	"deadlode": [Vector3(1006, 2, 6.0), Vector3(1086, 0, 8.0)],
	"wreckwater": [Vector3(1092, 0, 5.0), Vector3(1160, 12, 7.0)],
	"scrapyard": [Vector3(500, 0, 9.0), Vector3(640, 0, 1.0)],
	"proving": [Vector3(60, 3, 7.0), Vector3(200, 0, 0.0)],
}

var _todo: Array = SPOTS.keys()
var _out := "res://art/views"
var _game: Node
var _n := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a in SPOTS:
			_todo = [a]
		elif a.begins_with("out="):
			_out = a.substr(4)


func _process(_dt: float) -> bool:
	_n += 1
	if _game == null:
		if _todo.is_empty():
			return true
		Session.mode = Session.Mode.TIME
		Session.alone = true
		Session.course = _todo[0]
		_game = (load("res://src/core/main.tscn") as PackedScene).instantiate()
		root.add_child(_game)
		_n = 0
		return false
	var seat: Seat = _game.seats[0]
	seat.hud_screen.visible = false
	seat.view.visible = false
	if _n == 8:
		var field: TerrainField = _game.field
		var at := func(p: Vector3) -> Vector3:
			var xz := field.course.to_world_xz(p.x, p.y)
			return Vector3(xz.x, field.height(xz.x, xz.y) + p.z, xz.y)
		seat.camera.fov = 58.0
		seat.camera.look_at_from_position(at.call(SPOTS[_todo[0]][0]), at.call(SPOTS[_todo[0]][1]))
		_game.set_process(false)
		_game.set_physics_process(false)
	elif _n == 14:
		var img := root.get_texture().get_image()
		img.resize(256, 144, Image.INTERPOLATE_LANCZOS)
		img.save_png("%s/%s.png" % [_out, _todo.pop_front()])
		_game.free()
		_game = null
	return false
