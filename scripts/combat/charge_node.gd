class_name ChargeNode
extends StaticBody3D
## Something that only wakes up to an arc charge: Frostline's frozen geothermal valves and the
## Veil-builders' resonance wells. Embrys's magma vents are the opposite: they need cooling with the
## Frost Lance, and take a run of hits before they crust over. Oriel's light beacons want a full-charge
## Prism shot, and Kaldra's gravity anchors only stir for the pulse of a collapsing Grav Sling well.
## Other weapons just glance off, with a hint from Pip.

signal charged(node: ChargeNode)

var style := "valve"       # "valve", "well", "vent", "prism" or "grav"
var _block: Node3D
var _wheel: Node3D
var _dead: Material          # what its lamps look like before it is charged
var cool := 0.0
var cool_needed := 9.0
var _fire: CPUParticles3D
var _crust: Node3D
var lit := false
var accepting := Callable() # optional: returns false while the node shouldn't take a charge yet
var hit_radius := 1.0
var _glow_parts: Array[MeshInstance3D] = []
var _ice: Node3D
var _steam: CPUParticles3D
var _beam: MeshInstance3D
var _light: OmniLight3D
var _hint_t := 0.0
var _t := 0.0

func _ready() -> void:
	collision_layer = 1 | 8
	collision_mask = 0
	add_to_group("damageable")
	if style == "valve":
		_build_valve()
	elif style == "vent":
		_build_vent()
	elif style == "prism":
		_build_prism()
	elif style == "grav":
		_build_grav()
	else:
		_build_well()

## Puts the sculpted machine in place. The parts named in `lamps` are the ones that change when it is charged.
func _device(id: String, lamps: Array, dead: Material = null, palette := {}) -> Node3D:
	_dead = dead
	var m := Models.place(self, "devices/" + id, Vector3.ZERO, 0.0, 1.0, palette)
	for n in lamps:
		var g := m.find_child(n, true, false) as MeshInstance3D
		if dead:
			g.material_override = dead
		_glow_parts.append(g)
	return m

func _build_valve() -> void:
	var m := _device("valve", ["lamp"])
	_wheel = m.find_child("wheel", true, false)
	_ice = m.find_child("ice", true, false)
	(_ice as MeshInstance3D).material_override = Build.mat(Color(0.7, 0.88, 1.0, 0.55), 0.05, 0.2)
	_steam = CPUParticles3D.new()
	_steam.amount = 24
	_steam.lifetime = 2.2
	_steam.direction = Vector3.UP
	_steam.spread = 12.0
	_steam.initial_velocity_min = 2.5
	_steam.initial_velocity_max = 4.0
	_steam.gravity = Vector3(0.6, 0.6, 0)
	_steam.scale_amount_min = 1.0
	_steam.scale_amount_max = 2.4
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	_steam.mesh = q
	_steam.material_override = FX._puff_material()
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.55))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	_steam.color_ramp = fade
	_steam.position = Vector3(0, 2.9, 0)
	_steam.emitting = false
	add_child(_steam)
	_light = Build.light(self, Vector3(0, 3.2, 0), Color(1.0, 0.35, 0.2), 1.2, 6.0)
	Build.collider_box(self, Vector3(2.4, 3.2, 2.0), Vector3(0, 1.6, 0))
	Build.label(self, "GEOTHERMAL VALVE", Vector3(0, 3.8, 0), Color(1.0, 0.75, 0.4), 34)
	hit_radius = 1.3

func _build_well() -> void:
	_device("well", ["crystal", "shards"], Build.mat(Color(0.55, 0.62, 0.8, 0.8), 0.1, 0.3), {"stone_block": Color(0.2, 0.22, 0.29)})
	_beam = Build.cyl(self, 0.18, 14.0, Build.glow(Color(0.6, 0.85, 1.0, 0.5), 3.0), Vector3(0, 11.0, 0))
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_light = Build.light(self, Vector3(0, 3.0, 0), Color(0.5, 0.8, 1.0), 0.6, 8.0)
	Build.collider_box(self, Vector3(1.4, 4.4, 1.4), Vector3(0, 2.2, 0))
	hit_radius = 1.2

func _build_vent() -> void:
	var m := _device("vent", ["hot"], Build.glow(Color(1.0, 0.45, 0.1), 3.5),
		{"rock_basalt": Color(0.085, 0.066, 0.068), "stone_block": Color(0.14, 0.15, 0.18)})
	_crust = m.find_child("crust", true, false)
	(m.find_child("frost", true, false) as MeshInstance3D).material_override = Build.mat(Color(0.7, 0.88, 1.0, 0.7), 0.05, 0.2)
	_crust.visible = false
	_fire = CPUParticles3D.new()
	_fire.amount = 40
	_fire.lifetime = 1.1
	_fire.direction = Vector3.UP
	_fire.spread = 14.0
	_fire.initial_velocity_min = 4.0
	_fire.initial_velocity_max = 7.0
	_fire.gravity = Vector3(0, 1.0, 0)
	_fire.scale_amount_min = 0.6
	_fire.scale_amount_max = 1.6
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	_fire.mesh = q
	_fire.material_override = FX._puff_material()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.8, 0.3, 0.9))
	ramp.set_color(1, Color(0.3, 0.1, 0.05, 0.0))
	_fire.color_ramp = ramp
	_fire.position = Vector3(0, 2.4, 0)
	add_child(_fire)
	_light = Build.light(self, Vector3(0, 3.4, 0), Color(1.0, 0.45, 0.15), 2.5, 10.0)
	Build.collider_cyl(self, 1.6, 2.4, Vector3(0, 1.2, 0))
	Build.label(self, "MAGMA VENT", Vector3(0, 4.6, 0), Color(1.0, 0.7, 0.35), 34)
	hit_radius = 1.6

func _build_prism() -> void:
	## An Oriel light beacon: a white coral spire holding a dead prism. A full-charge
	## Prism Cannon shot wakes it, and it throws a beam of light into the sky.
	_device("beacon", ["crystal", "shards"], Build.mat(Color(0.55, 0.5, 0.62, 0.85), 0.1, 0.3))
	_beam = Build.cyl(self, 0.35, 60.0, Build.glow(Color(1.0, 0.85, 0.95, 0.45), 3.0), Vector3(0, 38.0, 0), Vector3.ZERO, -1.0, 10)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_light = Build.light(self, Vector3(0, 7.0, 0), Color(0.8, 0.7, 1.0), 0.5, 10.0)
	Build.collider_cyl(self, 1.0, 7.8, Vector3(0, 3.9, 0))
	Build.label(self, "LIGHT BEACON", Vector3(0, 9.2, 0), Color(1.0, 0.85, 0.95), 34)
	hit_radius = 1.2

func _build_grav() -> void:
	## A Kaldra gravity anchor: a brass cradle holding a sunken stone block. A grav-well pulse
	## lifts the block off its seat and it hangs there, turning, holding the sky-road up.
	var tone := {"stone_block": Color(0.17, 0.145, 0.15), "brass_gold": Color(0.62, 0.42, 0.24)}
	Models.place(self, "devices/anchor", Vector3.ZERO, 0.0, 1.0, tone)
	_block = _device("anchor_block", ["runes"], Build.mat(Color(0.3, 0.25, 0.35), 0.5), tone)
	_block.position = Vector3(0, 1.75, 0)
	_block.rotation_degrees = Vector3(12, 30, 8)
	_beam = Build.cyl(self, 0.3, 50.0, Build.glow(Color(0.72, 0.55, 1.0, 0.45), 3.0), Vector3(0, 30.0, 0), Vector3.ZERO, -1.0, 10)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_light = Build.light(self, Vector3(0, 4.0, 0), Color(0.7, 0.5, 1.0), 0.4, 10.0)
	Build.collider_cyl(self, 2.2, 3.0, Vector3(0, 1.5, 0))
	Build.label(self, "GRAVITY ANCHOR", Vector3(0, 6.6, 0), Color(0.85, 0.75, 1.0), 34)
	hit_radius = 1.8

func _process(delta: float) -> void:
	_t += delta
	_hint_t -= delta
	if style == "valve" and lit:
		_wheel.rotation.z += delta * 2.0
	if style == "prism":
		var spin: Node3D = _glow_parts[0]
		spin.rotation.y += delta * (1.6 if lit else 0.15)
		_glow_parts[1].rotation.y = spin.rotation.y
	if style == "grav" and _block:
		if lit:
			_block.position.y = lerpf(_block.position.y, 4.2 + sin(_t * 1.5) * 0.25, clampf(delta * 2.0, 0.0, 1.0))
			_block.rotation.y += delta * 0.8
			_block.rotation.x = lerpf(_block.rotation.x, 0.0, clampf(delta * 2.0, 0.0, 1.0))
		else:
			_block.position.y = 1.75 + sin(_t * 0.7) * 0.03
	if (style == "well" or style == "prism" or style == "grav") and lit:
		_beam.scale = Vector3(1.0 + sin(_t * 3.0) * 0.15, 1, 1.0 + sin(_t * 3.0) * 0.15)

func take_damage(_amount: float, _from: Vector3, kind := "") -> void:
	if lit:
		return
	if accepting.is_valid() and not accepting.call():
		return
	if style == "vent":
		if kind != "frost":
			FX.sparks(global_position + Vector3.UP * 2.4, Color(1.0, 0.6, 0.2), 4, 3.0)
			if _hint_t <= 0.0:
				_hint_t = 5.0
				if Game.weapons.has("frost"):
					Game.say("Pip", "You can't shoot fire to death, Jax. Frost Lance - key 7.")
				else:
					Game.say("Pip", "That's pure heat. We need something that throws cold, and a lot of it.")
			return
		cool += 1.0
		var f: float = clamp(cool / cool_needed, 0.0, 1.0)
		_fire.amount = 40
		_fire.speed_scale = 1.0 - f * 0.6
		_light.light_energy = 2.5 * (1.0 - f) + 0.3
		FX.sparks(global_position + Vector3.UP * 2.4, Color(0.75, 0.92, 1.0), 5, 3.0)
		if cool < cool_needed:
			return
		set_lit(true)
		Sfx.play_at("crystal", global_position, 0.0, 0.6)
		charged.emit(self)
		return
	if style == "grav":
		if kind != "grav":
			FX.sparks(global_position + Vector3.UP * 1.6, Color(0.8, 0.7, 1.0), 4, 3.0)
			if _hint_t <= 0.0:
				_hint_t = 5.0
				if kind == "grav_tick":
					Game.say("Pip", "It's feeling the pull. Let the well run out - the collapse is what moves it.")
				elif Game.weapons.has("grav"):
					Game.say("Pip", "That block weighs more than the Tuppence. Grav Sling - key 9 - drop a well right on it.")
				else:
					Game.say("Pip", "Bullets won't shift that. It needs something that bends gravity.")
			return
		set_lit(true)
		Sfx.play_at("crystal", global_position, 2.0, 0.4)
		Sfx.play_at("engine", global_position, 0.0, 0.5)
		charged.emit(self)
		return
	if style == "prism":
		if kind != "prism_full":
			FX.sparks(global_position + Vector3.UP * 7.0, Color(1.0, 0.85, 0.95), 4, 3.0)
			if _hint_t <= 0.0:
				_hint_t = 5.0
				if kind == "prism":
					Game.say("Pip", "It drank that and wants more. Hold the trigger until the cannon's fully charged, then let go.")
				elif Game.weapons.has("prism"):
					Game.say("Pip", "It's a prism, Jax. It wants light. Prism Cannon - key 8 - full charge.")
				else:
					Game.say("Pip", "Shooting it won't wake it up. It needs a lot of focused light, all at once.")
			return
		set_lit(true)
		Sfx.play_at("crystal", global_position, 2.0, 0.6)
		charged.emit(self)
		return
	if kind != "arc":
		FX.sparks(global_position + Vector3.UP * 1.6, Color(0.8, 0.9, 1.0), 4, 3.0)
		if _hint_t <= 0.0:
			_hint_t = 5.0
			if Game.weapons.has("arc"):
				Game.say("Pip", "That needs an electrical jolt, not a bullet. Arc Caster - key 5.")
			else:
				Game.say("Pip", "It's frozen solid. We'll need something that throws a serious electrical charge.")
		return
	set_lit(true)
	Sfx.play_at("crystal" if style == "well" else "shield", global_position, 0.0, 0.8)
	charged.emit(self)

func set_lit(on: bool) -> void:
	lit = on
	if style == "vent":
		_crust.visible = on
		_fire.emitting = not on
		for g in _glow_parts:
			g.material_override = Build.mat(Color(0.22, 0.2, 0.2), 0.9) if on else Build.glow(Color(1.0, 0.45, 0.1), 3.5)
		_light.light_color = Color(0.55, 0.85, 1.0) if on else Color(1.0, 0.45, 0.15)
		_light.light_energy = 0.6 if on else 2.5
		if on:
			cool = cool_needed
			if is_inside_tree():
				FX.sparks(global_position + Vector3.UP * 2.4, Color(0.8, 0.95, 1.0), 24, 6.0)
				FX.ring(global_position + Vector3.UP * 0.3, Color(0.6, 0.9, 1.0), 4.0, 0.5)
		return
	if style == "grav":
		for g in _glow_parts:
			g.material_override = Build.glow(Color(0.75, 0.55, 1.0, 0.95), 3.0) if on else _dead
		_beam.visible = on
		_light.light_energy = 3.0 if on else 0.4
		if on and not is_inside_tree():
			_block.position.y = 4.2
		if on and is_inside_tree():
			FX.sparks(global_position + Vector3.UP * 2.0, Color(0.8, 0.65, 1.0), 24, 7.0)
			FX.ring(global_position + Vector3.UP * 0.5, Color(0.72, 0.55, 1.0), 6.0, 0.5)
		return
	if style == "prism":
		for g in _glow_parts:
			g.material_override = Build.glow(Color(1.0, 0.85, 0.97, 0.9), 3.5) if on else _dead
		_beam.visible = on
		_light.light_energy = 3.0 if on else 0.5
		if on and is_inside_tree():
			FX.sparks(global_position + Vector3.UP * 7.0, Color(1.0, 0.9, 1.0), 24, 7.0)
			FX.ring(global_position + Vector3.UP * 0.5, Color(1.0, 0.85, 0.95), 5.0, 0.5)
		return
	if style == "valve":
		_ice.visible = not on
		_steam.emitting = on
		_glow_parts[0].material_override = Build.glow(Color(0.3, 1.0, 0.5) if on else Color(1.0, 0.3, 0.2), 3.0)
		_light.light_color = Color(0.4, 1.0, 0.6) if on else Color(1.0, 0.35, 0.2)
		if on and is_inside_tree():
			FX.sparks(global_position + Vector3.UP * 1.4, Color(0.75, 0.9, 1.0), 20, 6.0)
			FX.ring(global_position + Vector3.UP * 0.3, Color(0.75, 0.6, 1.0), 3.0, 0.4)
	else:
		for g in _glow_parts:
			g.material_override = Build.glow(Color(0.55, 0.9, 1.0, 0.9), 3.0) if on else _dead
		_beam.visible = on
		_light.light_energy = 3.0 if on else 0.6
		if on and is_inside_tree():
			FX.ring(global_position + Vector3.UP * 0.7, Color(0.6, 0.9, 1.0), 4.0, 0.5)
