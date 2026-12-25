class_name ShipScene
extends Node3D
## The Tuppence coming in over a world and setting down on its pad, and lifting off again. The same for all thirteen; any key cuts it short.

static var wanted := true         # the tests go without
## What her jets blow off the ground, where that is not plain dust.
const DUST := {
	"tessaly": Color(0.80, 0.88, 1.0, 0.6), "halcyon": Color(0.9, 0.92, 0.98, 0.35), "seren": Color(0.95, 0.93, 0.98, 0.4),
	"embrys": Color(0.3, 0.26, 0.26, 0.5),
	"kaldra": Color(0.62, 0.4, 0.3, 0.5), "solenne": Color(0.9, 0.76, 0.54, 0.5), "oriel": Color(0.9, 0.84, 0.68, 0.45), "vesper": Color(0.6, 0.62, 0.68, 0.4),
}
var w: EpisodeWorld
var ship: Node3D
var home := Vector3.ZERO          # where she stands on the pad
var cam: Camera3D
var _skip := false
var _hidden: Array[CanvasItem] = []
var _jets: Array[MeshInstance3D] = []       # two astern, two underneath
var _puff := 0.0
var _jolt := 0.0
var _hint: Label
var _aboard: Array[Node3D] = []           # whoever stands by the ship when she is down travels in her

# ================================================================== the two scenes
## In over the land and down on to the pad. `first` is somebody's first sight of this world: that one takes its time, and ends in the dark.
static func land(world: EpisodeWorld, first: bool) -> void:
	var s := _begin(world)
	world.hud.fade.color.a = 1.0
	s.ship.global_position = s.home + Vector3(0, 60, -300)
	for i in 8:
		await s.get_tree().process_frame       # the cliffs and the port are still being put in place
	world.hud.fade_to(0.0, 0.7)
	Sfx.play("ship_bolt_in", -8.0)
	Structures.ship_landed(s.ship, false)
	var a := s.home + Vector3(-46, 88, -330)
	var b := s.home + Vector3(-16, 46, -170)
	var c := s.home + Vector3(0, 24, -52)
	var now := {"eye": Vector3.INF, "down": false}       # what the steps below remember from one to the next
	await s._over(4.2 if first else 2.6, func(k: float, delta: float):
		var e := 1.0 - pow(1.0 - k, 1.6)
		var at := a.lerp(b, e).lerp(b.lerp(c, e), e)
		var on := minf(e + 0.02, 1.02)
		var way := (a.lerp(b, on).lerp(b.lerp(c, on), on) - at).normalized()
		s._pose(at, atan2(way.x, way.z), asin(way.y) * 0.6, 0.16 * (1.0 - k))
		s._burn(0.9 - 0.5 * k, 0.0)
		var want := at + Basis(Vector3.UP, atan2(way.x, way.z)) * Vector3(8.5 - 5.0 * k, 6.0, -20.0 + 3.0 * k)
		var eye: Vector3 = want if now["eye"] == Vector3.INF else (now["eye"] as Vector3).lerp(want, 1.0 - exp(-7.0 * delta))
		eye.y = maxf(eye.y, Terrain.height_at(eye.x, eye.z) + 3.0)
		now["eye"] = eye
		s._film(eye, at + way * 16.0 + Vector3.UP * 1.5, 58.0, delta))
	var spot := s._stand()
	var legs := Models.part(s.ship.get_meta("model"), "gear") as Node3D
	var ramp := Models.part(s.ship.get_meta("model"), "ramp") as Node3D
	var legs_at := legs.position
	var ramp_at := ramp.position
	await s._over(4.4 if first else 3.4, func(k: float, delta: float):
		var fall := clampf(k / 0.72, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - fall, 2.4)
		var rest := clampf((k - 0.72) / 0.28, 0.0, 1.0)
		var sag := -0.16 * sin(minf(rest * 3.0, 1.0) * PI) if now["down"] else 0.0
		var sway := (1.0 - e) * 0.05
		s._pose(s.home + Vector3(0, 13.0 * (1.0 - e) + sag, -4.0 * (1.0 - e)), sin(k * 7.0) * sway, 0.10 * (1.0 - e), sin(k * 9.0) * sway)
		legs.visible = k > 0.12
		legs.position = legs_at + Vector3(0, 1.3 * (1.0 - smoothstep(0.12, 0.4, k)), 0)
		s._burn(0.3 * (1.0 - e), (1.0 - smoothstep(0.68, 0.76, k)) * 0.9)
		s._dust(delta, (1.0 - smoothstep(0.7, 0.8, k)) * smoothstep(0.05, 0.4, k))
		if fall >= 1.0 and not now["down"]:
			now["down"] = true
			s._jolt = 0.35
			Sfx.play("land_hard", -3.0)
			Sfx.play("engine", -4.0)
			s._ring()
		ramp.visible = now["down"]
		Models.part(s.ship.get_meta("model"), "tail_door").visible = not now["down"]
		ramp.position = ramp_at + Vector3(0, 0.9, 1.6) * (1.0 - smoothstep(0.0, 0.8, rest))
		s._film(spot, s.ship.global_position + Vector3(0, 3.0 - 0.8 * e, 0), 52.0 - 6.0 * k, delta))
	legs.position = legs_at
	ramp.position = ramp_at
	if s._skip or first:
		await world.hud.fade_to(1.0, 0.3).finished
	s._pose(s.home, 0.0, 0.0, 0.0)
	Structures.ship_landed(s.ship, true)
	s._end()
	if not first:
		world.hud.fade_to(0.0, 0.5)

## Up off the pad, round, and away over the land. Leaves the screen dark. `wing`: a ship that goes with her.
static func leave(world: EpisodeWorld, wing: Node3D = null, brief := false) -> void:
	await world.hud.fade_to(1.0, 0.5).finished
	if not wanted:
		return
	var s := _begin(world)
	var from := wing.global_position if wing else Vector3.ZERO
	var spot := s._stand()
	var legs := Models.part(s.ship.get_meta("model"), "gear") as Node3D
	var legs_at := legs.position
	Structures.ship_landed(s.ship, false)
	legs.visible = true
	world.hud.fade_to(0.0, 0.5)
	Sfx.play("ship_launch", -4.0)
	await s._over(2.6, func(k: float, delta: float):
		var e := smoothstep(0.18, 1.0, k)
		s._pose(s.home + Vector3(0, 9.0 * e, 0), PI * smoothstep(0.42, 1.0, k), 0.10 * e, sin(k * 8.0) * 0.03)
		legs.position = legs_at + Vector3(0, 1.3 * smoothstep(0.4, 0.75, k), 0)
		legs.visible = k < 0.75
		s._burn(0.25 + 0.4 * k, smoothstep(0.0, 0.15, k))
		s._dust(delta, smoothstep(0.02, 0.2, k) * (1.0 - smoothstep(0.55, 0.9, k)))
		s._jolt = maxf(s._jolt, 0.05 * (1.0 - k))
		if wing:
			wing.global_position = from + Vector3(0, 10.0 * e, 0)
		s._film(spot, s.ship.global_position + Vector3(0, 2.6, 0), 50.0, delta))
	legs.visible = false
	legs.position = legs_at
	if not s._skip and not brief:
		var high := s.home + Vector3(-22, 0, -64)
		high.y = maxf(s.home.y + 9.0, Terrain.height_at(high.x, high.z) + 7.0)
		Sfx.play("ship_afterburner", -5.0)
		await s._over(3.0, func(k: float, delta: float):
			var e := k * k * (0.55 + 0.45 * k)
			s._pose(s.home + Vector3(0, 9.0 + 140.0 * e, -380.0 * e), PI, 0.36 * minf(k * 3.0, 1.0) - 0.1, 0.22 * sin(k * PI))
			s._burn(1.0 + 1.3 * k, 0.0)
			if wing:
				wing.global_position = from + Vector3(14.0 * e, 10.0 + 150.0 * e, -390.0 * e)
			s._film(high, s.ship.global_position + Vector3(0, 1.0, 0), 56.0, delta))
	await world.hud.fade_to(1.0, 0.45).finished
	Sfx.loop("engine", "ship_engine", false)

# ================================================================== what both are made of
static func _begin(world: EpisodeWorld) -> ShipScene:
	var s := ShipScene.new()
	s.w = world
	s.ship = world.ship_root
	s.home = s.ship.global_position
	world.add_child(s)
	world._launching = true
	DialogueUI.open = true
	world.player.controls_enabled = false
	world.player.visible = false
	world.pip.visible = false
	for c in world.hud.get_children():
		if c is CanvasItem and c != world.hud.fade and c.visible:
			c.visible = false
			s._hidden.append(c)
	for n: Node3D in s.get_tree().get_nodes_in_group("npc"):
		if n.visible and n.global_position.distance_to(s.home) < 13.0 and n.get("display_name") in ["Dr. Ilsa Varn", "Silas Korr",
				"Sefa Ondine", "Rina Vega", "Lio", "Wren"]:
			n.visible = false
			s._aboard.append(n)
	s.cam = Camera3D.new()
	s.cam.far = 2500.0
	s.add_child(s.cam)
	for k in 4:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.66 if k < 2 else 0.5
		cone.bottom_radius = 0.02
		cone.height = 1.0
		cone.radial_segments = 24
		cone.rings = 6
		cone.cap_top = false
		cone.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/flame.gdshader")
		m.set_shader_parameter("color", Color(0.25, 0.65, 1.0))
		m.set_shader_parameter("power", 1.9)
		var side := 1.0 if k % 2 == 0 else -1.0
		var j := Build.mesh(s.ship, cone, m, Vector3(2.7 * side, 2.8, -5.6) if k < 2 else Vector3(2.7 * side, 2.0, 0.4),
			Vector3(90, 0, 0) if k < 2 else Vector3.ZERO, false)
		j.set_meta("at", j.position)
		j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s._jets.append(j)
	s._hint = UI.label("any key to skip", 16, UI.MUTED)
	s._hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	s._hint.modulate.a = 0.0
	world.hud.add_child(s._hint)
	s.create_tween().tween_property(s._hint, "modulate:a", 0.75, 0.6).set_delay(1.0)
	return s

func _end() -> void:
	for j in _jets:
		j.queue_free()
	_hint.queue_free()
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	w.player.visible = true
	w.pip.visible = true
	for n in _aboard:
		n.visible = true
	w.player.camera.make_current()
	w._launching = false
	DialogueUI.open = false
	Sfx.loop("engine", "ship_engine", false)
	queue_free()

func _exit_tree() -> void:
	DialogueUI.open = false

func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		_skip = true
		get_viewport().set_input_as_handled()

## Calls `each` every frame, with how far on it is, 0 to 1, until the time is up or a key is pressed.
func _over(seconds: float, each: Callable) -> void:
	var t := 0.0
	while t < seconds and not _skip:
		var delta := minf(get_process_delta_time(), 0.1)
		t += delta
		each.call(minf(t / seconds, 1.0), delta)
		cam.current = true
		await get_tree().process_frame

func _pose(at: Vector3, yaw: float, pitch: float, roll: float) -> void:
	ship.global_position = at
	ship.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, roll)

## How hard the engines burn: astern, and underneath to hover.
func _burn(astern: float, under: float) -> void:
	Sfx.loop("engine", "ship_engine", true, -14.0 + 7.0 * maxf(astern, under), 0.75 + 0.35 * maxf(astern, under * 0.8))
	for k in 4:
		var hard := astern if k < 2 else under
		var j := _jets[k]
		j.visible = hard > 0.03
		var long := (4.4 if k < 2 else 2.6) * hard * randf_range(0.93, 1.07)
		j.scale = Vector3(1, maxf(long, 0.01), 1)
		j.position = (j.get_meta("at") as Vector3) + (Vector3(0, 0, -long * 0.5) if k < 2 else Vector3(0, -long * 0.5, 0))

func _tone() -> Color:
	var c: Color = DUST.get(Game.location if Game.location in DUST else String(w.name).to_lower(), Color(0.72, 0.66, 0.54, 0.5))
	return Color(c.lerp(Color.WHITE, 0.3), c.a * 1.55)

func _dust(delta: float, hard: float) -> void:
	_puff -= delta * hard
	if hard <= 0.02 or _puff > 0.0:
		return
	_puff = 0.045
	var a := randf() * TAU
	var r := randf_range(1.0, 4.5)
	FX.dust(home + Vector3(sin(a) * r, 0.3, cos(a) * r), 3, randf_range(1.1, 1.9), _tone(), 9.0, 1.3)

## The last of it, all round, as she touches down.
func _ring() -> void:
	for k in 14:
		var a := k * TAU / 14.0
		FX.dust(home + Vector3(sin(a) * 3.0, 0.3, cos(a) * 4.0), 3, 1.6, _tone(), 7.5, 1.5)

func _film(from: Vector3, at: Vector3, lens: float, delta: float) -> void:
	_jolt = move_toward(_jolt, 0.0, delta * 0.8)
	var t := Time.get_ticks_msec() * 0.001
	var shake := Vector3(sin(t * 41.0), sin(t * 53.0 + 1.0), sin(t * 47.0 + 2.0)) * _jolt * 0.35
	cam.fov = lens
	cam.look_at_from_position(from + shake, at + shake * 0.5)

## The best place low by the pad: nothing before her, and as little as can be that crowds the picture from the sides.
func _stand() -> Vector3:
	var space := w.get_world_3d().direct_space_state
	var sight := Sight.new(w, home, 27.0, [ship])
	var mask: Array[RID] = [(ship.get_meta("body") as StaticBody3D).get_rid()]
	var best := home + Vector3(15, 9, -17)
	var least := 60.0
	for far: float in [18.0, 22.0, 15.0]:
		for deg: float in [135.0, 225.0, 115.0, 245.0, 60.0, 300.0, 160.0, 200.0, 90.0, 270.0, 45.0, 315.0]:
			var d := Basis(Vector3.UP, deg_to_rad(deg)) * Vector3(0, 0, far)
			var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(home + d + Vector3.UP * 14.0, home + d - Vector3.UP * 12.0, 1, mask))
			if top.is_empty() or absf(top["position"].y - home.y) > 3.5:
				continue
			var at: Vector3 = top["position"] + Vector3.UP * 1.5
			var bad := _crowded(sight, at, d, far, least)
			if bad < least:
				least = bad
				best = at
			if least <= 0.0:
				return best
	return best

## How much there is in the way at a place, up to `enough`.
func _crowded(sight: Sight, at: Vector3, d: Vector3, far: float, enough: float) -> float:
	var bad := 0.0 if sight.roomy(at, 1.2) else 12.0
	var across := d.normalized().cross(Vector3.UP)
	# Not from the top of a crate or a roof, whose edge would be in the picture
	for k in 4:
		var side := at + Vector3(2.4, 0, 0).rotated(Vector3.UP, k * PI * 0.5)
		bad += 4.0 if sight.clear(side, side - Vector3.UP * 2.6) else 0.0
	for h: float in [1.6, 4.0, 10.0]:
		bad += 0.0 if sight.clear(at, home + Vector3(0, h, 0)) else 6.0
	for k in 9:
		if bad >= enough:
			return bad
		bad += 0.0 if sight.clear(at, home + across * (k - 4) * 1.6 + Vector3(0, 2.6, 0)) else 5.0
	# As wide as the lens is, near by and as far as she stands
	for k in 15:
		var way := (-d).normalized().rotated(Vector3.UP, (k - 7) * 0.1)
		for up: float in [-0.13, 0.06, 0.3]:
			if bad >= enough:
				return bad
			if not sight.clear(at, at + (way + Vector3.UP * up) * 7.5):
				bad += 3.0
			elif up > 0.0 and not sight.clear(at, at + (way + Vector3.UP * up) * (far - 3.0)):
				bad += 0.7
	return bad
