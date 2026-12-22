class_name GravWell
extends Node3D
## The Grav Sling's payload. The sling throws a slow violet orb; where it lands (or when it runs out
## of flight) it opens a gravity well. The well drags nearby enemies in and holds them helpless in the
## air, grinding at them, then collapses in a pulse that hits everything inside it with "grav" damage.
## That pulse is what moves Builder machinery: it wakes gravity anchors, rips the Krell override
## clamps off the Forge Titan, and tears open sealed forge doors.

signal collapsed(centre: Vector3)

var radius := 6.0
var duration := 2.2
var pulse_damage := 40.0
var tick_damage := 6.0
var _t := 0.0
var _tick := 0.0
var _core: MeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _held: Array = []
var _done := false

class Orb extends Node3D:
	var velocity := Vector3.ZERO
	var life := 1.5
	var exclude: Array = []
	var well_radius := 6.0
	var well_time := 2.2
	var well_damage := 40.0
	var on_well := Callable()
	var _trail_t := 0.0
	func _ready() -> void:
		Build.sphere(self, 0.32, Build.glow(Color(0.72, 0.55, 1.0), 4.0), Vector3.ZERO, Vector3.ONE, 12)
		Build.sphere(self, 0.18, Build.glow(Color(1, 1, 1), 5.0), Vector3.ZERO, Vector3.ONE, 8)
		Build.light(self, Vector3.ZERO, Color(0.7, 0.5, 1.0), 2.0, 6.0)
	func _physics_process(delta: float) -> void:
		life -= delta
		velocity.y -= 4.0 * delta
		var from := global_position
		var to := from + velocity * delta
		var q := PhysicsRayQueryParameters3D.create(from, to)
		q.exclude = exclude
		q.collision_mask = 1 | 4 | 8
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			_open(hit.position + hit.normal * 0.4)
			return
		global_position = to
		_trail_t -= delta
		if _trail_t <= 0.0:
			_trail_t = 0.05
			FX.flash(global_position, Color(0.6, 0.45, 1.0), 0.18, 0.15)
		if life <= 0.0:
			_open(global_position)
	func _open(at: Vector3) -> void:
		var w := GravWell.new()
		w.radius = well_radius
		w.duration = well_time
		w.pulse_damage = well_damage
		get_parent().add_child(w)
		w.global_position = at
		if on_well.is_valid():
			on_well.call(w)
		queue_free()

static func throw(parent: Node, from: Vector3, dir: Vector3, exclude: Array, rank: int) -> Orb:
	var o := Orb.new()
	o.velocity = dir.normalized() * 30.0
	o.exclude = exclude
	o.well_radius = (6.0 + rank * 0.6) * (1.4 if Mastery.evolved("grav") else 1.0)
	o.well_time = 2.2 + rank * 0.35
	o.well_damage = Game.weapon_damage("grav", 40.0)
	parent.add_child(o)
	o.global_position = from
	return o

func _ready() -> void:
	add_to_group("grav_well")
	_core = Build.sphere(self, 0.9, Build.glow(Color(0.25, 0.1, 0.45), 2.0), Vector3.ZERO, Vector3.ONE, 16)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shell := Build.sphere(self, radius, Build.mat(Color(0.6, 0.45, 1.0, 0.12), 0.1, 0.2), Vector3.ZERO, Vector3.ONE, 20)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings.append(shell)
	for k in 3:
		var r := Build.torus(self, 1.4 + k * 0.9, 1.55 + k * 0.9, Build.glow(Color(0.72, 0.55, 1.0, 0.8), 2.5), Vector3.ZERO, Vector3(k * 50.0, k * 30.0, 0))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(r)
	_light = Build.light(self, Vector3.ZERO, Color(0.65, 0.45, 1.0), 3.0, radius * 1.6)
	Sfx.play_at("phaser", global_position, 0.0, 0.35)
	Sfx.play_at("engine", global_position, -6.0, 1.6)
	FX.ring(global_position, Color(0.72, 0.55, 1.0), radius, 0.35)

func _physics_process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_tick -= delta
	var k := _t / duration
	_core.scale = Vector3.ONE * (1.0 + sin(_t * 18.0) * 0.12 + k * 0.6)
	for i in range(1, _rings.size()):
		_rings[i].rotate_object_local(Vector3.UP, delta * (3.0 + i * 1.5))
		_rings[i].rotate_object_local(Vector3.RIGHT, delta * 1.3)
	_rings[0].scale = Vector3.ONE * (1.0 - k * 0.35)
	var c := global_position
	var grind := _tick <= 0.0
	if grind:
		_tick = 0.5
	for e in get_tree().get_nodes_in_group("enemy"):
		var n3 := e as Node3D
		if n3 == null or not is_instance_valid(n3):
			continue
		if n3.global_position.distance_to(c) > radius + 0.5:
			continue
		if n3.has_method("grav_lift"):
			n3.grav_lift(c, duration - _t + 0.2)
			if not n3 in _held:
				_held.append(n3)
		if grind and n3.has_method("take_damage"):
			n3.take_damage(tick_damage, c, "grav_tick")
	if _t >= duration:
		_collapse()

func _collapse() -> void:
	_done = true
	var c := global_position
	var hit: Array = []
	for e in get_tree().get_nodes_in_group("damageable"):
		var n3 := e as Node3D
		if n3 == null or not is_instance_valid(n3) or n3 is Player:
			continue
		if not n3.is_visible_in_tree() and not n3.get("forwarder"):
			continue
		var hr: float = n3.get("hit_radius") if n3.get("hit_radius") != null else 0.6
		if n3.global_position.distance_to(c) < radius + hr or (n3.global_position + Vector3.UP).distance_to(c) < radius + hr:
			hit.append(n3)
	for n3 in hit:
		if is_instance_valid(n3) and n3.has_method("take_damage"):
			n3.take_damage(pulse_damage, c, "grav")
	for e in _held:
		if is_instance_valid(e) and e.has_method("grav_release"):
			e.grav_release()
	FX.ring(c, Color(0.75, 0.55, 1.0), radius + 1.5, 0.4)
	FX.flash(c, Color(0.85, 0.7, 1.0), radius * 0.6, 0.18)
	FX.sparks(c, Color(0.72, 0.55, 1.0), 26, 8.0)
	Sfx.play_at("explode", c, -2.0, 0.6)
	Sfx.play_at("crystal", c, -6.0, 0.5)
	collapsed.emit(c)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

## How far through its life the well is, 0 to 1 (the HUD and tests read this).
func progress() -> float:
	return clampf(_t / duration, 0.0, 1.0)
