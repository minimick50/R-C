class_name ChimeLock
extends Node3D
## A Builder waystone on Meridian's Long Road: a basalt obelisk with three starglass chimes hung round it.
## It wakes only when all three chimes ring together, struck in one Ricochet Disc throw (the disc
## chains from chime to chime). Struck one at a time, or by anything else, they ring and fade.

signal rung(lock: ChimeLock)

const WINDOW := 2.5

var lit := false
var label_text := "WAYSTONE"
var _chimes: Array = []
var _glyphs: Array[MeshInstance3D] = []
var _beam: MeshInstance3D
var _light: OmniLight3D
var _hint_t := 0.0
var _t := 0.0

class Chime extends Node3D:
	## One hanging starglass chime. Passes hits to its waystone.
	var lock: ChimeLock
	var hit_radius := 0.8
	var struck_at := -100.0
	var crystal: MeshInstance3D
	func take_damage(_amount: float, _from: Vector3, kind := "") -> void:
		if lock:
			lock._chime_hit(self, kind)

func _ready() -> void:
	var basalt := Build.mat(Color(0.18, 0.16, 0.22), 0.8, 0.1)
	var brass := Build.mat(Color(0.82, 0.6, 0.3), 0.3, 0.85)
	var body := StaticBody3D.new()
	add_child(body)
	body.add_to_group("disc_pass")
	Build.cyl(self, 1.8, 0.5, basalt, Vector3(0, 0.25, 0), Vector3.ZERO, 2.0, 8)
	Build.box(self, Vector3(1.4, 5.0, 1.4), basalt, Vector3(0, 2.9, 0))
	Build.prism(self, Vector3(1.5, 1.2, 1.5), basalt, Vector3(0, 6.0, 0))
	for k in 2:
		Build.box(self, Vector3(1.5, 0.2, 1.5), brass, Vector3(0, 1.6 + k * 2.6, 0))
	for side in 4:
		var g := Build.box(self, Vector3(0.3, 2.0, 0.06), Build.mat(Color(0.3, 0.28, 0.36), 0.6), Vector3(0, 3.0, 0.72).rotated(Vector3.UP, side * PI * 0.5), Vector3(0, side * 90.0, 0))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glyphs.append(g)
	Build.collider_box(body, Vector3(1.4, 6.0, 1.4), Vector3(0, 3.0, 0))
	for i in 3:
		var a := i * TAU / 3.0 + PI / 6.0
		var at := Vector3(cos(a) * 3.4, 0, sin(a) * 3.4)
		Build.cyl(self, 0.09, 3.4, brass, at + Vector3(0, 1.7, 0), Vector3.ZERO, 0.06, 6)
		Build.box(self, Vector3(0.9, 0.08, 0.08), brass, at + Vector3(0, 3.35, 0) - at.normalized() * 0.4, Vector3(0, -rad_to_deg(a) + 90.0, 0))
		var c := Chime.new()
		c.lock = self
		add_child(c)
		c.position = at - at.normalized() * 0.8 + Vector3(0, 2.6, 0)
		c.crystal = Build.cyl(c, 0.16, 1.1, Build.glow(Color(0.6, 0.5, 1.0, 0.9), 1.6), Vector3.ZERO, Vector3.ZERO, 0.04, 6)
		c.crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.sphere(c, 0.12, brass, Vector3(0, 0.62, 0), Vector3.ONE, 6)
		var hb := StaticBody3D.new()
		hb.collision_layer = 8
		hb.collision_mask = 0
		c.add_child(hb)
		Build.collider_box(hb, Vector3(0.7, 1.3, 0.7), Vector3.ZERO)
		c.add_to_group("damageable")
		c.add_to_group("disc_priority")
		_chimes.append(c)
	_beam = Build.cyl(self, 0.35, 60.0, Build.glow(Color(1.0, 0.85, 0.5, 0.5), 2.0), Vector3(0, 36.0, 0), Vector3.ZERO, -1.0, 8)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_light = Build.light(self, Vector3(0, 4.0, 0), Color(1.0, 0.8, 0.45), 2.4, 14.0)
	_light.visible = false
	Build.label(self, label_text, Vector3(0, 8.0, 0), Color(0.85, 0.8, 1.0), 56)

func chime_positions() -> Array:
	var out := []
	for c in _chimes:
		out.append((c as Node3D).global_position)
	return out

func _process(delta: float) -> void:
	_t += delta
	_hint_t -= delta
	var now := Time.get_ticks_msec() * 0.001
	for c in _chimes:
		var ch := c as Chime
		var since := now - ch.struck_at
		ch.rotation.z = sin(_t * 1.3 + ch.position.x) * 0.06 + (sin(since * 24.0) * 0.3 * maxf(0.0, 1.0 - since) if since < 1.0 else 0.0)
		if not lit:
			var hot := since < WINDOW
			ch.crystal.material_override = Build.glow(Color(0.75, 1.0, 0.9, 0.95), 3.5) if hot else Build.glow(Color(0.6, 0.5, 1.0, 0.9), 1.6)
	if lit:
		_beam.scale = Vector3(1.0 + sin(_t * 3.0) * 0.1, 1.0, 1.0 + sin(_t * 3.0) * 0.1)

func _chime_hit(c: Chime, kind: String) -> void:
	if lit:
		Sfx.play_at("crystal", c.global_position, -10.0, 1.8)
		return
	var now := Time.get_ticks_msec() * 0.001
	c.struck_at = now
	Sfx.play_at("crystal", c.global_position, -2.0, 1.2 + _chimes.find(c) * 0.25)
	FX.flash(c.global_position, Color(0.7, 1.0, 0.9), 0.8, 0.15)
	if kind != "disc":
		c.struck_at = -100.0
		if _hint_t <= 0.0:
			_hint_t = 7.0
			if Game.weapons.has("disc"):
				Game.say("Pip", "It rings, but it won't hold. All three chimes in one go - throw the disc and let it bounce between them!")
			else:
				Game.say("Pip", "Pretty. Whatever it wants, it wants all three chimes at once.")
		return
	var all := true
	for other in _chimes:
		if now - (other as Chime).struck_at > WINDOW:
			all = false
	if all:
		set_lit(true)
		Sfx.play_at("crystal", global_position, 4.0, 0.6)
		FX.ring(global_position + Vector3.UP * 0.3, Color(1.0, 0.85, 0.5), 7.0, 0.5)
		FX.sparks(global_position + Vector3.UP * 5.0, Color(1.0, 0.85, 0.5), 30, 8.0)
		rung.emit(self)
	elif _hint_t <= 0.0:
		_hint_t = 6.0
		Game.say("Pip", "One chime! It wants the other two before the note fades.")

func set_lit(on: bool) -> void:
	lit = on
	_beam.visible = on
	_light.visible = on
	for g in _glyphs:
		g.material_override = Build.glow(Color(1.0, 0.8, 0.45), 3.0) if on else Build.mat(Color(0.3, 0.28, 0.36), 0.6)
	for c in _chimes:
		(c as Chime).crystal.material_override = Build.glow(Color(1.0, 0.85, 0.5, 0.95), 3.0) if on else Build.glow(Color(0.6, 0.5, 1.0, 0.9), 1.6)
