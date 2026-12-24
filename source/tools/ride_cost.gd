extends SceneTree
## Dev only. The most triangles and draw calls in view over a whole ride, riders
## and spray included. tools/slope_shots.gd counts the hill alone.
## xvfb-run godot --path . --fixed-fps 6 --script res://tools/ride_cost.gd -- COURSE MODE [duo] --demo

const LIMIT := 130000

var _most := Vector2i.ZERO
var _where := Vector2i.ZERO
var _over := 0
var _n := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	Session.course = args[0]
	Session.mode = args[1].to_int() as Session.Mode
	Session.duo = "duo" in args
	if Session.mode == Session.Mode.CHAMPIONSHIP:
		Championship.begin()
	change_scene_to_file("res://src/core/main.tscn")


func _process(_dt: float) -> bool:
	if current_scene == null or current_scene.get("race") == null:
		return false
	_n += 1
	var cost := Vector2i.ZERO
	for s: Seat in current_scene.seats:
		s.world.size = Vector2i(256, 144)      # the count does not depend on it
		var id := s.world.get_viewport_rid()
		cost.x += RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		cost.y += RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	if _n < 6:
		return false
	var s := int(current_scene.rider.progress.x)
	if cost.x > _most.x:
		_most.x = cost.x
		_where.x = s
	if cost.y > _most.y:
		_most.y = cost.y
		_where.y = s
	_over += 1 if cost.x > LIMIT else 0
	if current_scene._phase < 2 and _n < 900:
		return false
	print("%s %s  most: %d triangles at %d m, %d draw calls at %d m, over the limit in %d frames of %d" % [Session.course, Session.MODES[Session.mode].key, _most.x, _where.x, _most.y, _where.y, _over, _n])
	return true
