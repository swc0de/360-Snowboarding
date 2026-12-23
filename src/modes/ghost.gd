class_name Ghost
extends Node3D
## Records a run and plays one back as a frosty see-through rider.

const VERSION := 1
const EVERY := 4          ## Physics steps between samples: 30 a second.
const STRIDE := 19

var data := PackedFloat32Array()     ## The run being recorded.
var run := {}                        ## The run being shown.
var _model: RiderModel
var _body: RiderPhysics              # Never stepped; only holds the pose.
var _tick := 0
var _down := false


func _init(field: TerrainField) -> void:
	_body = RiderPhysics.new(field)


func show_run(best: Dictionary) -> void:
	run = best
	if _model:
		_model.queue_free()
		_model = null
	if run.is_empty():
		return
	var who := Roster.kitted(clampi(run.rider, 0, Roster.LIST.size() - 1), clampi(run.board, 0, Boards.LIST.size() - 1))
	_model = RiderModel.new(who.look)
	_model.build = who.build
	_model.make_ghost()
	add_child(_model)


func restart() -> void:
	data.clear()
	_tick = 0
	_down = false
	if _model:
		_model.stand()


## Call once per physics step while the clock runs.
func record(r: RiderPhysics) -> void:
	if _tick % EVERY == 0:
		data.append_array([r.pos.x, r.pos.y, r.pos.z, r.fwd.x, r.fwd.y, r.fwd.z, r.up.x, r.up.y, r.up.z, r.stance, r.state, r.edge, r.low, r.load,
			r.braking, r.spin_rate, Grabs.LIST.keys().find(r.grab), r.grab_reach, r.fall])
	_tick += 1


func pack(time: float, splits: Array[float], rider: int, board: int) -> Dictionary:
	return {version = VERSION, time = time, splits = splits.duplicate(), rider = rider, board = board, data = data.duplicate()}


func draw(clock: float, dt: float) -> void:
	if _model == null:
		return
	var d: PackedFloat32Array = run.data
	var count := d.size() / STRIDE
	var at := clock * 120.0 / EVERY
	var i := int(at)
	visible = clock > 0.0 and i + 1 < count
	if not visible:
		return
	var a := i * STRIDE
	var b := a + STRIDE
	var t := at - i
	var p := Vector3(d[a], d[a + 1], d[a + 2])
	var q := Vector3(d[b], d[b + 1], d[b + 2])
	_body.pos = p.lerp(q, t)
	_body.vel = (q - p) * 120.0 / EVERY
	_body.speed = _body.vel.length()
	_body.stance = int(d[a + 9])
	_body.state = int(d[a + 10]) as RiderPhysics.State
	_body.edge = lerpf(d[a + 11], d[b + 11], t)
	_body.low = d[a + 12]
	_body.load = d[a + 13]
	_body.braking = d[a + 14]
	_body.spin_rate = d[a + 15]
	var g := int(d[a + 16])
	_body.grab = Grabs.LIST.keys()[g] if g >= 0 and g < Grabs.LIST.size() else ""
	_body.grab_reach = d[a + 17]
	_body.fall = int(d[a + 18]) as RiderPhysics.Fall
	var way := func(k: int) -> Quaternion:
		var f := Vector3(d[k + 3], d[k + 4], d[k + 5]).normalized() * d[k + 9]
		var u := Vector3(d[k + 6], d[k + 7], d[k + 8]).normalized()
		return Quaternion(Basis(f.cross(u), u, -f).orthonormalized())
	var basis := Basis((way.call(a) as Quaternion).slerp(way.call(b), t))
	_body.up = basis.y
	_body.fwd = -basis.z * _body.stance
	var down := _body.state == RiderPhysics.State.CRASH
	if down and not _down:
		_model.start_tumble(_body)
	_down = down
	_model.transform = Transform3D(basis, _body.pos)
	_model.pose(_body, 0.0, dt)
