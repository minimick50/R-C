class_name LooseTile
extends StaticBody3D
## A floor tile that nobody has fixed for forty years: it shivers when it is stood on, drops, and comes back.

const HOLD := 0.62
const BACK := 2.8

var size := 2.4
var _t := -1.0
var _shape: CollisionShape3D
var _skin: Node3D
var _player: Player

static func make(parent: Node3D, pos: Vector3, p_size: float, skin: Callable) -> LooseTile:
	var l := LooseTile.new()
	l.size = p_size
	l.position = pos
	parent.add_child(l)
	l._shape = Build.collider_box(l, Vector3(p_size, 0.5, p_size), Vector3(0, -0.25, 0))
	l._skin = Node3D.new()
	l.add_child(l._skin)
	skin.call(l._skin, p_size)
	return l

func solid() -> bool:
	return _t < HOLD

func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if _t < 0.0:
		var p := to_local(_player.global_position)
		if absf(p.x) < size * 0.5 + 0.1 and absf(p.z) < size * 0.5 + 0.1 and p.y > -0.2 and p.y < 0.35 and _player.is_on_floor():
			_t = 0.0
			Sfx.play_at("imp_stone", global_position, -8.0, 1.3)
			FX.dust(global_position, 4, 0.3, Color(0.8, 0.78, 0.7, 0.5), 1.0)
		return
	_t += delta
	if _t < HOLD:
		_skin.position = Vector3(sin(_t * 70.0) * 0.03, -0.05 * _t / HOLD, cos(_t * 61.0) * 0.03)
	elif _t < BACK:
		_shape.disabled = true
		var f := _t - HOLD
		_skin.position = Vector3(0, -0.05 - 11.0 * f * f, 0)
		_skin.rotation = Vector3(f * 1.4, 0, f * 0.9)
		_skin.visible = f < 1.0
	else:
		_skin.visible = true
		_skin.rotation = Vector3.ZERO
		_skin.position = Vector3(0, -1.6 * maxf(0.0, 1.0 - (_t - BACK) / 0.35), 0)
		if _t > BACK + 0.35:
			_skin.position = Vector3.ZERO
			_shape.disabled = false
			_t = -1.0
