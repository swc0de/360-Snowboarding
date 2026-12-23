class_name HutCast
extends Node3D
## Who and what can be picked up in the hut: four riders round the fire, six
## boards in the rack, and the players' own riders once they have been chosen.

## By rider: where they are, which way they face, and how they stand.
const SPOTS: Array[Dictionary] = [
	{at = Vector3(-1.45, 0, -1.85), face = Vector3(0.22, 0, 1.0), idle = "hips"},
	{at = Vector3(1.15, 0, -2.15), face = Vector3(-0.12, 0, 1.0), idle = "crossed"},
	{at = Vector3(-2.2, 0, -0.75), face = Vector3(0.85, 0, 0.60), idle = "sit"},
	{at = Vector3(-3.05, 0, -1.65), face = Vector3(0.05, 0, 1.0), idle = "mug", aside = -0.35},
]
const ORDER: Array[int] = [3, 2, 0, 1]     ## Left to right round the hearth.
const FITTING := Vector3(3.62, 0, -2.10)   ## Beside the rack.
const SHOWN := Vector3(3.12, 1.18, -1.0)  ## Where a board hangs while it is looked at.

var hut: Hut
var riders: Array[RiderModel] = []
var boards: Array[MeshInstance3D] = []
var _rider_mats: Array[Array] = []
var _greet: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _bright: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _pulled: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _teams: Array[Dictionary] = [{}, {}]   # Each player's own rider, dressed and holding their board.
var _spin := 0.0


func _init(h: Hut) -> void:
	hut = h
	for i in Roster.LIST.size():
		var m := _dress(i, -1)
		_rider_mats.append(m.get_meta("mats"))
		m.position = SPOTS[i].at
		m.rotation.y = _turn(SPOTS[i].face)
		riders.append(m)
		hut.blob(m.position, Vector2(1.0, 0.95))
	for i in Boards.LIST.size():
		var ride := Boards.LIST[i]
		var b := RiderModel.board_only({deck = ride.deck, deck_accent = ride.accent, base = ride.base, shape = ride.shape, art = ride.art})
		hut.adopt(b.material_override)
		add_child(b)
		boards.append(b)
	# Grant's coffee.
	var cup := MeshKit.new()
	cup.loft([[Vector3(0, 0.05, 0), 0.042, 0.042, Color(0.86, 0.80, 0.68)], [Vector3(0, -0.05, 0), 0.038, 0.038, Color(0.7, 0.64, 0.54)]], 7, false, true)
	cup.loft([[Vector3(0, 0.038, 0), 0.040, 0.040, Color(0.2, 0.1, 0.05)], [Vector3(0, 0.03, 0), 0.04, 0.04, Color(0.2, 0.1, 0.05)]], 7, true, false)
	var mug := MeshInstance3D.new()
	mug.mesh = cup.build()
	mug.material_override = hut.own_mat(HutPaint.get_tex("plain"))
	mug.position = Vector3(0.36, 1.27, 0.10)
	riders[3].add_child(mug)


static func _turn(face: Vector3) -> float:
	return atan2(-face.z, face.x)


func _dress(rider: int, board: int) -> RiderModel:
	var who := Roster.kitted(rider, board)
	var m := RiderModel.new(who.look)
	m.build = who.build
	m.set_meta("mats", m.relight("hut"))
	for mat: ShaderMaterial in m.get_meta("mats"):
		hut.adopt(mat)
	add_child(m)
	return m


## Has a rider raise a hand.
func greet(i: int) -> void:
	_greet[i] = 1.0


## Dresses player `n`'s rider with the board they chose.
func outfit(n: int, rider: int, board: int) -> void:
	var key := "%d/%d" % [rider, board]
	if _teams[n].get("key", "") == key:
		return
	drop(n)
	_teams[n] = {key = key, model = _dress(rider, board), blob = hut.blob(Vector3.ZERO, Vector2(1.0, 0.95)), greet = 1.0}


func drop(n: int) -> void:
	if _teams[n].is_empty():
		return
	for mat: ShaderMaterial in _teams[n].model.get_meta("mats"):
		hut.drop_mat(mat)
	_teams[n].model.queue_free()
	_teams[n].blob.queue_free()
	_teams[n] = {}


## `at` is the station, `n` whose turn it is, `picked` the rider or board being
## looked at, or -1.
func live(at: String, n: int, picked: int, eye: Vector3, dt: float, now: float) -> void:
	for i in riders.size():
		var on := at == "rider" and i == picked
		_greet[i] = move_toward(_greet[i], 0.0, dt * 0.75)
		_bright[i] = move_toward(_bright[i], 0.50 if on else (0.22 if at == "title" else 0.0), dt * 2.5)
		for m: ShaderMaterial in _rider_mats[i]:
			m.set_shader_parameter("lift", _bright[i])
		# Whoever is chosen meets your eye; the rest watch the fire or each other.
		var to := eye if on or at == "title" and i == 1 else Vector3(-0.6 + 1.6 * sin(now * 0.23 + i * 2.0), 0.9, -1.2 + sin(now * 0.31 + i))
		var look := riders[i].global_transform.affine_inverse() * to - Vector3(0, 1.0 if SPOTS[i].idle == "sit" else 1.6, 0)
		var was: Vector3 = riders[i].get_meta("eye", look.normalized())
		look = was.slerp(look.normalized(), 1.0 - exp(-5.0 * dt)) if was.dot(look.normalized()) > -0.95 else look.normalized()
		riders[i].set_meta("eye", look)
		riders[i].idle(SPOTS[i].idle, look, _greet[i], now + i * 1.9)
	_spin += dt * 0.9
	for i in boards.size():
		var on := at == "board" and i == picked
		_pulled[i] = move_toward(_pulled[i], 1.0 if on else 0.0, dt * 3.4)
		var k := smoothstep(0.0, 1.0, _pulled[i])
		var home := Hut.rack_at(i)
		boards[i].transform = home
		if k > 0.0:
			if on and _pulled[i] < 0.2:
				_spin = 0.0
			var turn := Basis(Vector3.UP, sin(_spin) * 0.80 * k) * Basis(Vector3.RIGHT, 0.10 * k)
			boards[i].transform = Transform3D(turn * home.basis, home.origin.lerp(SHOWN, k) + Vector3(-0.25 * sin(k * PI), 0.03 * sin(now * 1.6) * k, 0))
		(boards[i].material_override as ShaderMaterial).set_shader_parameter("lift", 0.72 * k)
	for i in 2:
		if _teams[i].is_empty():
			continue
		var m: RiderModel = _teams[i].model
		var here := at == "board" and i == n or at == "ready"
		m.visible = here
		_teams[i].blob.visible = here
		if not here:
			continue
		var face := Vector3(-1.0, 0, 0.45)
		m.position = FITTING
		if at == "ready":
			m.position = Vector3(0.98 if i == 0 else -1.02, 0, 2.45)
			face = Vector3(-0.22 if i == 0 else 0.22, 0, -1.0)
		m.rotation.y = _turn(face)
		_teams[i].blob.position = m.position + Vector3.UP * 0.013
		_teams[i].greet = move_toward(_teams[i].greet, 0.0, dt * 0.75)
		for mat: ShaderMaterial in m.get_meta("mats"):
			mat.set_shader_parameter("lift", 0.42 if at == "ready" else 0.30)
		var gaze := boards[picked].position if at == "board" else eye
		m.idle("carry" if at == "ready" else "hips", (m.global_transform.affine_inverse() * gaze - Vector3(0, 1.6, 0)).normalized(), _teams[i].greet if at == "ready" else 0.0, now)
