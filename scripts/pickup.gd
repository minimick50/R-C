extends Area3D
## Collectibles: doubloons (currency), limes (health), and the Wind Pearls.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var kind := "glass"   # "glass", "heart", "pearl"
var value := 1
var collected := false
var model: Node3D
var base_y := 0.0
var t := 0.0
var magnet := true
var carried := false
var pearl_id := ""
var glint: MeshInstance3D
var floating := false


func _ready() -> void:
	add_to_group("pickups")
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.9 if kind == "pearl" else 0.6
	cs.shape = sh
	add_child(cs)
	model = Node3D.new()
	add_child(model)
	match kind:
		"glass":
			# Copper, silver and gold coins by value.
			var col := Color(0.78, 0.45, 0.26)
			if value >= 20:
				col = Color(0.95, 0.74, 0.28)
			elif value >= 5:
				col = Color(0.8, 0.82, 0.86)
			var r := 0.26 if value < 5 else (0.3 if value < 20 else 0.36)
			var coin := Toon.add(model, Toon.model("coin"), col, Vector3.ZERO, Vector3.ZERO, Vector3(r, r, r * 0.85))
			coin.material_override = Toon.mat(col, true, 0.02, Color(col.r, col.g, col.b, 0.12))
			Toon.add(model, Toon.model("coin_star"), col.darkened(0.3), Vector3.ZERO, Vector3.ZERO, Vector3(r, r, r * 0.85), false)
			glint = MeshInstance3D.new()
			glint.mesh = FX._star_mesh()
			glint.material_override = FX._flash_mat(Color(1, 1, 1))
			glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			glint.position = Vector3(r * 0.45, r * 0.5, 0.12)
			glint.scale = Vector3.ONE * 0.01
			model.add_child(glint)
		"plank":
			# A lashed bundle of hull planks.
			for k in 3:
				Toon.add(model, Toon.box(Vector3(0.9, 0.08, 0.2)), Color(0.62, 0.47, 0.3).darkened(k * 0.06), Vector3(0, k * 0.09 - 0.09, (k - 1) * 0.06), Vector3(0, (k - 1) * 8, 0))
			for k in 2:
				Toon.add(model, Toon.box(Vector3(0.06, 0.32, 0.3)), Color(0.75, 0.66, 0.45), Vector3(-0.25 + k * 0.5, 0, 0), Vector3.ZERO, Vector3.ONE, false)
		"bomb":
			Toon.add(model, Toon.sphere(0.28, 12, 6), Color(0.16, 0.18, 0.3))
			Toon.add(model, Toon.cyl(0.08, 0.1, 0.1, 8), Color(0.6, 0.62, 0.7), Vector3(0, 0.3, 0))
			Toon.add(model, Toon.sphere(0.06, 6, 3), Color(1.0, 0.8, 0.3), Vector3(0.05, 0.42, 0), Vector3.ZERO, Vector3.ONE, false)
		"heart":
			# A fresh lime: keeps the scurvy off and the health up.
			var lime := Color(0.5, 0.78, 0.22)
			Toon.add(model, Toon.sphere(0.24, 12, 6), lime, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 0.85))
			Toon.add(model, Toon.sphere(0.06, 6, 3), lime.darkened(0.3), Vector3(0.24, 0, 0), Vector3.ZERO, Vector3.ONE, false)
			Toon.add(model, Toon.sphere(0.1, 8, 4), Color(0.25, 0.5, 0.18), Vector3(-0.2, 0.15, 0), Vector3(0, 0, 40), Vector3(1.4, 0.3, 0.7), false)
		"bottle":
			var glass_col := Color(0.45, 0.8, 0.55)
			Toon.add(model, Toon.cyl(0.22, 0.22, 0.6, 12), glass_col, Vector3(0, 0, 0), Vector3(0, 0, 80))
			Toon.add(model, Toon.cyl(0.08, 0.2, 0.2, 12), glass_col, Vector3(-0.38, 0.05, 0), Vector3(0, 0, 80))
			Toon.add(model, Toon.cyl(0.07, 0.07, 0.14, 8), Color(0.7, 0.5, 0.3), Vector3(-0.53, 0.08, 0), Vector3(0, 0, 80))
			Toon.add(model, Toon.box(Vector3(0.35, 0.18, 0.18)), Color(0.98, 0.95, 0.8), Vector3(0.02, 0, 0), Vector3(0, 0, -10), Vector3.ONE, false)
			add_to_group("bottles")
			var glow := OmniLight3D.new()
			glow.light_color = Color(0.6, 1.0, 0.7)
			glow.omni_range = 4.0
			add_child(glow)
		"feather":
			add_to_group("feathers")
			var fm := Toon.add(model, Toon.sphere(0.3, 10, 5), Color(0.98, 0.98, 1.0), Vector3.ZERO, Vector3(0, 0, 25), Vector3(0.35, 1.5, 0.1))
			fm.material_override = Toon.mat(Color(0.98, 0.98, 1.0), true, 0.03, Color(0.7, 0.9, 1.0, 0.5))
			Toon.add(model, Toon.sphere(0.12, 8, 4), Color(0.4, 0.75, 1.0), Vector3(0.12, 0.28, 0), Vector3(0, 0, 25), Vector3(0.6, 1.4, 0.3), false)
			Toon.add(model, Toon.cyl(0.015, 0.015, 0.9, 4), Color(0.85, 0.8, 0.7), Vector3(0, -0.05, 0.03), Vector3(0, 0, 25), Vector3.ONE, false)
			var fl := OmniLight3D.new()
			fl.light_color = Color(0.75, 0.9, 1.0)
			fl.omni_range = 3.0
			fl.light_energy = 0.8
			add_child(fl)
		"pearl":
			magnet = false
			add_to_group("pearls")
			# A rough, dark lodestone wrapped in glowing rune bands, held in an iron cradle.
			Toon.add(model, Toon.sphere(0.5, 7, 4), Color(0.2, 0.22, 0.26), Vector3.ZERO, Vector3(12, 30, 8), Vector3(0.85, 1.15, 0.8))
			Toon.add(model, Toon.sphere(0.36, 6, 3), Color(0.26, 0.28, 0.32), Vector3(0.18, 0.25, -0.1), Vector3(40, 10, 0), Vector3(0.9, 1.0, 0.8))
			for k in 3:
				var band := TorusMesh.new()
				band.inner_radius = 0.43 - absf(k - 1) * 0.1
				band.outer_radius = band.inner_radius + 0.05
				band.rings = 16
				var bi := Toon.add(model, band, Color(0.4, 1.0, 0.85), Vector3(0, (k - 1) * 0.28, 0), Vector3(0, k * 40, 0), Vector3(1, 1, 0.9), false)
				bi.material_override = Toon.unshaded(Color(0.45, 1.0, 0.85))
			for k in 4:
				var ka := k * TAU / 4.0 + 0.4
				Toon.add(model, Toon.cyl(0.035, 0.035, 1.3, 5), Color(0.18, 0.18, 0.2), Vector3(cos(ka) * 0.5, 0.0, sin(ka) * 0.5), Vector3(0, -rad_to_deg(ka), 10), Vector3.ONE, false)
			var cradle := TorusMesh.new()
			cradle.inner_radius = 0.48
			cradle.outer_radius = 0.56
			Toon.add(model, cradle, Color(0.18, 0.18, 0.2), Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, false)
			var light := OmniLight3D.new()
			light.light_color = Color(0.45, 1.0, 0.85)
			light.omni_range = 5.0
			light.light_energy = 0.6
			add_child(light)
			# Tall beam of light so the pearl can be spotted from far away.
			var beam := MeshInstance3D.new()
			beam.mesh = Toon.cyl(0.6, 0.6, 160.0, 12)
			var bm := Toon.unshaded(Color(0.5, 1.0, 0.85, 0.24), true)
			bm.cull_mode = BaseMaterial3D.CULL_DISABLED
			bm.disable_fog = true
			beam.material_override = bm
			beam.position.y = 80.0
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(beam)
	base_y = position.y
	t = randf() * TAU
	body_entered.connect(_on_body_entered)


func pop_from(start: Vector3) -> void:
	# Used for enemy drops: hop out of the defeated foe.
	position = start
	base_y = start.y - 0.3
	var target := start + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var tw := create_tween()
	tw.tween_property(self, "position:x", target.x, 0.5)
	tw.parallel().tween_property(self, "position:z", target.z, 0.5)


func _process(delta: float) -> void:
	if collected:
		return
	t += delta
	model.rotation.y += delta * (1.0 if kind == "pearl" or kind == "bottle" or kind == "feather" else 2.5)
	model.position.y = sin(t * 2.5) * 0.15 + 0.5
	if glint:
		glint.scale = Vector3.ONE * (0.01 + pow(maxf(sin(t * 1.7), 0.0), 24.0) * 0.32)
	if carried:
		return
	if floating:
		global_position.y = main.wave_height(global_position.x, global_position.z) - 0.1
	if magnet and main.player:
		var range_ := 6.0 if main.player.in_boat else 3.0
		var d: Vector3 = main.player.global_position + Vector3.UP * 0.8 - global_position
		if d.length() < range_:
			global_position += d.normalized() * minf(d.length(), 12.0 * delta)


func _on_body_entered(body: Node) -> void:
	if collected or body != main.player:
		return
	if kind == "heart" and main.player.health >= main.player.max_health:
		return
	collected = true
	remove_from_group("pearls")
	remove_from_group("bottles")
	remove_from_group("feathers")
	main.collect(self)
	var tw := create_tween()
	tw.tween_property(model, "scale", Vector3.ONE * 1.6, 0.08)
	tw.tween_property(model, "scale", Vector3.ZERO, 0.12)
	tw.tween_callback(queue_free)
