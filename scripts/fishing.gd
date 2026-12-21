extends Node3D
## Fishing off the end of the home dock: cast, wait for a bite, press E in time.

const Toon = preload("res://scripts/toon.gd")

const FISH := {
	"sardine": {"name": "Sardine", "glass": 3, "color": Color(0.62, 0.72, 0.85), "size": 0.7},
	"snapper": {"name": "Red Snapper", "glass": 8, "color": Color(0.92, 0.35, 0.3), "size": 1.0},
	"moonfish": {"name": "Moonfish", "glass": 20, "color": Color(0.8, 0.75, 1.0), "size": 1.1},
	"galefish": {"name": "Golden Galefish", "glass": 50, "color": Color(1.0, 0.8, 0.2), "size": 1.3},
}
const ORDER := ["sardine", "snapper", "moonfish", "galefish"]

var main: Node
var phase := "idle"
var timer := 0.0
var nibble_timer := 0.0
var dunk := 0.0
var bobber_pos := Vector3.ZERO
var rod_pivot: Node3D
var bobber: Node3D
var line: MeshInstance3D
var line_mesh := ImmediateMesh.new()
var fish_node: Node3D
var fish_t := 0.0
var fish_from := Vector3.ZERO
var fish_kind := ""
var cast_t := 0.0


func _ready() -> void:
	rod_pivot = Node3D.new()
	add_child(rod_pivot)
	Toon.add(rod_pivot, Toon.cyl(0.03, 0.06, 2.4, 6), Color(0.55, 0.36, 0.18), Vector3(0, 1.2, 0))
	Toon.add(rod_pivot, Toon.cyl(0.09, 0.09, 0.2, 8), Color(0.3, 0.3, 0.35), Vector3(0, 0.35, 0), Vector3(0, 0, 90))
	bobber = Node3D.new()
	add_child(bobber)
	Toon.add(bobber, Toon.sphere(0.16), Color(0.95, 0.25, 0.2), Vector3(0, 0.05, 0))
	Toon.add(bobber, Toon.sphere(0.12), Color(0.98, 0.97, 0.94), Vector3(0, 0.2, 0))
	line = MeshInstance3D.new()
	line.mesh = line_mesh
	line.material_override = Toon.unshaded(Color(0.95, 0.95, 0.95, 0.8), true)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	visible = false


func start() -> void:
	var p: CharacterBody3D = main.player
	main.state = "fish"
	p.controls_enabled = false
	p.velocity = Vector3.ZERO
	p.facing = Vector3(0, 0, -1)
	visible = true
	phase = "cast"
	cast_t = 0.0
	bobber_pos = Vector3(p.global_position.x + randf_range(-1.5, 1.5), 0.0, p.global_position.z - randf_range(5.5, 7.5))
	main.play_sfx("swing")


func stop() -> void:
	phase = "idle"
	visible = false
	if fish_node:
		fish_node.queue_free()
		fish_node = null
	main.state = "play"
	main.player.controls_enabled = true
	main.player.input_lock = 0.2
	main.dialog_closed_frame = Engine.get_process_frames()
	main.hud.set_prompt("")


func _process(delta: float) -> void:
	if phase == "idle":
		return
	var p: CharacterBody3D = main.player
	rod_pivot.global_position = p.global_position + Vector3(0.35, 0.95, -0.25)
	var tilt := -0.9
	if phase == "cast":
		cast_t += delta
		tilt = lerpf(0.6, -0.9, clampf(cast_t / 0.45, 0.0, 1.0))
	elif phase == "reel":
		tilt = -0.2
	rod_pivot.rotation = Vector3(tilt, 0, 0)
	var tip := rod_pivot.to_global(Vector3(0, 2.4, 0))
	var sea: float = main.wave_height(bobber_pos.x, bobber_pos.z)
	dunk = move_toward(dunk, 0.0, delta * 1.5)
	var bob_target := Vector3(bobber_pos.x, sea - dunk, bobber_pos.z)
	if phase == "cast":
		var k := clampf(cast_t / 0.7, 0.0, 1.0)
		bobber.global_position = tip.lerp(bob_target, k) + Vector3.UP * sin(k * PI) * 2.5
		if k >= 1.0:
			phase = "wait"
			timer = randf_range(2.5, 7.0)
			nibble_timer = randf_range(0.8, 2.0)
			main.spawn_burst(bob_target, Color(0.9, 0.97, 1.0), 8, 0.12)
			main.play_sfx("splash")
	else:
		bobber.global_position = bob_target
	_draw_line(tip, bobber.global_position + Vector3.UP * 0.2)

	var stop_pressed := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("move_back")
	match phase:
		"cast":
			main.hud.set_prompt("")
		"wait":
			main.hud.set_prompt("Wait for a bite...      Space  Stop fishing")
			timer -= delta
			nibble_timer -= delta
			if nibble_timer <= 0.0:
				nibble_timer = randf_range(1.0, 2.5)
				dunk = 0.12
				main.play_sfx("tick")
			if Input.is_action_just_pressed("interact"):
				main.hud.show_message("Too early! Wait for the bobber to dive.", 2.0)
				_recast()
			elif stop_pressed:
				stop()
			elif timer <= 0.0:
				phase = "bite"
				timer = 0.85
				dunk = 0.6
				main.spawn_burst(bob_target, Color(0.9, 0.97, 1.0), 14, 0.18)
				main.play_sfx("splash")
				main.hud.flash(Color(1, 1, 1, 0.12), 0.1)
		"bite":
			main.hud.set_prompt("!!  E  Reel in!  !!")
			dunk = maxf(dunk, 0.45)
			timer -= delta
			if Input.is_action_just_pressed("interact"):
				_catch()
			elif timer <= 0.0:
				main.hud.show_message("It got away...", 2.0)
				_recast()
		"reel":
			main.hud.set_prompt("")
			fish_t += delta / 0.7
			if fish_node:
				var to := p.global_position + Vector3(0, 1.6, 0)
				fish_node.global_position = fish_from.lerp(to, fish_t) + Vector3.UP * sin(fish_t * PI) * 3.0
				fish_node.rotation.z += delta * 14.0
			if fish_t >= 1.0:
				_land_fish()


func _recast() -> void:
	phase = "cast"
	cast_t = 0.0
	bobber_pos = Vector3(main.player.global_position.x + randf_range(-1.5, 1.5), 0.0, main.player.global_position.z - randf_range(5.5, 7.5))
	main.play_sfx("swing")


func _pick_fish() -> String:
	var r := randf()
	if r < 0.05:
		return "galefish"
	if main.night > 0.5 and r < 0.35:
		return "moonfish"
	if r < 0.45:
		return "snapper"
	return "sardine"


func _catch() -> void:
	fish_kind = _pick_fish()
	var f: Dictionary = FISH[fish_kind]
	phase = "reel"
	fish_t = 0.0
	fish_from = bobber.global_position
	fish_node = Node3D.new()
	add_child(fish_node)
	var s: float = f.size
	Toon.add(fish_node, Toon.sphere(0.35), f.color, Vector3.ZERO, Vector3.ZERO, Vector3(1.6, 0.8, 0.55) * s)
	var tail := PrismMesh.new()
	tail.size = Vector3(0.5, 0.45, 0.12)
	Toon.add(fish_node, tail, f.color.darkened(0.2), Vector3(-0.65 * s, 0, 0), Vector3(0, 0, 90), Vector3.ONE * s)
	Toon.add(fish_node, Toon.sphere(0.06), Color(0.1, 0.1, 0.12), Vector3(0.38 * s, 0.08 * s, 0.17 * s))
	fish_node.global_position = fish_from
	main.spawn_burst(fish_from, Color(0.9, 0.97, 1.0), 20, 0.22)
	main.play_sfx("splash")


func _land_fish() -> void:
	var f: Dictionary = FISH[fish_kind]
	var first: bool = not main.fish_log.has(fish_kind)
	main.fish_log[fish_kind] = int(main.fish_log.get(fish_kind, 0)) + 1
	main.glass += int(f.glass)
	main.spawn_burst(main.player.global_position + Vector3(0, 1.6, 0), Color(1, 0.95, 0.6), 16, 0.2)
	if fish_node:
		fish_node.queue_free()
		fish_node = null
	var msg := "Caught a %s!  +%d sea glass" % [f.name, f.glass]
	if first:
		msg += "\nNew entry in your fish log (%d/%d)" % [main.fish_log.size(), ORDER.size()]
		main.play_sfx("chime")
	else:
		main.play_sfx("pop")
	main.hud.show_message(msg, 3.0)
	main.save_game()
	_recast()


func _draw_line(a: Vector3, b: Vector3) -> void:
	line_mesh.clear_surfaces()
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var steps := 10
	for i in steps + 1:
		var k := float(i) / steps
		var pt := a.lerp(b, k) + Vector3.DOWN * sin(k * PI) * 0.6
		line_mesh.surface_add_vertex(line.to_local(pt))
	line_mesh.surface_end()
