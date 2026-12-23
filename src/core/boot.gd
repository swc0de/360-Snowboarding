extends Node2D
## Shows the course name while the mountain is built, then hands over to the game.

const LINES := 240.0

var _frames := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for a in OS.get_cmdline_user_args():
		if a.begins_with("course=") and not Courses.chosen:
			Courses.current = a.substr(7)
	Courses.chosen = true


func _draw() -> void:
	var view := get_viewport_rect().size
	var k := view.y / LINES
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.05, 0.08, 0.17))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
	var w := view.x / k
	draw_colored_polygon(PackedVector2Array([Vector2(0, 96), Vector2(w * 0.72, 96), Vector2(w * 0.72 - 20, 140), Vector2(0, 140)]), Color(0.88, 0.38, 0.08))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.72 + 6, 96), Vector2(w * 0.72 + 22, 96), Vector2(w * 0.72 + 2, 140), Vector2(w * 0.72 - 14, 140)]), Color(0.16, 0.30, 0.66))
	var course := Courses.titles(Courses.current)
	BitFont.draw(self, Vector2(26, 100), course[0], BitFont.LARGE, BitFont.SNOW)
	BitFont.draw(self, Vector2(26, 123), course[1], BitFont.MED, BitFont.SNOW)
	BitFont.draw(self, Vector2(w - 16, 218), "LOADING", BitFont.MED, BitFont.FROST, 1.0)


func _process(_dt: float) -> void:
	_frames += 1
	if _frames == 3:  # the card is on screen by now
		get_tree().change_scene_to_file("res://src/core/main.tscn")
