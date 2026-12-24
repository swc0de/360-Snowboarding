extends SceneTree
## Every board down every race course with the same tidy rider. Each has to be
## good somewhere, and none may be best everywhere.
## godot --headless --path . --script res://tests/boards.gd

const DT := 1.0 / 120.0


func _initialize() -> void:
	var bad := 0
	var times := {}
	var todo := []
	for name in Courses.RACES:
		# Snow and slope only: trees and scenery are route.gd's business.
		var field := TerrainField.new()
		field.build(Courses.make(name))
		times[name] = []
		times[name].resize(Boards.LIST.size())
		for i in Boards.LIST.size():
			todo.append([name, field, i])
	# Four threads, each taking every fourth ride.
	var threads: Array[Thread] = []
	for k in 4:
		var t := Thread.new()
		t.start(func() -> Array:
			var out := []
			for j in range(k, todo.size(), 4):
				out.append([todo[j][0], todo[j][2], _ride(todo[j][1], todo[j][2])])
			return out)
		threads.append(t)
	for t in threads:
		for done: Array in t.wait_to_finish():
			times[done[0]][done[1]] = done[2]
	print("  %-13s" % "", " ".join(Boards.LIST.map(func(b: Dictionary) -> String: return "%8s" % b.name)))
	var firsts := {}
	var sums := []
	sums.resize(Boards.LIST.size())
	sums.fill(0.0)
	for name: String in times:
		var row: Array = times[name]
		var best: float = row.min()
		firsts[Boards.LIST[row.find(best)].name] = firsts.get(Boards.LIST[row.find(best)].name, 0) + 1
		for i in row.size():
			sums[i] += row[i]
		print("  %-13s" % name, " ".join(row.map(func(t: float) -> String: return "%8.1f" % t)), "   spread %.1f" % (row.max() - best))
		if row.max() - best > 6.0:
			bad += 1
			print("  FAIL one board is hopeless here")
	print("  %-13s" % "average", " ".join(sums.map(func(t: float) -> String: return "%8.1f" % (t / times.size()))))
	print("  quickest: ", firsts)
	for pair: Array in [["whiteroom", "DRIFTER", "RAZOR"], ["glassthroat", "RAZOR", "DRIFTER"], ["kilowatt", "ARROW", "HOPPER"]]:
		var names := Boards.LIST.map(func(b: Dictionary) -> String: return b.name)
		var gain: float = times[pair[0]][names.find(pair[2])] - times[pair[0]][names.find(pair[1])]
		var ok := gain > 0.4
		bad += 0 if ok else 1
		print("  %s %s beats %s on %s by %.1f s" % ["ok  " if ok else "FAIL", pair[1], pair[2], pair[0], gain])
	if firsts.values().max() >= Courses.RACES.size():
		bad += 1
		print("  FAIL one board wins everywhere")
	print("RESULT: ", "PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)


## Mean of three lines, so one lucky bounce does not decide it.
func _ride(field: TerrainField, board: int) -> float:
	var sum := 0.0
	for u: float in [-3.0, 0.0, 3.0]:
		var r := RiderPhysics.new(field, Roster.tuning(Roster.kitted(0, board)))
		r.place(field.course.start_s, u)
		var pilot := Pilot.new()
		pilot.line_u = u
		var c := RiderControls.new()
		var t := 0.0
		while r.progress.x < field.course.finish_s and t < 180.0:
			pilot.drive(r, c)
			r.step(c, DT)
			t += DT
		sum += t
	return sum / 3.0
