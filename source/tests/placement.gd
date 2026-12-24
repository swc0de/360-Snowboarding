extends SceneTree
## The hill is the same hill, whatever it looks like: the ground, and every
## solid thing in the order it was put down, against what version 2.5 had.
## Anything solid that is new has to come after all of that, and stay clear of the riding.
## godot --headless --path . --script res://tests/placement.gd -- [write [course]]
## `write` alone writes them all down afresh; with a course, only that one.

const KEPT := "res://tests/placement.json"
## Slopes that have kept clear from the first: there everything solid is looked at.
const STRICT := ["blackvent", "deadlode", "wreckwater"]
const CLEAR := 3.0      ## Metres between the piste and anything solid that is new.


## Writes down each obstacle as it comes.
class Ledger extends TerrainField:
	var list: Array[Vector3] = []

	func add_obstacle(x: float, z: float, radius: float) -> void:
		list.append(Vector3(x, z, radius))
		super(x, z, radius)


func _initialize() -> void:
	var write := "write" in OS.get_cmdline_user_args()
	var one: String = OS.get_cmdline_user_args()[-1] if write else ""
	var kept: Dictionary = {} if one == "write" else JSON.parse_string(FileAccess.get_file_as_string(KEPT))
	var fails := 0
	for name: String in Courses.NAMES:
		if one != "" and one != "write" and one != name:
			continue
		var field := Ledger.new()
		field.build(Courses.make(name))
		var ground := field.heights.to_byte_array()
		ground.append_array(field.ice.to_byte_array())
		ground.append_array(field.powder.to_byte_array())
		var view := CourseView.new()
		root.add_child(view)
		view.setup(field)
		view.free()
		if write:
			kept[name] = {ground = _sum(ground), count = field.list.size(), solid = _sum(_bytes(field.list))}
			continue
		var was: Dictionary = kept[name]
		var old := int(was.count)
		var same_ground: bool = _sum(ground) == was.ground
		var same_solid: bool = field.list.size() >= old and _sum(_bytes(field.list.slice(0, old))) == was.solid
		var near := 0
		for o in field.list.slice(0 if name in STRICT else old):
			var p := Vector2(o.x, o.y)
			var at := field.course.to_course(p, field.course.nearest_index_global(p))
			if name in STRICT and is_equal_approx(o.z, 0.6) and (absf(at.x - field.course.start_s) < 8.0 or absf(at.x - field.course.finish_s) < 8.0):
				continue          # the start and finish arches straddle the piste everywhere
			if absf(at.y) - o.z < CourseDef.key_at(field.course.width_keys, at.x) + CLEAR or field.course.on_trail(at.x, at.y, CLEAR + o.z):
				near += 1
				print("     too close: s=%.0f u=%.1f r=%.1f" % [at.x, at.y, o.z])
		var ok := same_ground and same_solid and near == 0
		fails += 0 if ok else 1
		print("  %s %s  ground %s, %d solid things %s, %d new" % ["ok  " if ok else "FAIL", name, "same" if same_ground else "CHANGED", old, "same" if same_solid else "CHANGED", field.list.size() - old])
	if write:
		for name: String in kept:
			kept[name].count = int(kept[name].count)
		FileAccess.open(KEPT, FileAccess.WRITE).store_string(JSON.stringify(kept, "\t") + "\n")
	quit(1 if fails else 0)


func _bytes(list: Array[Vector3]) -> PackedByteArray:
	return PackedVector3Array(list).to_byte_array()


func _sum(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()
