extends Node2D
## Shows the course name while the mountain is built, then hands over to the game.

const LINES := 240.0

var _frames := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Session.settle()


func _draw() -> void:
	var view := get_viewport_rect().size
	var k := view.y / LINES
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.05, 0.08, 0.17))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
	var w := view.x / k
	draw_colored_polygon(PackedVector2Array([Vector2(0, 100), Vector2(w * 0.6, 100), Vector2(w * 0.6 - 15, 134), Vector2(0, 134)]), Color(0.88, 0.38, 0.08))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.6 + 5, 100), Vector2(w * 0.6 + 17, 100), Vector2(w * 0.6 + 2, 134), Vector2(w * 0.6 - 10, 134)]), Color(0.16, 0.30, 0.66))
	var course := Courses.titles(Session.course)
	SegFont.draw(self, Vector2(26, 100), course[0], SegFont.LARGE, SegFont.SNOW)
	SegFont.draw(self, Vector2(26, 120), Session.MODES[Session.mode].name + _round(), SegFont.MED, SegFont.SNOW)
	SegFont.draw(self, Vector2(w - 16, 218), "LOADING", SegFont.MED, SegFont.FROST, 1.0)


func _round() -> String:
	return "   RACE %d OF %d" % [Session.tour.ridden() + 1, Courses.RACES.size()] if Session.mode == Session.Mode.CHAMPIONSHIP and Session.tour else ""


func _process(_dt: float) -> void:
	_frames += 1
	if _frames == 3:  # the card is on screen by now
		Web.hold()
		get_tree().change_scene_to_file("res://src/core/main.tscn")
