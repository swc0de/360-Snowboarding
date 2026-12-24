class_name TourCard
extends Control
## The championship standings, over the whole window whether one or two ride.
## Laid out at 240 lines, like all lettering.

const LINES := 240
const INK := Sheet.INK

var tour: Tour
var pad := false
var fresh := false          ## The most points yet.
var age := 0.0
var _view := SubViewport.new()
var _out := TextureRect.new()
var _list := Control.new()


func _init(t: Tour) -> void:
	tour = t
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_view)
	_list.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_list.draw.connect(_paint)
	_view.add_child(_list)
	_out.texture = _view.get_texture()
	_out.material = Materials.shader("hud")
	_out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_out.stretch_mode = TextureRect.STRETCH_SCALE
	_out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_out)


func layout(area: Rect2) -> void:
	_view.size = Vector2i(roundi(LINES * SegFont.GRID * area.size.x / area.size.y), roundi(LINES * SegFont.GRID))
	_list.scale = Vector2.ONE * SegFont.GRID
	_list.size = Vector2(_view.size) / SegFont.GRID
	_out.position = area.position
	_out.size = area.size


func open() -> void:
	age = 0.0
	visible = true


func _process(dt: float) -> void:
	if visible:
		age += dt
		_list.queue_redraw()


func _text(x: float, y: float, text: String, style: Dictionary, ramp: Array[Color], align := 0.0) -> void:
	SegFont.draw(_list, Vector2(x, y), text, style, ramp, align)


func _slab(x: float, y: float, w: float, h: float, c: Color) -> void:
	var lean := h * 0.30
	_list.draw_colored_polygon(PackedVector2Array([Vector2(x + lean, y), Vector2(x + w + lean, y), Vector2(x + w, y + h), Vector2(x, y + h)]), c)


## What it all comes to, in a few words.
func headline() -> String:
	var table := tour.table()
	if not tour.over():
		return "%s LEADS" % table[0].label
	var humans := table.filter(func(l: Tour.Line) -> bool: return l.human)
	if humans.size() == 1:
		return "CHAMPION!" if table[0].human else "%s OVERALL" % Hud.ordinal(table.find(humans[0]) + 1)
	return "%s IS CHAMPION" % table[0].label


func _paint() -> void:
	var w := _list.size.x
	_list.draw_rect(Rect2(Vector2.ZERO, _list.size), Color(INK, 0.72 * minf(age / 0.2, 1.0)))
	var slide := -(1.0 - ease(minf(age / 0.2, 1.0), 0.35)) * w
	var races := Courses.RACES.size()
	var wide := SegFont.width("CHAMPIONSHIP", SegFont.MED)
	_slab(slide - 14, 13, wide + 36, 14, Sheet.ORANGE)
	_slab(slide + wide + 26, 13, 5, 14, Sheet.BLUE)
	_text(slide + 14, 14, "CHAMPIONSHIP", SegFont.MED, SegFont.SNOW)
	_text(w - 14 - slide, 16, "FINAL STANDINGS" if tour.over() else "AFTER RACE %d OF %d" % [tour.ridden(), races], SegFont.SMALL, SegFont.GOLD, 1.0)
	_text(w * 0.5 + slide, 44, headline(), SegFont.LARGE, SegFont.GOLD, 0.5)

	# Place, name, what each race brought, and the total.
	var left := w * 0.5 - 150.0
	var step := minf(25.0, 138.0 / races)      # between races, however many
	var first := left + (122.0 if races < 6 else 116.0)
	for r in races:
		_text(first + r * step + slide, 76, Courses.titles(Courses.RACES[r])[0].replace("THE ", "").left(3), SegFont.SMALL, SegFont.SNOW if r == tour.ridden() - 1 else SegFont.FROST, 0.5)
	_text(left + 290 + slide, 76, "TOTAL", SegFont.SMALL, SegFont.FROST, 1.0)
	var table := tour.table()
	for i in table.size():
		var l := table[i]
		var come := ease(clampf((age - 0.2 - (table.size() - 1 - i) * 0.12) / 0.25, 0.0, 1.0), 0.35)
		var x := left + roundf((1.0 - come) * w)
		var y := 88.0 + i * 19.0
		_slab(x - 4, y, 304, 16, Color(Sheet.ORANGE, 0.80) if l.human else Color(0.16, 0.15, 0.20, 0.85))
		_text(x + 16, y + 1, str(i + 1), SegFont.MED, SegFont.SNOW, 1.0)
		_list.draw_rect(Rect2(x + 22, y + 4, 3, 8), l.tag)
		_text(x + 31, y + 1, l.label, SegFont.MED, SegFont.SNOW)
		for r in races:
			var on := r < l.got.size()
			_text(x + first - left + r * step, y + 4, str(l.got[r]) if on else "-", SegFont.SMALL, SegFont.GOLD if on and r == l.got.size() - 1 else SegFont.SNOW, 0.5)
		_text(x + 290, y + 1, str(l.total), SegFont.MED, SegFont.GOLD, 1.0)
	var foot := "NEW CHAMPIONSHIP"
	if tour.over():
		if fresh:
			_text(w * 0.5 + slide, 174, "MOST POINTS YET!", SegFont.SMALL, SegFont.GOLD, 0.5)
	else:
		foot = "ON TO " + Courses.titles(tour.course())[0]
	_text(w * 0.5 + slide, 192, "%s: %s" % [Bindings.name_of("jump", pad), foot], SegFont.MED, SegFont.SNOW, 0.5)
	_text(w * 0.5 + slide, 212, "%s: %s" % [Bindings.name_of("menu", pad), "MENU" if tour.over() else "GIVE UP"], SegFont.SMALL, SegFont.FROST, 0.5)
