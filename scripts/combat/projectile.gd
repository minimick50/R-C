class_name Projectile
extends Node3D
## A ray-swept projectile. Hits the first collider along its path each physics step.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
const LAYER_TARGET := 8

var velocity := Vector3.ZERO
var gravity := 0.0
var damage := 10.0
var kind := "blaster"
var team := "player"
var life := 3.0
var color := Color(1, 0.6, 0.2)
var explode_radius := 0.0
var exclude: Array[RID] = []
var at_bosses := false        # Pip leaves targets, locks and switches alone unless he is shooting at a boss
var target_marker: MeshInstance3D = null
var homing_target: Node3D = null
var turn_rate := 0.0
var _trail_t := 0.0
var _normal := Vector3.UP

static func spawn(parent: Node, from: Vector3, vel: Vector3, dmg: float, p_kind: String, p_team: String, p_color: Color) -> Projectile:
	var p := Projectile.new()
	p.velocity = vel
	p.damage = dmg
	p.kind = p_kind
	p.team = p_team
	p.color = p_color
	parent.add_child(p)
	p.global_position = from
	p._make_visual()
	return p

func _make_visual() -> void:
	match kind:
		"bolt":
			var shaft := Build.cyl(self, 0.025, 0.7, Build.mat(Color(0.6, 0.5, 0.35)), Vector3.ZERO, Vector3(90, 0, 0))
			shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Build.sphere(self, 0.06, Build.glow(color, 4.0), Vector3(0, 0, -0.36), Vector3(1, 1, 2), 6)
		"plasma", "mortar":
			Build.sphere(self, 0.22 if kind == "plasma" else 0.4, Build.glow(color, 4.0), Vector3.ZERO, Vector3.ONE, 8)
			Build.sphere(self, 0.12 if kind == "plasma" else 0.22, Build.glow(Color(1, 1, 1), 3.0), Vector3.ZERO, Vector3.ONE, 6)
			var l := OmniLight3D.new()
			l.light_color = color
			l.light_energy = 1.5
			l.omni_range = 4.0
			add_child(l)
		"seeker":
			var hull := Build.capsule(self, 0.06, 0.42, Build.mat(Color(0.9, 0.92, 0.95), 0.4, 0.4), Vector3.ZERO, Vector3(90, 0, 0))
			hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Build.sphere(self, 0.07, Build.glow(color, 5.0), Vector3(0, 0, 0.22), Vector3(1, 1, 1.6), 6)
			for k in 4:
				Build.box(self, Vector3(0.18 if k % 2 == 0 else 0.02, 0.02 if k % 2 == 0 else 0.18, 0.1), Build.mat(color.darkened(0.3)), Vector3(0, 0, 0.16))
		"frost":
			var shard := Build.cyl(self, 0.05, 0.6, Build.glow(color, 4.0), Vector3.ZERO, Vector3(90, 0, 0), 0.0, 5)
			shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Build.sphere(self, 0.09, Build.glow(Color(0.9, 0.97, 1.0), 3.0), Vector3(0, 0, 0.25), Vector3.ONE, 6)
		"pellet":
			var pb := Build.capsule(self, 0.035, 0.5, Build.glow(color, 5.0), Vector3.ZERO, Vector3(90, 0, 0))
			pb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"pip", "pip_big":
			var r := 0.05 if kind == "pip" else 0.15
			var pea := Build.sphere(self, r, Build.glow(color, 5.0), Vector3.ZERO, Vector3.ONE, 8)
			pea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tail := Build.cyl(self, r * 0.7, r * 7.0, Build.glow(Color(color, 0.6), 2.5), Vector3(0, 0, r * 3.5), Vector3(-90, 0, 0), 0.0, 8)
			tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_:
			var b := Build.capsule(self, 0.07, 0.9, Build.glow(color, 5.0), Vector3.ZERO, Vector3(90, 0, 0))
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orient()

func _orient() -> void:
	if velocity.length() > 0.01:
		var up := Vector3.UP if abs(velocity.normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
		look_at(global_position + velocity, up)

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		if kind == "pellet" or kind == "pip":
			queue_free()
		else:
			_finish(global_position, null)
		return
	velocity.y -= gravity * delta
	if homing_target != null:
		if is_instance_valid(homing_target) and homing_target.is_inside_tree() and not homing_target.get("_dead"):
			var goal: Vector3
			if homing_target.has_method("seeker_aim_point"):
				goal = homing_target.seeker_aim_point()
			else:
				goal = homing_target.global_position + Vector3.UP * (0.9 if homing_target.is_in_group("enemy") else 0.0)
			var aim := goal - global_position
			if aim.length() < 1.0:
				_finish(global_position, homing_target)
				return
			var spd := velocity.length()
			# Steering tightens the longer a rocket flies, and it goes straight in for the last few metres
			turn_rate += delta * 6.0
			var k: float = 1.0 if aim.length() < 6.0 else clamp(turn_rate * delta, 0.0, 1.0)
			velocity = velocity.normalized().slerp(aim.normalized(), k) * spd
		else:
			homing_target = null
	if kind == "seeker":
		_trail_t -= delta
		if _trail_t <= 0.0:
			_trail_t = 0.045
			FX.dust(global_position - velocity.normalized() * 0.3, 1, 0.32, Color(color.lerp(Color(0.8, 0.8, 0.82), 0.6), 0.6), 0.2)
	var from := global_position
	var to := from + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	q.exclude = exclude
	if team == "player":
		q.collision_mask = LAYER_WORLD | LAYER_ENEMY | (LAYER_TARGET if at_bosses or not kind.begins_with("pip") else 0)
	else:
		q.collision_mask = LAYER_WORLD | LAYER_PLAYER
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		_normal = hit.normal
		_finish(hit.position, hit.collider)
		return
	global_position = to
	if kind == "bolt" or kind == "mortar" or kind == "seeker" or kind == "frost":
		_orient()

func _finish(pos: Vector3, collider: Object) -> void:
	if explode_radius > 0.0:
		FX.explosion(pos, explode_radius * 1.2, color)
		_area_damage(pos)
		if collider != null:
			var direct := FX.damage_target(collider)
			if direct != null and not direct.is_in_group("enemy" if team == "player" else "player"):
				direct.take_damage(damage, global_position, kind)
	else:
		if kind == "pellet" or kind == "pip":
			FX.sparks(pos, color, 3, 3.0)
		else:
			FX.flash(pos, color, 0.25, 0.1)
			FX.sparks(pos, color, 8, 5.0)
			if collider != null and FX.damage_target(collider) == null:
				FX.scorch(pos, _normal, 0.18 if kind != "frost" else 0.1)
				Sfx.play_at("imp_world_metal" if kind == "bolt" else "imp_world_dirt", pos, -12.0)
		if collider != null:
			var t := FX.damage_target(collider)
			if t != null:
				t.take_damage(damage, global_position, kind)
	if target_marker != null and is_instance_valid(target_marker):
		target_marker.queue_free()
	queue_free()

func _area_damage(pos: Vector3) -> void:
	var group := "enemy" if team == "player" else "player"
	for n in get_tree().get_nodes_in_group(group):
		var d: float = n.global_position.distance_to(pos)
		if d < explode_radius:
			n.take_damage(damage * (1.0 - d / explode_radius * 0.5), pos, kind)
