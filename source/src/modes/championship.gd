class_name Championship
extends GameMode
## All the races, one after another, for one player or two. Results as in any
## race, then the standings, then on to the next slope. No second tries.

var card: TourCard


func setup() -> void:
	key = "versus" if Session.players() == 2 else "race"     # a best time here is a best time there
	again = "STANDINGS"
	restarts = false
	if Session.tour == null or Session.tour.over():
		begin()
	Session.tour.enter(game.race)
	card = TourCard.new(Session.tour)
	game.add_child(card)


## A new championship, from the first slope.
static func begin() -> void:
	var was := Session.tour.before if Session.tour else Session.course
	Session.tour = Tour.new()
	Session.tour.before = was


func reset() -> void:
	super()
	for seat: Seat in game.seats:
		seat.hud.third = ["RACE", "%d/%d" % [Session.tour.ridden() + 1, Courses.RACES.size()]]


func layout(area: Rect2) -> void:
	card.layout(area)


func draw(_dt: float) -> void:
	card.pad = game.seats[0].hud.pad


func next() -> void:
	var tour := Session.tour
	if not card.visible:
		tour.settle(game.race)
		for seat: Seat in game.seats:
			seat.hud_screen.visible = false
		card.open()
		if tour.over():
			_crown()
		return
	if card.age < 0.6:
		return
	if tour.over():
		begin()
	Session.course = Session.tour.course()
	game.get_tree().change_scene_to_file("res://src/core/boot.tscn")


func _crown() -> void:
	var first := Session.tour.table()[0]
	Music.sting(first.human)
	if watched or Session.players() == 2:
		return
	card.fresh = Records.submit(Records.TOUR, "points", Session.tour.lines[0].total, true)
	if first.human:
		Records.count(Records.TOUR, "titles")


func leave() -> void:
	if Session.tour and Session.tour.before != "":
		Session.course = Session.tour.before
	Session.tour = null
