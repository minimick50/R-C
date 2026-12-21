extends Node3D
# The Grapple Hook: fires a line at a hook ring in view, then reels the player in
# and drops them on the ledge beside it.

const Toon = preload("res://scripts/toon.gd")
const RANGE := 30.0
const SHOOT_SPEED := 70.0
const PULL_SPEED := 24.0
const ENEMY_RANGE := 18.0

var main: Node
var points: Array = []          # {"pos": ring world pos, "land": landing spot}
var target = null               # current aimed point (Dictionary) or null
var mode := "idle"              # idle, shoot, pull
var tip := Vector3.ZERO
var active = null
var rope: MeshInstance3D
var rope_mesh: ImmediateMesh
var hook: Node3D
var marker: Node3D
var marker_t := 0.0
var yank_t := 0.0
var yank_from := Vector3.ZERO
var yank_to := Vector3.ZERO


func _ready() -> void:
	rope_mesh = ImmediateMesh.new()
	rope = MeshInstance3D.new()
	rope.mesh = rope_mesh
	var rm := Toon.unshaded(Color(0.3, 0.2, 0.1))
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	rope.material_override = rm
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rope)
	hook = Node3D.new()
	Toon.add(hook, Toon.cyl(0.0, 0.18, 0.4, 6), Color(0.75, 0.75, 0.8), Vector3.ZERO, Vector3(90, 0, 0))
	Toon.add(hook, Toon.box(Vector3(0.5, 0.08, 0.08)), Color(0.75, 0.75, 0.8), Vector3(0, 0, 0.12))
	hook.visible = false
	add_child(hook)
	for hm in hook.get_children():
		if hm is GeometryInstance3D:
			hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker = Node3D.new()
	for i in 4:
		var m := Toon.add(marker, Toon.box(Vector3(0.12, 0.45, 0.12)), Color(1.0, 0.85, 0.2),
			Vector3(cos(i * PI / 2.0), sin(i * PI / 2.0), 0) * 0.95, Vector3(0, 0, rad_to_deg(i * PI / 2.0) + 90.0), Vector3.ONE, false)
		m.material_override = Toon.unshaded(Color(1.0, 0.85, 0.2))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	add_child(marker)


func add_point(pos: Vector3, land: Vector3) -> void:
	points.append({"pos": pos, "land": land})


func busy() -> bool:
	return mode != "idle"


func _find_target() -> Variant:
	var p: Node3D = main.player
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var fwd := -cam.global_transform.basis.z
	var flat_fwd := Vector3(fwd.x, 0, fwd.z).normalized()
	var eye: Vector3 = p.global_position + Vector3.UP * 1.2
	var best = null
	var best_score := 999.0
	for pt in points:
		var to: Vector3 = pt.pos - eye
		var d := to.length()
		if d > RANGE or d < 2.5:
			continue
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() < 1.0:
			continue
		var ang := flat_fwd.angle_to(flat.normalized())
		if ang > deg_to_rad(40.0):
			continue
		var q := PhysicsRayQueryParameters3D.create(eye, pt.pos, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.position.distance_to(pt.pos) > 1.2:
			continue
		var score := ang * 10.0 + d * 0.05
		if score < best_score:
			best_score = score
			best = {"pos": pt.pos, "land": pt.land, "score": score}
	return best


func _yankable(e: Node) -> bool:
	if not is_instance_valid(e) or not e.is_inside_tree() or e.get("dead"):
		return false
	if e.is_in_group("grapple_targets"):
		return e.can_grapple() if e.has_method("can_grapple") else true
	var sc = e.get_script()
	return sc == main.EnemyScript or sc == main.CrabScript or sc == main.PirateScript


func _enemy_pos(e: Node3D) -> Vector3:
	if e.has_method("grapple_point"):
		return e.grapple_point()
	return e.global_position + Vector3.UP * 0.7 * float(e.get("size") if e.get("size") != null else 1.0)


func _find_enemy() -> Variant:
	var p: Node3D = main.player
	var eye: Vector3 = p.global_position + Vector3.UP * 1.2
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var fwd := -cam.global_transform.basis.z
	var flat_fwd := Vector3(fwd.x, 0, fwd.z).normalized()
	var cands: Array = []
	if main.lock_target != null and _yankable(main.lock_target):
		cands = [main.lock_target]
	else:
		cands = get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("grapple_targets")
	var best = null
	var best_score := 999.0
	for e in cands:
		if not _yankable(e):
			continue
		var ep := _enemy_pos(e)
		var to: Vector3 = ep - eye
		var d := to.length()
		if d > ENEMY_RANGE or d < 3.0:
			continue
		var flat := Vector3(to.x, 0, to.z)
		var ang := flat_fwd.angle_to(flat.normalized()) if flat.length() > 0.5 else 0.0
		if ang > deg_to_rad(30.0) and e != main.lock_target:
			continue
		var space := get_world_3d().direct_space_state
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, ep, 1)).is_empty() \
				and not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, ep + Vector3.UP * 0.8, 1)).is_empty():
			continue
		var score := ang * 10.0 + d * 0.05
		if score < best_score:
			best_score = score
			best = {"pos": ep, "enemy": e, "score": -1.0 if e == main.lock_target else score}
	return best


func can_use() -> bool:
	var p = main.player
	return main.has_grapple and main.state == "play" and p.controls_enabled and not p.in_boat \
		and not p.swimming and p.input_lock <= 0.0 and mode == "idle"


func _physics_process(delta: float) -> void:
	var p: CharacterBody3D = main.player
	if p == null:
		return
	marker_t += delta
	if mode == "idle":
		target = null
		if can_use():
			var ring = _find_target()
			var foe = _find_enemy()
			target = ring
			if foe != null and (ring == null or foe.score < ring.score):
				target = foe
		marker.visible = target != null
		if target != null:
			var cam := get_viewport().get_camera_3d()
			marker.global_position = _enemy_pos(target.enemy) if target.has("enemy") else target.pos
			if cam:
				marker.look_at(cam.global_position, Vector3.UP)
			marker.rotate_object_local(Vector3.FORWARD, marker_t * 2.0)
			marker.scale = Vector3.ONE * (1.0 + 0.12 * sin(marker_t * 8.0))
		rope.visible = false
		hook.visible = false
		return
	marker.visible = false
	var hand: Vector3 = p.global_position + Vector3.UP * 1.1
	if mode == "shoot":
		if active.has("enemy"):
			if not _yankable(active.enemy):
				cancel()
				return
			active.pos = _enemy_pos(active.enemy)
		tip = tip.move_toward(active.pos, SHOOT_SPEED * delta)
		if tip.distance_to(active.pos) < 0.05 and active.has("enemy"):
			_start_yank(active.enemy)
		elif tip.distance_to(active.pos) < 0.05:
			mode = "pull"
			main.play_sfx("clang")
			main.spawn_burst(active.pos, Color(1, 0.9, 0.5), 10, 0.08)
	elif mode == "yank":
		var e = active.enemy
		yank_t += delta
		if not is_instance_valid(e) or yank_t >= 0.3:
			if is_instance_valid(e):
				e.velocity = Vector3.ZERO
			mode = "idle"
			rope.visible = false
			hook.visible = false
			return
		var f := yank_t / 0.3
		var np := yank_from.lerp(yank_to, 1.0 - (1.0 - f) * (1.0 - f))
		np.y = yank_from.y + sin(f * PI) * 1.2
		e.global_position = np
		e.velocity = Vector3.ZERO
		tip = _enemy_pos(e)
	elif mode == "pull":
		tip = active.pos
		var dest: Vector3 = active.land
		var step := PULL_SPEED * delta
		var to: Vector3 = dest - p.global_position
		p.velocity = Vector3.ZERO
		if to.length() <= step:
			p.global_position = dest
			p.velocity = Vector3.ZERO
			p.grappling = false
			mode = "idle"
			main.play_sfx("tick")
		else:
			p.global_position += to.normalized() * step
			var flat := Vector3(to.x, 0, to.z)
			if flat.length() > 0.2:
				p.facing = flat.normalized()
	_draw_rope(hand, tip)


func fire() -> bool:
	if target == null or not can_use():
		return false
	active = target
	target = null
	mode = "shoot"
	tip = main.player.global_position + Vector3.UP * 1.1
	main.player.grappling = true
	main.player.velocity = Vector3.ZERO
	main.play_sfx("whirr")
	return true


func _start_yank(e: Node3D) -> void:
	var p: Node3D = main.player
	p.grappling = false
	if e.has_method("on_grappled"):
		e.on_grappled()
		mode = "idle"
		rope.visible = false
		hook.visible = false
		return
	mode = "yank"
	yank_t = 0.0
	yank_from = e.global_position
	var away: Vector3 = e.global_position - p.global_position
	away.y = 0.0
	yank_to = p.global_position + away.normalized() * 1.9
	yank_to.y = maxf(yank_from.y, p.global_position.y)
	main.play_sfx("hit")
	main.spawn_burst(_enemy_pos(e), Color(1, 0.95, 0.6), 10, 0.1)
	if e.has_method("grapple_stun"):
		e.grapple_stun()
	elif "hurt_timer" in e:
		e.hurt_timer = 1.2


func cancel() -> void:
	if mode != "idle":
		mode = "idle"
		main.player.grappling = false
	rope.visible = false
	hook.visible = false


func _draw_rope(a: Vector3, b: Vector3) -> void:
	rope.visible = true
	hook.visible = true
	hook.global_position = b
	if a.distance_to(b) > 0.1:
		hook.look_at(b + (b - a), Vector3.UP)
	rope_mesh.clear_surfaces()
	rope_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var cam := get_viewport().get_camera_3d()
	var view: Vector3 = (cam.global_position - a).normalized() if cam else Vector3.UP
	var side := (b - a).cross(view).normalized() * 0.06
	var n := 10
	var sag := 0.0 if mode == "pull" else 0.4
	var pts: Array[Vector3] = []
	for i in n + 1:
		var f := float(i) / n
		pts.append(a.lerp(b, f) + Vector3.DOWN * sin(f * PI) * sag)
	for i in n:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		rope_mesh.surface_add_vertex(p0 - side)
		rope_mesh.surface_add_vertex(p0 + side)
		rope_mesh.surface_add_vertex(p1 + side)
		rope_mesh.surface_add_vertex(p0 - side)
		rope_mesh.surface_add_vertex(p1 + side)
		rope_mesh.surface_add_vertex(p1 - side)
	rope_mesh.surface_end()
