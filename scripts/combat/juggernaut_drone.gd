class_name JuggernautDrone
extends StaticBody3D
## An aegis drone circling Vance's Juggernaut. While any drone flies, the walker's shield holds.
## Seeker Swarm rockets lock onto them.

var boss: Juggernaut
var index := 0
var max_hp := 150.0
var hp := 150.0
var hit_radius := 0.9
var broken := false
var _shot_cd := 2.0
var _ring: MeshInstance3D
var _beam: MeshInstance3D

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	add_to_group("damageable")
	var paint := Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)
	var dark := Build.mat(Color(0.14, 0.15, 0.18), 0.4, 0.7)
	Build.sphere(self, 0.6, paint, Vector3.ZERO, Vector3(1.0, 0.7, 1.0), 12)
	Build.cyl(self, 0.72, 0.12, dark, Vector3.ZERO, Vector3.ZERO, -1.0, 16)
	Build.sphere(self, 0.2, Build.glow(Color(0.4, 0.9, 1.0), 4.0), Vector3(0, -0.35, 0), Vector3.ONE, 8)
	for side in [-1, 1]:
		Build.box(self, Vector3(0.5, 0.05, 0.25), dark, Vector3(0.75 * side, 0.05, 0))
	_ring = Build.torus(self, 0.85, 0.95, Build.glow(Color(0.4, 0.9, 1.0), 2.0), Vector3.ZERO)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam = Build.box(self, Vector3(0.06, 0.06, 1.0), Build.glow(Color(0.4, 0.9, 1.0, 0.6), 2.5), Vector3.ZERO)
	_beam.top_level = true
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(self, Vector3(1.5, 0.9, 1.5), Vector3.ZERO)
	_shot_cd = 1.5 + index * 0.8

func seeker_lockable() -> bool:
	return not broken

func _process(delta: float) -> void:
	if broken or boss == null or not is_instance_valid(boss):
		_beam.visible = false
		return
	_ring.rotation.y += delta * 3.0
	# A thin tether shows the drone feeding the walker's shield
	var a := global_position
	var b := boss.shield_point()
	_beam.visible = boss.shield > 0.0
	_beam.global_position = (a + b) * 0.5
	_beam.look_at_from_position(_beam.global_position, b, Vector3.UP if abs((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	_beam.scale = Vector3(1, 1, a.distance_to(b))
	if not boss.active:
		return
	_shot_cd -= delta
	if _shot_cd <= 0.0 and boss._player != null:
		_shot_cd = randf_range(2.6, 3.6)
		var aim := boss._player.global_position + Vector3.UP + boss._player.velocity * 0.3
		var p := Projectile.spawn(get_parent(), global_position + Vector3.DOWN * 0.4, (aim - global_position).normalized() * 24.0, 8.0, "plasma", "enemy", Color(0.4, 0.9, 1.0))
		p.exclude = [get_rid()]
		p.life = 3.0
		Sfx.play_at("blaster", global_position, -8.0, 1.4)

func take_damage(amount: float, _from: Vector3, kind := "") -> void:
	if broken or boss == null or not boss.active:
		return
	var dealt := amount * (1.5 if kind == "arc" else 1.0)
	hp -= dealt
	get_tree().call_group("hud", "damage_number", global_position + Vector3.UP * 1.0, dealt, dealt > amount)
	Sfx.play_at("clang", global_position, -6.0, 1.5)
	FX.sparks(global_position, Color(0.5, 0.9, 1.0), 6, 4.0)
	if hp <= 0.0:
		hp = 0.0
		broken = true
		remove_from_group("damageable")
		collision_layer = 0
		FX.explosion(global_position, 3.0, Color(1.0, 0.7, 0.3))
		visible = false
	boss._update_shield()
	if broken:
		boss.drone_down(self)
