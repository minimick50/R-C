class_name Pickup
extends Node3D
## Collectables: credits, health, thorns for the crossbow, glowfruit and datapads. Drifts to the player when near.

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
var _called := false          # the fight is over: it comes to him from wherever it fell
static var _player: Player

static func drop(parent: Node, pos: Vector3, p_kind: String, p_amount: int) -> Pickup:
	var p := Pickup.new()
	p.kind = p_kind
	p.amount = p_amount
	p._vel = Vector3(randf_range(-3.6, 3.6), randf_range(5, 7.5), randf_range(-3.6, 3.6))
	parent.add_child(p)
	p.global_position = pos
	return p

## Everything loose that robots have dropped within `reach` of `around` gets up and comes to Jax.
static func call_in(level: Node, around: Vector3, reach: float) -> void:
	for n in level.get_children():
		if n is Pickup and n.uid == "" and n.kind in ["credits", "health", "thorns"] and n.global_position.distance_to(around) < reach:
			n._called = true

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
				Models.place(_visual, "props/pick_coin", Vector3(randf_range(-0.12, 0.12), i * 0.05, randf_range(-0.12, 0.12)),
					randf() * 360.0, 1.15, {}, {"shadow": false, "glow": Color(1.0, 0.7, 0.2), "glow_energy": 0.35})
		"health":
			Models.place(_visual, "props/pick_health", Vector3.ZERO, 0.0, 1.25, {}, {"shadow": false})
			_halo(Color(0.35, 1.0, 0.45))
		"thorns":
			Models.place(_visual, "props/pick_thorns", Vector3.ZERO, 0.0, 1.2, {}, {"shadow": false}).rotation.z = 0.35
			_halo(Color(0.55, 1.0, 0.4))
		"glowfruit":
			Build.sphere(_visual, 0.22, Build.glow(Color(0.4, 0.75, 1.0), 2.0), Vector3.ZERO, Vector3(1, 1.15, 1), 12)
			Build.cyl(_visual, 0.02, 0.15, Build.mat(Color(0.3, 0.5, 0.2)), Vector3(0, 0.27, 0))
			Build.light(_visual, Vector3.ZERO, Color(0.4, 0.75, 1.0), 1.0, 3.0)
		"tablet":
			Build.box(_visual, Vector3(0.5, 0.7, 0.12), Build.mat(Color(0.78, 0.62, 0.42), 0.85, 0.0, 0.0, "glyph"))
			_halo(Color(1.0, 0.8, 0.45))
		"sand_0", "sand_1", "sand_2", "sand_3":
			var hue: Color = [Color(0.25, 0.55, 1.0), Color(0.3, 1.0, 0.5), Color(0.75, 0.4, 1.0), Color(1.0, 0.3, 0.2)][int(kind.right(1))]
			Build.sphere(_visual, 0.34, Build.mat(Color(0.85, 0.93, 1.0, 0.35), 0.05, 0.1), Vector3.ZERO)
			Build.sphere(_visual, 0.25, Build.glow(hue, 2.4), Vector3(0, -0.05, 0), Vector3(1, 0.8, 1))
			Build.cyl(_visual, 0.13, 0.12, Build.mat(Color(0.45, 0.3, 0.18), 0.8), Vector3(0, 0.36, 0))
			_halo(hue)
			Build.light(_visual, Vector3.UP * 0.4, hue, 1.4, 4.0)
		"kite":
			var tint: Color = [Color(0.95, 0.36, 0.3), Color(1.0, 0.75, 0.3), Color(0.35, 0.75, 0.9), Color(0.6, 0.85, 0.45)][absi(hash(uid)) % 4]
			Build.box(_visual, Vector3(0.62, 0.62, 0.04), Build.mat(tint, 0.8), Vector3(0, 0.1, 0), Vector3(0, 0, 45))
			Build.box(_visual, Vector3(0.05, 0.95, 0.06), Build.mat(Color(0.5, 0.36, 0.22), 0.8), Vector3(0, 0.1, 0))
			for k in 3:
				Build.box(_visual, Vector3(0.2, 0.09, 0.03), Build.mat(tint.lightened(0.4), 0.8),
					Vector3(sin(k * 1.6) * 0.1, -0.5 - k * 0.2, 0), Vector3(0, 0, 25.0 * (1 if k % 2 else -1)))
			_halo(tint)
		"suitcase":
			var hide: Color = [Color(0.5, 0.3, 0.18), Color(0.3, 0.38, 0.32), Color(0.45, 0.2, 0.2)][absi(hash(uid)) % 3]
			var brass := Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.8)
			Build.box(_visual, Vector3(0.86, 0.58, 0.28), Build.mat(hide, 0.75))
			Build.torus(_visual, 0.09, 0.14, Build.mat(hide.darkened(0.4), 0.7), Vector3(0, 0.33, 0), Vector3(90, 0, 0))
			for k in [-1.0, 1.0]:
				Build.box(_visual, Vector3(0.09, 0.6, 0.3), Build.mat(hide.darkened(0.35), 0.7), Vector3(0.24 * k, 0, 0))
				Build.box(_visual, Vector3(0.09, 0.09, 0.32), brass, Vector3(0.24 * k, 0.12, 0))
			_halo(Color(1.0, 0.8, 0.5))
		"gold_duck":
			Models.place(_visual, "fair/duck", Vector3(0, -0.3, 0), 0.0, 0.42, {"paint_white": Color(1.0, 0.78, 0.25), "paint_gold": Color(1.0, 0.7, 0.2)})
			_halo(Color(1.0, 0.85, 0.4))
		"star":
			for k in 5:
				Build.box(_visual, Vector3(0.16, 0.42, 0.12), Build.glow(Color(1.0, 0.92, 0.55), 3.2),
					Vector3(sin(k * TAU / 5.0), cos(k * TAU / 5.0), 0) * 0.2, Vector3(0, 0, -72.0 * k))
			Build.sphere(_visual, 0.2, Build.glow(Color(1.0, 0.95, 0.7), 3.6), Vector3.ZERO, Vector3(1, 1, 0.6), 8)
			_halo(Color(1.0, 0.9, 0.55))
			Build.light(_visual, Vector3.ZERO, Color(1.0, 0.9, 0.6), 1.8, 8.0)
		"song_note":
			var tint: Color = [Color(0.35, 0.95, 0.85), Color(1.0, 0.8, 0.35), Color(1.0, 0.5, 0.65), Color(0.7, 0.55, 1.0)][absi(hash(uid)) % 4]
			var m := Build.glow(tint, 2.6)
			Build.sphere(_visual, 0.2, m, Vector3(-0.14, -0.28, 0), Vector3(1.25, 0.9, 0.8), 10)
			Build.box(_visual, Vector3(0.07, 0.86, 0.07), m, Vector3(0.08, 0.14, 0))
			Build.box(_visual, Vector3(0.3, 0.14, 0.06), m, Vector3(0.2, 0.46, 0), Vector3(0, 0, -28))
			_halo(tint)
		"lens_bit":
			Build.sphere(_visual, 0.42, Build.mat(Color(0.5, 0.95, 0.8, 0.6), 0.05, 0.2), Vector3.ZERO, Vector3(1, 1, 0.3))
			Build.torus(_visual, 0.38, 0.48, Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.9), Vector3.ZERO, Vector3(90, 0, 0))
			_halo(Color(0.5, 1.0, 0.85))
			Build.light(_visual, Vector3.UP * 0.4, Color(0.5, 1.0, 0.85), 1.6, 5.0)
		"sea_glass":
			var tint: Color = [Color(0.4, 0.9, 0.75), Color(0.45, 0.7, 1.0), Color(0.8, 0.5, 1.0), Color(0.6, 0.95, 0.5)][absi(hash(uid)) % 4]
			Build.sphere(_visual, 0.24, Build.glow(tint, 1.5), Vector3.ZERO, Vector3(1.2, 0.55, 0.9), 8)
			_halo(tint)
		"gear":
			var brass := Build.mat(Color(0.82, 0.58, 0.28), 0.3, 0.9)
			Build.torus(_visual, 0.22, 0.38, brass, Vector3.ZERO, Vector3(90, 0, 0))
			for k in 8:
				Build.box(_visual, Vector3(0.13, 0.13, 0.13), brass, Vector3(cos(k * TAU / 8.0), sin(k * TAU / 8.0), 0) * 0.42, Vector3(0, 0, k * 45.0))
			Build.box(_visual, Vector3(0.5, 0.08, 0.08), brass)
			_halo(Color(1.0, 0.75, 0.4))
		"lamp_fly":
			Build.sphere(_visual, 0.14, Build.glow(Color(1.0, 0.85, 0.45), 4.0), Vector3.ZERO)
			for side in [-1.0, 1.0]:
				Build.sphere(_visual, 0.16, Build.mat(Color(0.9, 0.95, 1.0, 0.5), 0.1), Vector3(0.18 * side, 0.1, 0), Vector3(1.1, 0.1, 0.6))
			_halo(Color(1.0, 0.85, 0.5))
			Build.light(_visual, Vector3.ZERO, Color(1.0, 0.8, 0.45), 2.0, 6.0)
		"glass_bird":
			var g := Build.glow(Color(1.0, 0.62, 0.35), 1.8)
			Build.sphere(_visual, 0.2, g, Vector3.ZERO, Vector3(0.8, 0.9, 1.3))
			Build.sphere(_visual, 0.12, g, Vector3(0, 0.2, 0.2))
			for side in [-1.0, 1.0]:
				Build.prism(_visual, Vector3(0.3, 0.45, 0.05), g, Vector3(0.2 * side, 0.2, -0.05), Vector3(0, 90, -35 * side))
			_halo(Color(1.0, 0.7, 0.4))
		"letter":
			var sheet := Build.box(_visual, Vector3(0.52, 0.34, 0.05), Build.mat(Color(0.97, 0.94, 0.86), 0.8))
			Build.box(sheet, Vector3(0.13, 0.13, 0.03), Build.glow(Color(1.0, 0.35, 0.3), 1.4), Vector3(0, 0, 0.03), Vector3(0, 0, 45))
			_halo(Color(1.0, 0.85, 0.5))
		"parcel":
			var box := Build.box(_visual, Vector3(0.5, 0.36, 0.4), Build.mat(Color(0.78, 0.6, 0.38), 0.85))
			Build.box(box, Vector3(0.52, 0.06, 0.42), Build.mat(Color(0.95, 0.5, 0.15), 0.6))
			Build.box(box, Vector3(0.08, 0.38, 0.42), Build.mat(Color(0.95, 0.5, 0.15), 0.6))
			Build.box(box, Vector3(0.16, 0.02, 0.12), Build.glow(Color(0.4, 0.9, 1.0), 2.0), Vector3(0.12, 0.19, 0.08))
			Build.light(_visual, Vector3.UP * 0.6, Color(1.0, 0.7, 0.35), 1.5, 4.0)
		"datapad":
			Models.place(_visual, "props/pick_pad", Vector3.ZERO, 0.0, 1.0, {}, {"shadow": false})
			_halo(Color(0.4, 0.9, 1.0))
			Build.light(_visual, Vector3.UP * 0.3, Color(0.4, 0.9, 1.0), 1.2, 3.0)
			_visual.rotation_degrees.x = -25

## A soft ring on the ground side of a pickup, so that it reads from across a field.
func _halo(c: Color) -> void:
	for r in [[0.36, 0.39], [0.27, 0.28]]:
		var t := Build.torus(_visual, r[0], r[1], Build.glow(c, 2.4), Vector3(0, -0.24, 0))
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.visibility_range_end = 60.0

func _physics_process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	var player := _player
	if not _settled:
		_vel.y -= 18.0 * delta
		_fly(_vel * delta)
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
	var magnet := 6.0 + 3.0 * Mastery.rank("magnet") if kind in ["credits", "health", "thorns"] else (3.4 if kind == "star" else 1.6)
	if _called and _t > 0.8:
		magnet = 80.0
	if (kind == "health" and Game.health > Game.max_health * 0.92) or (kind == "thorns" and Game.thorns >= Game.max_thorns):
		magnet = 0.0
		# Not wanted when it was called: it stays where it is, and does not come running at the next scratch
		_called = _called and _t <= 0.8
		_pull = 0.0
	if magnet > 0.0 and (d < magnet or _pull > 0.0) and (_t > 0.45 or _settled):
		# Once caught it only speeds up, so nothing ever slips away
		_pull += delta
		_settled = true
		global_position = global_position.move_toward(target, delta * (5.0 + 36.0 * _pull))
		if d < 0.8:
			_collect()

## What bursts out of a robot bounces off walls and crates and comes to rest on whatever floor is under it.
func _fly(by: Vector3) -> void:
	var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + by + by.normalized() * 0.3, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		global_position += by
		return
	var n: Vector3 = hit["normal"]
	global_position = hit["position"] + n * 0.31
	_vel = _vel.bounce(n) * 0.42
	if n.y > 0.7 and (_vel.length() < 1.6 or _t > 6.0):
		_settled = true
		global_position.y = hit["position"].y + 0.35
		_base_y = global_position.y

func _collect() -> void:
	match kind:
		"credits":
			Game.add_credits(amount)
			Sfx.coin()
		"health":
			Game.heal(maxf(amount, Game.max_health * 0.16))
			Sfx.play("pick_health", -4.0)
		"thorns":
			Game.thorns = min(Game.max_thorns, Game.thorns + amount)
			Game.stats_changed.emit()
			Sfx.play("pick_thorns", -4.0)
		_:
			Sfx.play("pickup", -2.0)
	if uid != "":
		Game.collected[uid] = true
	collected.emit(self)
	queue_free()

## Whether it is lying where it was put, rather than flying out of a crate.
func resting() -> bool:
	return _settled

func rest_at(p: Vector3) -> void:
	global_position = p
	_base_y = p.y
