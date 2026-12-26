class_name NewGear
extends BossReveal
## Something new for the courier: he holds it up to the sky, with its name and what it does. Any key cuts it short.

const RAYS := preload("res://shaders/rays.gdshader")
const LONG := 3.3

var tint := Color.WHITE

## `what` as the notification has it: "Got the Frost Lance  (7)  -  rapid ice shards". `held`: he has it in his hands, or on him somewhere.
static func show_off(world: EpisodeWorld, what: String, color: Color, held: bool) -> void:
	if not BossReveal.wanted or Indoors.outside != Vector3.INF or world.player.dead or not world.player.is_on_floor():
		return
	var g := NewGear.new()
	g.w = world
	g.tint = color
	world.add_child(g)
	await g._show(what, held)

func _show(what: String, held: bool) -> void:
	var him := w.player
	_take_over()
	var parts := what.split("  -  ")
	var called := parts[0].trim_prefix("Pip got the ").trim_prefix("Got the ").trim_prefix("Got ").get_slice("  (", 0).to_upper()
	var about := parts[1] if parts.size() > 1 else ""
	_title(called, about.left(1).to_upper() + about.substr(1), tint, "NEW GEAR")
	var at := him.global_position
	var sight := Sight.new(w, at, 5.0, [him, w.pip])
	var from := _angle(sight, at, Vector3(sin(him._facing), 0, cos(him._facing)))
	him.set_physics_process(false)
	him.put_weapon_away(not held)
	him.model.speed = 0.0
	var facing := atan2(from.x, from.z) - 0.42
	var was := him.model.rotation.y
	var hands := at + Basis(Vector3.UP, facing) * Vector3(0.6, 2.35 if held else 2.1, 0.35)
	var glow := _rays()
	var lamp := OmniLight3D.new()
	lamp.light_color = tint.lerp(Color.WHITE, 0.4)
	lamp.omni_range = 4.0
	lamp.light_energy = 0.0
	add_child(lamp)
	lamp.global_position = hands + from * 0.9 + Vector3.UP * 0.3
	if w.pip:
		w.pip.celebrate()
	var side := from.cross(Vector3.UP)
	await _over(LONG, func(k: float):
		var t := k * LONG
		var up := smoothstep(0.15, 0.75, t)
		him.model.rotation.y = lerp_angle(was, facing, smoothstep(0.0, 0.3, t))
		if t > 0.2:
			him.model.pose = "show"
		var shine := up * (1.0 - smoothstep(LONG - 0.4, LONG, t))
		lamp.light_energy = 1.6 * shine
		var e := smoothstep(0.0, 1.0, k)
		cam.fov = 43.0
		cam.look_at_from_position(at + from.rotated(Vector3.UP, lerpf(-0.14, 0.12, e)) * lerpf(4.6, 4.1, e) + Vector3.UP * lerpf(0.9, 1.15, e),
			at + Vector3.UP * 1.66 + side * 0.95)
		var out := (hands - cam.global_position).normalized()
		glow.global_position = hands + out * 1.3
		glow.look_at(cam.global_position, Vector3.UP, true)
		(glow.material_override as ShaderMaterial).set_shader_parameter("on", shine))
	him.model.pose = ""
	him.put_weapon_away(false)
	him._facing = facing
	him.model.rotation.y = facing
	him.set_physics_process(true)
	him.snap_camera_behind()
	_give_back()

## The way to look at him from: his front if there is room, or else wherever there is, with nobody in between.
func _angle(sight: Sight, at: Vector3, front: Vector3) -> Vector3:
	for a: float in [0.42, -0.2, 1.0, -0.8, 1.6, -1.4, 2.2, -2.0, PI]:
		var way := front.rotated(Vector3.UP, a)
		var eye := at + way * 4.6 + Vector3.UP
		if not sight.roomy(eye, 0.35) or not sight.clear(eye, at + Vector3.UP * 1.5) or not sight.clear(eye, at + Vector3.UP * 0.6):
			continue
		var free := true
		for n in get_tree().get_nodes_in_group("npc"):
			var q: Vector3 = (n as Node3D).global_position - at
			q.y = 0.0
			var along := q.dot(way)
			if (n as Node3D).is_visible_in_tree() and along > 0.2 and along < 5.0 and (q - way * along).length() < 1.1:
				free = false
				break
		if free:
			return way
	return front.rotated(Vector3.UP, 0.42)

func _rays() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 5.2
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = RAYS
	mat.set_shader_parameter("tint", tint)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m
