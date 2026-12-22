class_name Pickup
extends Node3D
## Collectables: credits, health, crossbow bolts, glowfruit and datapads. Drifts to the player when near.

signal collected(pickup: Pickup)

var kind := "credits"
var amount := 1
var uid := ""          # one-off pickups remember they were collected
var _t := 0.0
var _vel := Vector3.ZERO
var _settled := false
var _visual: Node3D
var _base_y := 0.0
var _pull := 0.0
static var _player: Player

static func drop(parent: Node, pos: Vector3, p_kind: String, p_amount: int) -> Pickup:
	var p := Pickup.new()
	p.kind = p_kind
	p.amount = p_amount
	p._vel = Vector3(randf_range(-3.6, 3.6), randf_range(5, 7.5), randf_range(-3.6, 3.6))
	parent.add_child(p)
	p.global_position = pos
	return p

static func place(parent: Node, pos: Vector3, p_kind: String, p_amount: int, p_uid := "") -> Pickup:
	if p_uid != "" and Game.collected.has(p_uid):
		return null
	var p := Pickup.new()
	p.kind = p_kind
	p.amount = p_amount
	p.uid = p_uid
	p._settled = true
	parent.add_child(p)
	p.global_position = pos
	p._base_y = pos.y
	return p

func _ready() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	match kind:
		"credits":
			for i in clamp(amount / 4 + 1, 1, 4):
				var c := Build.cyl(_visual, 0.12, 0.04, Build.mat(Color(1.0, 0.78, 0.2), 0.25, 0.9, 0.6), Vector3(randf_range(-0.12, 0.12), i * 0.05, randf_range(-0.12, 0.12)), Vector3(90, 0, 0), -1.0, 10)
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"health":
			Build.sphere(_visual, 0.2, Build.glow(Color(0.35, 1.0, 0.45), 2.5), Vector3.ZERO, Vector3.ONE, 10)
			Build.box(_visual, Vector3(0.28, 0.08, 0.08), Build.glow(Color(1, 1, 1), 2.0))
			Build.box(_visual, Vector3(0.08, 0.28, 0.08), Build.glow(Color(1, 1, 1), 2.0))
		"bolts":
			for i in 3:
				Build.cyl(_visual, 0.025, 0.6, Build.mat(Color(0.6, 0.5, 0.35)), Vector3((i - 1) * 0.07, 0, 0), Vector3(0, 0, 70))
			Build.box(_visual, Vector3(0.25, 0.08, 0.08), Build.glow(Color(0.5, 1.0, 0.4), 2.0))
		"glowfruit":
			Build.sphere(_visual, 0.22, Build.glow(Color(0.4, 0.75, 1.0), 2.0), Vector3.ZERO, Vector3(1, 1.15, 1), 12)
			Build.cyl(_visual, 0.02, 0.15, Build.mat(Color(0.3, 0.5, 0.2)), Vector3(0, 0.27, 0))
			Build.light(_visual, Vector3.ZERO, Color(0.4, 0.75, 1.0), 1.0, 3.0)
		"parcel":
			var box := Build.box(_visual, Vector3(0.5, 0.36, 0.4), Build.mat(Color(0.78, 0.6, 0.38), 0.85))
			Build.box(box, Vector3(0.52, 0.06, 0.42), Build.mat(Color(0.95, 0.5, 0.15), 0.6))
			Build.box(box, Vector3(0.08, 0.38, 0.42), Build.mat(Color(0.95, 0.5, 0.15), 0.6))
			Build.box(box, Vector3(0.16, 0.02, 0.12), Build.glow(Color(0.4, 0.9, 1.0), 2.0), Vector3(0.12, 0.19, 0.08))
			Build.light(_visual, Vector3.UP * 0.6, Color(1.0, 0.7, 0.35), 1.5, 4.0)
		"datapad":
			Build.box(_visual, Vector3(0.35, 0.03, 0.25), Build.mat(Color(0.2, 0.22, 0.25), 0.4, 0.5))
			Build.box(_visual, Vector3(0.29, 0.035, 0.19), Build.glow(Color(0.4, 0.9, 1.0), 1.8))
			Build.light(_visual, Vector3.UP * 0.3, Color(0.4, 0.9, 1.0), 1.2, 3.0)
			_visual.rotation_degrees.x = -25

func _physics_process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	var player := _player
	if not _settled:
		_vel.y -= 18.0 * delta
		global_position += _vel * delta
		var g := Terrain.height_at(global_position.x, global_position.z) + 0.35
		if global_position.y < g:
			global_position.y = g
			_vel *= 0.4
			_vel.y = abs(_vel.y) * 0.3
			if _vel.length() < 0.6:
				_settled = true
				_base_y = global_position.y
	else:
		_visual.position.y = sin(_t * 2.5) * 0.08 + 0.1
	_visual.rotation.y += delta * 1.8
	if player.dead:
		return
	var target := player.global_position + Vector3.UP * 1.0
	var d := global_position.distance_to(target)
	var magnet := 6.0 if kind in ["credits", "health", "bolts"] else 1.6
	if kind == "health" and Game.health >= Game.max_health:
		magnet = 0.0
	if kind == "bolts" and Game.bolts >= Game.max_bolts:
		magnet = 0.0
	if magnet > 0.0 and (d < magnet or _pull > 0.0) and (_t > 0.45 or _settled):
		# Once caught it only speeds up, so nothing ever slips away
		_pull += delta
		_settled = true
		global_position = global_position.move_toward(target, delta * (5.0 + 36.0 * _pull))
		if d < 0.8:
			_collect()

func _collect() -> void:
	match kind:
		"credits":
			Game.add_credits(amount)
			Sfx.coin()
		"health":
			Game.heal(amount)
			Sfx.play("pick_health", -4.0)
		"bolts":
			Game.bolts = min(Game.max_bolts, Game.bolts + amount)
			Game.stats_changed.emit()
			Sfx.play("pick_bolts", -4.0)
		_:
			Sfx.play("pickup", -2.0)
	if uid != "":
		Game.collected[uid] = true
	collected.emit(self)
	queue_free()
