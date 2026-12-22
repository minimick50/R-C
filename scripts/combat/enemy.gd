class_name Enemy
extends CharacterBody3D
## Krell Consolidated security robots. Types: scrapper (melee rusher), hornet (flying shooter), bruiser (heavy),
## trooper (ranged soldier). Plus Tessaly's native rimeback: a shaggy ice beast that charges, and Solenne's
## duneborer: a sand-swimmer that hunts from under the ground and bursts up beneath its prey. Embrys's magmite
## is a lava-shelled crawler that lobs magma; its shell shrugs off most hits until it's frozen.
## Oriel's Krell garrison adds the aegis trooper: a soldier behind a starglass tower shield that
## turns every hit from the front, until a Prism Cannon shot shatters it (or Jax gets round the side).
## Kaldra's foundry golems are Builder salvage-constructs gone feral: stone-and-brass hulks that shrug off
## most hits until a Grav Sling well lifts them off their feet. Any enemy caught in a gravity well is
## dragged in and held helpless in the air until the well collapses.
## Meridian's duskhounds are lean twilight pack-hunters with glowing violet stripes: they run in packs,
## charge from range and are quick to rattle, the Ricochet Disc's favourite prey.
## Seren's Board garrison adds the bulwark: a heavy trooper behind a steel riot shield that turns every hit
## from the front. Its shield has a tether ring on the face: one pull of the Lumen Tether rips it away.
## The tether yanks any other enemy off its feet and toward Jax.
## Any enemy hit by enough Frost Lance shards freezes solid for a few seconds and takes extra damage.

signal defeated(enemy: Enemy)

const TYPES := {
	"scrapper": {"name": "Krell Scrapper", "hp": 45.0, "speed": 5.2, "damage": 11.0, "xp": 15, "credits": [4, 9], "radius": 0.55, "height": 1.3},
	"hornet": {"name": "Krell Hornet", "hp": 32.0, "speed": 7.0, "damage": 9.0, "xp": 18, "credits": [5, 10], "radius": 0.6, "height": 0.8},
	"trooper": {"name": "Krell Trooper", "hp": 70.0, "speed": 4.6, "damage": 7.0, "xp": 25, "credits": [8, 14], "radius": 0.4, "height": 1.8},
	"bruiser": {"name": "Krell Bruiser", "hp": 240.0, "speed": 3.6, "damage": 22.0, "xp": 80, "credits": [30, 45], "radius": 1.1, "height": 2.6},
	"rimeback": {"name": "Rimeback", "hp": 120.0, "speed": 4.4, "damage": 16.0, "xp": 35, "credits": [6, 12], "radius": 0.9, "height": 1.8},
	"duneborer": {"name": "Duneborer", "hp": 95.0, "speed": 6.5, "damage": 18.0, "xp": 32, "credits": [6, 12], "radius": 0.8, "height": 1.7},
	"aegis": {"name": "Krell Aegis Trooper", "hp": 95.0, "speed": 4.2, "damage": 8.0, "xp": 38, "credits": [10, 16], "radius": 0.45, "height": 1.8},
	"magmite": {"name": "Magmite", "hp": 85.0, "speed": 3.8, "damage": 15.0, "xp": 30, "credits": [6, 12], "radius": 0.8, "height": 1.4},
	"golem": {"name": "Foundry Golem", "hp": 150.0, "speed": 3.4, "damage": 18.0, "xp": 45, "credits": [10, 18], "radius": 0.9, "height": 2.3},
	"bulwark": {"name": "Board Bulwark", "hp": 110.0, "speed": 3.8, "damage": 9.0, "xp": 40, "credits": [10, 18], "radius": 0.5, "height": 1.9},
	"duskhound": {"name": "Duskhound", "hp": 60.0, "speed": 6.2, "damage": 12.0, "xp": 24, "credits": [5, 10], "radius": 0.6, "height": 1.2},
}

var type := "scrapper"
var display_name := ""
var max_hp := 40.0
var hp := 40.0
var hit_radius := 0.5
var home := Vector3.ZERO
var aggro_range := 20.0
var active := false
var last_hit := -100.0

## How each weapon shoves: [push m/s, lift m/s, stagger seconds]
const SHOVE := {
	"blaster": [0.9, 0.0, 0.0], "frost": [0.3, 0.0, 0.0], "phaser": [0.0, 0.0, 0.0], "pellet": [1.7, 0.35, 0.12], "bolt": [7.0, 1.0, 0.35],
	"wrench": [6.0, 1.2, 0.35], "wrench_heavy": [11.0, 8.0, 0.9], "arc": [0.0, 0.0, 0.18], "seeker": [4.0, 2.0, 0.2], "prism": [3.0, 0.0, 0.15],
	"prism_full": [8.0, 2.0, 0.4], "disc": [3.0, 0.5, 0.2], "grav": [5.0, 3.0, 0.4], "tether": [0.0, 0.0, 0.0],
}
const WEIGHT := {"scrapper": 0.8, "hornet": 0.8, "duskhound": 0.8, "bulwark": 1.5, "duneborer": 1.5, "rimeback": 1.5, "bruiser": 3.0, "golem": 3.0}
static var _corpses := 0
var _impulse := Vector3.ZERO
var _last_kind := ""
var _last_from := Vector3.ZERO
var _flinch: Tween
var elite := false
var drop_bolts := true
var cfg: Dictionary

var _model: Node3D
var _eye: MeshInstance3D
var _parts := {}
var _state := "idle"
var _state_t := 0.0
var _attack_cd := 1.0
var _stagger := 0.0
var _wander_target := Vector3.ZERO
var _wander_t := 0.0
var _anim := 0.0
var _player: Player
var _dead := false
var _strafe_dir := 1.0
var _humanoid: Humanoid
var _burst := 0
var _burst_t := 0.0
var _charge_dir := Vector3.FORWARD
var _charge_hit := false
var burrowed := false
var _fin: Node3D
var _warn: MeshInstance3D
var _dust_t := 0.0
var _orbit := 1.0
var frozen_t := 0.0
var _chill := 0.0
var _ice_shell: MeshInstance3D
var lifted_t := 0.0
var _lift_c := Vector3.ZERO

static func create(p_type: String, pos: Vector3, p_elite := false, p_name := "") -> Enemy:
	var e := Enemy.new()
	e.type = p_type
	e.elite = p_elite
	e.display_name = p_name
	e.position = pos
	e.home = pos
	return e

func _ready() -> void:
	cfg = TYPES[type]
	add_to_group("enemy")
	add_to_group("damageable")
	if display_name == "":
		display_name = cfg["name"]
	max_hp = cfg["hp"] * (2.2 if elite else 1.0)
	hp = max_hp
	hit_radius = cfg["radius"]
	collision_layer = 4
	collision_mask = 1 | 4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = cfg["radius"]
	cap.height = max(cfg["height"], cfg["radius"] * 2.0)
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	add_child(cs)
	_model = Node3D.new()
	add_child(_model)
	match type:
		"scrapper": _build_scrapper()
		"hornet": _build_hornet()
		"bruiser": _build_bruiser()
		"trooper": _build_trooper()
		"aegis":
			_build_trooper()
			_build_aegis_shield()
		"bulwark":
			_build_trooper()
			_build_bulwark_shield()
		"rimeback": _build_rimeback()
		"duneborer": _build_duneborer()
		"magmite": _build_magmite()
		"golem": _build_golem()
		"duskhound": _build_duskhound()
	if elite:
		_model.scale *= 1.15
	_ice_shell = Build.sphere(self, 1.0, Build.mat(Color(0.7, 0.9, 1.0, 0.55), 0.05, 0.3), Vector3(0, cfg["height"] * 0.5, 0), Vector3(cfg["radius"] * 1.6, cfg["height"] * 0.75, cfg["radius"] * 1.6), 10)
	_ice_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ice_shell.visible = false
	_wander_target = home
	_attack_cd = randf_range(0.5, 1.5)
	_strafe_dir = 1.0 if randf() > 0.5 else -1.0

# ------------------------------------------------------------------ models
func _build_scrapper() -> void:
	var paint := Build.mat(Color(0.95, 0.72, 0.15) if not elite else Color(0.85, 0.25, 0.2), 0.5, 0.4)
	var metal := Build.mat(Color(0.3, 0.32, 0.35), 0.4, 0.8)
	var dark := Build.mat(Color(0.12, 0.12, 0.14), 0.6, 0.3)
	var body := Build.pivot(_model, Vector3(0, 0.85, 0))
	_parts["body"] = body
	Build.box(body, Vector3(0.8, 0.55, 0.65), paint, Vector3(0, 0.1, 0))
	for i in 3:
		Build.box(body, Vector3(0.82, 0.07, 0.1), dark, Vector3(0, -0.05 + i * 0.13, 0.29), Vector3(0, 0, 25))
	Build.box(body, Vector3(0.5, 0.25, 0.45), metal, Vector3(0, 0.45, 0))
	_eye = Build.box(body, Vector3(0.36, 0.08, 0.05), Build.glow(Color(1.0, 0.45, 0.15), 4.0), Vector3(0, 0.47, 0.23))
	Build.cyl(body, 0.015, 0.4, dark, Vector3(0.15, 0.7, -0.1))
	Build.sphere(body, 0.04, Build.glow(Color(1, 0.3, 0.2), 3.0), Vector3(0.15, 0.9, -0.1))
	for side in [-1, 1]:
		var arm := Build.pivot(body, Vector3(0.48 * side, 0.15, 0.05))
		Build.box(arm, Vector3(0.14, 0.14, 0.5), metal, Vector3(0, 0, 0.2))
		Build.box(arm, Vector3(0.06, 0.2, 0.2), dark, Vector3(0.04, 0, 0.5))
		Build.box(arm, Vector3(0.06, 0.2, 0.2), dark, Vector3(-0.04, 0, 0.5), Vector3(0, 0, 20))
		_parts["arm%d" % side] = arm
		var leg := Build.pivot(_model, Vector3(0.25 * side, 0.65, 0))
		Build.box(leg, Vector3(0.14, 0.5, 0.14), metal, Vector3(0, -0.25, 0))
		Build.box(leg, Vector3(0.24, 0.1, 0.36), dark, Vector3(0, -0.6, 0.06))
		_parts["leg%d" % side] = leg

func _build_hornet() -> void:
	var paint := Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)
	var metal := Build.mat(Color(0.3, 0.32, 0.35), 0.4, 0.8)
	var body := Build.pivot(_model, Vector3(0, 0.4, 0))
	_parts["body"] = body
	Build.sphere(body, 0.42, paint, Vector3.ZERO, Vector3(1.0, 0.7, 1.2))
	Build.box(body, Vector3(0.85, 0.06, 0.2), Build.mat(Color(0.12, 0.12, 0.14)), Vector3(0, 0.05, 0))
	_eye = Build.sphere(body, 0.14, Build.glow(Color(1.0, 0.45, 0.15), 4.0), Vector3(0, 0, 0.44))
	Build.cyl(body, 0.06, 0.4, metal, Vector3(0, -0.3, 0.2), Vector3(60, 0, 0))
	for side in [-1, 1]:
		var rotor := Build.pivot(body, Vector3(0.62 * side, 0.12, 0))
		Build.cyl(rotor, 0.32, 0.03, Build.mat(Color(0.8, 0.85, 0.9, 0.35), 0.2), Vector3.ZERO)
		Build.cyl(rotor, 0.06, 0.12, metal, Vector3.ZERO)
		_parts["rotor%d" % side] = rotor

func _build_bruiser() -> void:
	var paint := Build.mat(Color(0.7, 0.28, 0.18), 0.6, 0.4)
	var metal := Build.mat(Color(0.32, 0.33, 0.35), 0.4, 0.8)
	var dark := Build.mat(Color(0.12, 0.12, 0.14), 0.6, 0.3)
	var body := Build.pivot(_model, Vector3(0, 1.6, 0))
	_parts["body"] = body
	Build.box(body, Vector3(1.6, 1.1, 1.1), paint, Vector3(0, 0.1, 0))
	Build.box(body, Vector3(1.0, 0.5, 0.9), metal, Vector3(0, 0.85, -0.1))
	_eye = Build.box(body, Vector3(0.6, 0.12, 0.05), Build.glow(Color(1.0, 0.45, 0.15), 4.0), Vector3(0, 0.9, 0.36))
	Build.box(body, Vector3(1.0, 0.3, 0.1), Build.glow(Color(1.0, 0.85, 0.3), 1.5), Vector3(0, -0.2, 0.56))
	for i in 3:
		Build.cyl(body, 0.12, 0.6, dark, Vector3(-0.4 + i * 0.4, 0.7, -0.55), Vector3(0, 0, 0))
	for side in [-1, 1]:
		var arm := Build.pivot(body, Vector3(1.0 * side, 0.3, 0))
		Build.sphere(arm, 0.35, metal)
		Build.box(arm, Vector3(0.45, 1.0, 0.45), paint, Vector3(0, -0.6, 0.0))
		Build.box(arm, Vector3(0.7, 0.55, 0.7), dark, Vector3(0, -1.3, 0.0))
		_parts["arm%d" % side] = arm
		var leg := Build.pivot(_model, Vector3(0.45 * side, 1.1, 0))
		Build.box(leg, Vector3(0.45, 1.0, 0.45), metal, Vector3(0, -0.5, 0))
		Build.box(leg, Vector3(0.6, 0.25, 0.8), dark, Vector3(0, -1.0, 0.1))
		_parts["leg%d" % side] = leg

func _build_golem() -> void:
	var stone := Build.mat(Color(0.42, 0.36, 0.32), 0.85, 0.1)
	var brass := Build.mat(Color(0.8, 0.58, 0.28), 0.35, 0.8)
	var core_col := Color(1.0, 0.6, 0.2) if not elite else Color(0.75, 0.55, 1.0)
	var body := Build.pivot(_model, Vector3(0, 1.6, 0))
	_parts["body"] = body
	Build.box(body, Vector3(1.7, 1.3, 1.2), stone, Vector3(0, 0.2, 0), Vector3(0, 0, 3))
	Build.box(body, Vector3(1.8, 0.25, 1.3), brass, Vector3(0, -0.3, 0))
	Build.box(body, Vector3(0.9, 0.7, 0.9), stone, Vector3(0, 1.1, 0.05))
	Build.box(body, Vector3(0.95, 0.12, 0.95), brass, Vector3(0, 1.4, 0.05))
	_eye = Build.box(body, Vector3(0.55, 0.12, 0.05), Build.glow(core_col, 4.0), Vector3(0, 1.15, 0.52))
	var heart := Build.sphere(body, 0.28, Build.glow(core_col, 3.0), Vector3(0, 0.25, 0.6), Vector3(1, 1, 0.5), 10)
	heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1, 1]:
		var arm := Build.pivot(body, Vector3(1.1 * side, 0.55, 0))
		Build.sphere(arm, 0.42, stone, Vector3.ZERO, Vector3.ONE, 8)
		Build.box(arm, Vector3(0.5, 1.1, 0.5), stone, Vector3(0, -0.65, 0.0))
		Build.torus(arm, 0.3, 0.38, brass, Vector3(0, -0.9, 0))
		Build.box(arm, Vector3(0.8, 0.7, 0.8), stone, Vector3(0, -1.5, 0.05))
		_parts["arm%d" % side] = arm
		var leg := Build.pivot(_model, Vector3(0.5 * side, 1.1, 0))
		Build.box(leg, Vector3(0.55, 1.0, 0.55), stone, Vector3(0, -0.5, 0))
		Build.box(leg, Vector3(0.7, 0.25, 0.85), brass, Vector3(0, -1.0, 0.1))
		_parts["leg%d" % side] = leg

func _build_trooper() -> void:
	_humanoid = Humanoid.new()
	_model.add_child(_humanoid)
	var plate := Color(0.95, 0.72, 0.15) if not elite else Color(0.85, 0.25, 0.2)
	_humanoid.build({
		"skin": Color(0.6, 0.45, 0.35), "top": Color(0.3, 0.32, 0.36), "top2": Color(0.2, 0.21, 0.24),
		"pants": Color(0.22, 0.23, 0.26), "boots": Color(0.15, 0.15, 0.17), "gloves": Color(0.15, 0.15, 0.17),
		"hat": "helmet", "helmet_color": plate, "pauldrons": true, "plate": plate, "hair_style": "bald",
	})
	var gun := Gear.blaster()
	_humanoid.hand_r.add_child(gun)
	gun.rotation_degrees = Vector3(90, 0, 0)
	gun.position = Vector3(0, -0.02, 0.02)
	_parts["gun"] = gun
	_parts["body"] = _humanoid.torso

func _build_aegis_shield() -> void:
	var shield := Node3D.new()
	_humanoid.torso.add_child(shield)
	shield.position = Vector3(-0.12, 0.12, 0.62)
	var glass := Build.plain(Color(0.55, 0.95, 1.0, 0.55), 0.05, 0.3)
	glass.emission_enabled = true
	glass.emission = Color(0.3, 0.8, 1.0)
	glass.emission_energy_multiplier = 0.6
	var pane := Build.box(shield, Vector3(0.75, 1.35, 0.08), glass, Vector3(0, 0.1, 0))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := Build.mat(Color(0.95, 0.72, 0.15) if not elite else Color(0.85, 0.25, 0.2), 0.45, 0.4)
	Build.box(shield, Vector3(0.82, 0.08, 0.12), rim, Vector3(0, 0.8, 0))
	Build.box(shield, Vector3(0.82, 0.08, 0.12), rim, Vector3(0, -0.6, 0))
	Build.box(shield, Vector3(0.12, 0.35, 0.14), Build.glow(Color(0.4, 0.9, 1.0), 2.5), Vector3(0, 0.1, 0.06))
	_parts["shield"] = shield

func _build_bulwark_shield() -> void:
	var shield := Node3D.new()
	_humanoid.torso.add_child(shield)
	shield.position = Vector3(-0.12, 0.1, 0.66)
	var steel := Build.mat(Color(0.34, 0.35, 0.38), 0.4, 0.75)
	var krell := Build.mat(Color(0.95, 0.72, 0.15) if not elite else Color(0.85, 0.25, 0.2), 0.45, 0.4)
	var dark := Build.mat(Color(0.1, 0.1, 0.12), 0.5, 0.6)
	Build.box(shield, Vector3(1.0, 1.6, 0.12), steel, Vector3(0, 0.1, 0))
	for k in 4:
		Build.box(shield, Vector3(1.02, 0.12, 0.14), krell if k % 2 == 0 else dark, Vector3(0, -0.5 + k * 0.36, 0.0), Vector3(0, 0, 18))
	Build.box(shield, Vector3(0.3, 0.2, 0.05), Build.glow(Color(0.5, 0.85, 1.0), 2.0), Vector3(0, 0.72, 0.07))
	var ring := Build.torus(shield, 0.14, 0.2, Build.glow(Color(0.45, 1.0, 0.85), 3.0), Vector3(0, 0.1, 0.1), Vector3(90, 0, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parts["shield"] = shield

## The Lumen Tether: rips a bulwark's shield away, or yanks anything else off its feet toward Jax.
func tether_yank(from: Vector3) -> void:
	if _dead or burrowed:
		return
	if not active:
		active = true
		_state = "chase"
	if type == "bulwark" and _parts.has("shield"):
		_rip_shield(from)
		return
	var weight := 3.0 if (type == "bruiser" or type == "golem") else 1.0
	take_damage(Game.weapon_damage("tether", 12.0), from, "tether")
	if _dead:
		return
	var pull := from - global_position
	pull.y = 0.0
	if pull.length() > 0.1:
		velocity += pull.normalized() * 11.0 / weight + Vector3.UP * 4.0 / weight
	_stagger = maxf(_stagger, 0.7 / weight)

func _rip_shield(from: Vector3) -> void:
	var sh: Node3D = _parts["shield"]
	_parts.erase("shield")
	var level := get_parent()
	var xf := sh.global_transform
	sh.get_parent().remove_child(sh)
	level.add_child(sh)
	sh.global_transform = xf
	var mid := (xf.origin + from) * 0.5 + Vector3.UP * 1.5
	var land := xf.origin.lerp(from, 0.6)
	land.y = Terrain.height_at(land.x, land.z) + 0.1
	var tw := sh.create_tween()
	tw.tween_property(sh, "global_position", mid, 0.25).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(sh, "rotation", sh.rotation + Vector3(2.4, 1.2, 0.6), 0.6)
	tw.tween_property(sh, "global_position", land, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		FX.sparks(sh.global_position, Color(1.0, 0.8, 0.3), 10, 4.0)
		Sfx.play_at("clang", sh.global_position, -2.0, 0.7))
	tw.tween_interval(2.5)
	tw.tween_callback(sh.queue_free)
	FX.sparks(xf.origin, Color(0.5, 1.0, 0.85), 14, 5.0)
	Sfx.play_at("clang", global_position, 0.0, 0.6)
	_stagger = 1.2
	if not Game.flags.has("bulwark_rip_hint"):
		Game.flags["bulwark_rip_hint"] = true
		Game.say("Pip", "Shield's gone! He's just a man in a very heavy hat now.")

func _shield_blocks(from: Vector3) -> bool:
	if not _parts.has("shield") or not _parts["shield"].visible:
		return false
	var a := _model.rotation.y
	var fwd := Vector3(sin(a), 0, cos(a))
	var to := from - global_position
	to.y = 0
	return to.length() > 0.1 and fwd.dot(to.normalized()) > 0.35

func _shatter_shield() -> void:
	var sh: Node3D = _parts["shield"]
	FX.sparks(sh.global_position, Color(0.6, 0.95, 1.0), 26, 7.0)
	FX.flash(sh.global_position, Color(0.7, 0.95, 1.0), 1.0, 0.15)
	Sfx.play_at("crystal", global_position, 0.0, 0.9)
	sh.visible = false
	_stagger = 0.8

func _trooper(delta: float, to_player: Vector3, dist: float) -> void:
	## Ranged soldier: holds a firing distance, strafes, and fires three-shot bursts
	var move := Vector3.ZERO
	var flat := Vector3(to_player.x, 0, to_player.z)
	var speed: float = cfg["speed"]
	if _burst > 0:
		_burst_t -= delta
		if _burst_t <= 0.0:
			_burst -= 1
			_burst_t = 0.16
			_trooper_shot()
	if _stagger > 0.0:
		pass
	elif active:
		_face(flat, delta, 10.0)
		if dist > (10.0 if (type == "aegis" or type == "bulwark") else 17.0):
			move = flat.normalized() * speed
		elif dist < 7.0:
			move = -flat.normalized() * speed * 0.8
		else:
			move = flat.normalized().rotated(Vector3.UP, PI * 0.5) * _strafe_dir * speed * 0.55
			if _state_t > 2.2:
				_state_t = 0.0
				_strafe_dir *= -1.0
		if _attack_cd <= 0.0 and dist < 30.0 and _burst == 0:
			_attack_cd = randf_range(2.0, 2.8) if not elite else randf_range(1.4, 2.0)
			_burst = 3 if not elite else 5
			_burst_t = 0.35
			FX.flash(_parts["gun"].get_node("Muzzle").global_position, Color(1.0, 0.5, 0.2), 0.2, 0.3)
	else:
		_wander_t -= delta
		if _state == "return" and global_position.distance_to(home) < 3.0:
			_state = "idle"
			hp = max_hp
		if _wander_t <= 0.0:
			_wander_t = randf_range(3.0, 6.0)
			_wander_target = home + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		var tw := (home if _state == "return" else _wander_target) - global_position
		tw.y = 0
		if tw.length() > 1.0:
			move = tw.normalized() * speed * (1.0 if _state == "return" else 0.35)
			_face(tw, delta, 4.0)
	if is_on_wall() and move.length() > 0.1:
		_strafe_dir *= -1.0
	if move.length() > 0.1 and _ledge_ahead(move):
		move = Vector3.ZERO
		_strafe_dir *= -1.0
	var hv := Vector3(velocity.x, 0, velocity.z).lerp(move, clamp(delta * 8.0, 0.0, 1.0))
	velocity.x = hv.x
	velocity.z = hv.z
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	elif velocity.y < 0.0:
		velocity.y = -1.0
	move_and_slide()
	_humanoid.speed = hv.length()
	_humanoid.grounded = is_on_floor()
	_humanoid.aiming = active
	var to_head := _player.global_position + Vector3.UP - (global_position + Vector3.UP * 1.4)
	_humanoid.aim_pitch = atan2(to_head.y, Vector2(to_head.x, to_head.z).length())

func _trooper_shot() -> void:
	var from: Vector3 = _parts["gun"].get_node("Muzzle").global_position
	var aim := _player.global_position + Vector3(0, 1.0, 0) + _player.velocity * 0.3
	var dir := (aim - from).normalized()
	dir = (dir + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * 0.035).normalized()
	var p := Projectile.spawn(get_parent(), from, dir * 30.0, cfg["damage"], "blaster", "enemy", Color(1.0, 0.3, 0.2))
	p.exclude = [get_rid()]
	p.life = 2.0
	Sfx.play_at("en_trooper_shot", from, -4.0)

# ------------------------------------------------------------------ AI
func _build_magmite() -> void:
	var rock := Build.mat(Color(0.2, 0.17, 0.17) if not elite else Color(0.32, 0.12, 0.1), 0.9)
	var hot := Build.glow(Color(1.0, 0.45, 0.12) if not elite else Color(1.0, 0.75, 0.2), 3.0)
	var glows := []
	var body := Build.pivot(_model, Vector3(0, 0.8, 0))
	_parts["body"] = body
	Build.sphere(body, 0.8, rock, Vector3(0, 0.15, -0.1), Vector3(1.1, 0.8, 1.25), 9)
	for k in 5:
		var plate := Build.box(body, Vector3(0.55, 0.3, 0.5), rock, Vector3(-0.5 + k * 0.25, 0.75 - abs(k - 2) * 0.08, -0.1 - k * 0.05), Vector3(randf_range(-20, 20), randf() * 60.0, randf_range(-20, 20)))
		plate.scale = Vector3.ONE * (1.0 + (2 - abs(k - 2)) * 0.15)
	for k in 6:
		var c := Build.box(body, Vector3(0.06, 0.06, 0.6), hot, Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 0.6), randf_range(-0.5, 0.5)), Vector3(randf_range(-40, 40), randf() * 180.0, 0))
		glows.append(c)
	var head := Build.pivot(body, Vector3(0, 0.1, 0.85))
	_parts["head"] = head
	Build.sphere(head, 0.42, rock, Vector3.ZERO, Vector3(1.1, 0.8, 1.0), 8)
	var maw := Build.box(head, Vector3(0.5, 0.12, 0.2), hot, Vector3(0, -0.12, 0.32))
	glows.append(maw)
	_eye = Build.box(head, Vector3(0.45, 0.07, 0.05), Build.glow(Color(1.0, 0.85, 0.3), 4.0), Vector3(0, 0.12, 0.38))
	for side in [-1, 1]:
		var arm := Build.pivot(body, Vector3(0.75 * side, -0.05, 0.45))
		Build.box(arm, Vector3(0.28, 0.65, 0.28), rock, Vector3(0, -0.3, 0))
		Build.box(arm, Vector3(0.36, 0.14, 0.42), rock, Vector3(0, -0.62, 0.08))
		_parts["arm%d" % side] = arm
		var leg := Build.pivot(_model, Vector3(0.6 * side, 0.6, -0.5))
		Build.box(leg, Vector3(0.3, 0.6, 0.3), rock, Vector3(0, -0.3, 0))
		_parts["leg%d" % side] = leg
	_parts["glow"] = glows
	Build.light(body, Vector3(0, 0.6, 0), Color(1.0, 0.45, 0.15), 0.8, 4.0)

func _build_rimeback() -> void:
	var fur := Build.mat(Color(0.86, 0.9, 0.95) if not elite else Color(0.55, 0.6, 0.7), 0.95)
	var under := Build.mat(Color(0.45, 0.5, 0.6), 0.9)
	var horn := Build.mat(Color(0.25, 0.22, 0.25), 0.5, 0.2)
	var ice := Build.glow(Color(0.45, 0.85, 1.0) if not elite else Color(0.75, 0.5, 1.0), 2.2)
	var body := Build.pivot(_model, Vector3(0, 1.15, 0))
	_parts["body"] = body
	Build.sphere(body, 0.85, fur, Vector3(0, 0.1, -0.1), Vector3(1.0, 0.85, 1.35), 12)
	Build.sphere(body, 0.7, fur, Vector3(0, 0.35, 0.55), Vector3(1.15, 0.95, 0.9), 12)
	var head := Build.pivot(body, Vector3(0, 0.15, 1.15))
	_parts["head"] = head
	Build.box(head, Vector3(0.6, 0.5, 0.6), under, Vector3(0, -0.05, 0.15))
	Build.box(head, Vector3(0.45, 0.22, 0.35), under, Vector3(0, -0.25, 0.4))
	_eye = Build.box(head, Vector3(0.42, 0.07, 0.05), Build.glow(Color(0.5, 0.9, 1.0), 3.5), Vector3(0, 0.08, 0.46))
	for side in [-1, 1]:
		Build.cyl(head, 0.11, 0.5, horn, Vector3(0.3 * side, 0.15, 0.1), Vector3(-40, 0, -50 * side), 0.02)
		Build.cyl(head, 0.03, 0.22, Build.mat(Color(0.95, 0.95, 0.9)), Vector3(0.12 * side, -0.38, 0.52), Vector3(10, 0, 0))
	for k in 5:
		var z := -0.7 + k * 0.32
		var spike := Build.cyl(body, 0.16, 0.5 + (2 - abs(k - 2)) * 0.15, ice, Vector3(0, 0.85 + (2 - abs(k - 2)) * 0.05, z), Vector3(-15, 0, 0), 0.0, 6)
		spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1, 1]:
		var arm := Build.pivot(body, Vector3(0.55 * side, -0.25, 0.65))
		Build.box(arm, Vector3(0.36, 0.95, 0.36), fur, Vector3(0, -0.45, 0))
		Build.box(arm, Vector3(0.42, 0.18, 0.5), horn, Vector3(0, -0.92, 0.08))
		_parts["arm%d" % side] = arm
		var leg := Build.pivot(_model, Vector3(0.5 * side, 1.0, -0.55))
		Build.box(leg, Vector3(0.38, 0.95, 0.42), fur, Vector3(0, -0.5, 0))
		Build.box(leg, Vector3(0.42, 0.16, 0.5), horn, Vector3(0, -0.95, 0.06))
		_parts["leg%d" % side] = leg

func _build_duskhound() -> void:
	var hide := Build.mat(Color(0.2, 0.18, 0.28) if not elite else Color(0.32, 0.12, 0.16), 0.7, 0.1)
	var belly := Build.mat(Color(0.36, 0.32, 0.44), 0.8)
	var stripe := Build.glow(Color(0.7, 0.45, 1.0) if not elite else Color(1.0, 0.4, 0.3), 2.6)
	var claw := Build.mat(Color(0.85, 0.82, 0.78), 0.4)
	var body := Build.pivot(_model, Vector3(0, 0.8, 0))
	_parts["body"] = body
	Build.sphere(body, 0.5, hide, Vector3(0, 0.05, -0.1), Vector3(0.85, 0.75, 1.6), 10)
	Build.sphere(body, 0.42, hide, Vector3(0, 0.12, 0.42), Vector3(0.95, 0.9, 1.0), 10)
	for k in 4:
		var st := Build.box(body, Vector3(0.82, 0.06, 0.08), stripe, Vector3(0, 0.3 - absf(k - 1.5) * 0.04, -0.5 + k * 0.28), Vector3(-10, 0, 0))
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.cyl(body, 0.08, 0.9, hide, Vector3(0, 0.2, -0.95), Vector3(-60, 0, 0), 0.02, 6)
	var head := Build.pivot(body, Vector3(0, 0.25, 0.8))
	_parts["head"] = head
	Build.box(head, Vector3(0.42, 0.34, 0.5), hide, Vector3(0, 0, 0.1))
	Build.box(head, Vector3(0.3, 0.18, 0.4), belly, Vector3(0, -0.12, 0.42))
	_eye = Build.box(head, Vector3(0.36, 0.06, 0.05), Build.glow(Color(0.85, 0.6, 1.0), 4.0), Vector3(0, 0.07, 0.36))
	for side in [-1, 1]:
		Build.cyl(head, 0.06, 0.34, hide, Vector3(0.16 * side, 0.28, -0.05), Vector3(-25, 0, 18 * side), 0.01, 5)
		var arm := Build.pivot(body, Vector3(0.28 * side, -0.15, 0.4))
		Build.box(arm, Vector3(0.16, 0.62, 0.18), hide, Vector3(0, -0.3, 0))
		Build.box(arm, Vector3(0.2, 0.08, 0.26), claw, Vector3(0, -0.62, 0.06))
		_parts["arm%d" % side] = arm
		var leg := Build.pivot(_model, Vector3(0.28 * side, 0.75, -0.5))
		Build.box(leg, Vector3(0.18, 0.66, 0.22), hide, Vector3(0, -0.35, 0))
		Build.box(leg, Vector3(0.2, 0.08, 0.26), claw, Vector3(0, -0.72, 0.06))
		_parts["leg%d" % side] = leg

func _rimeback(delta: float, to_player: Vector3, dist: float) -> bool:
	## Returns true while the rimeback is busy with a charge (it handles its own movement then).
	var flat := Vector3(to_player.x, 0, to_player.z)
	if _state == "charge_windup":
		velocity.x = 0
		velocity.z = 0
		_face(flat, delta, 10.0)
		if _state_t > 0.55:
			_state = "charge"
			_state_t = 0.0
			_charge_dir = flat.normalized()
			_charge_hit = false
			Sfx.play_at("boost", global_position, -2.0, 0.5)
		_gravity_move(delta)
		return true
	if _state == "charge":
		var spd: float = cfg["speed"] * (2.6 if type == "duskhound" else 3.4)
		if _ledge_ahead(_charge_dir) or is_on_wall() and _state_t > 0.15:
			_state_t = 9.0
		velocity.x = _charge_dir.x * spd
		velocity.z = _charge_dir.z * spd
		if not _charge_hit and global_position.distance_to(_player.global_position) < 2.2:
			_charge_hit = true
			_player.take_damage(cfg["damage"] * (1.4 if elite else 1.0), global_position, "charge")
			_player.velocity += _charge_dir * 9.0 + Vector3.UP * 5.0
			_player.shake(0.5)
		if int(_state_t * 10.0) % 2 == 0:
			FX.sparks(global_position + Vector3.UP * 0.1, Color(0.9, 0.95, 1.0), 2, 3.0)
		if _state_t > 1.0:
			_state = "recover"
			_state_t = 0.0
			_attack_cd = randf_range(2.0, 3.0)
		_gravity_move(delta)
		return true
	if active and _stagger <= 0.0 and _attack_cd <= 0.0 and dist > 5.0 and dist < 16.0 and _state == "chase":
		_state = "charge_windup"
		_state_t = 0.0
		Sfx.play_at("alarm", global_position, -8.0, 0.4)
		_gravity_move(delta)
		return true
	return false

func _build_duneborer() -> void:
	var shell := Build.mat(Color(0.82, 0.55, 0.28) if not elite else Color(0.55, 0.25, 0.2), 0.55, 0.25)
	var belly := Build.mat(Color(0.95, 0.82, 0.6), 0.8)
	var dark := Build.mat(Color(0.2, 0.12, 0.1), 0.7)
	var tooth := Build.mat(Color(0.98, 0.95, 0.85), 0.4)
	var body := Build.pivot(_model, Vector3(0, 0.9, 0))
	_parts["body"] = body
	for k in 4:
		var r := 0.62 - k * 0.1
		Build.sphere(body, r, shell, Vector3(0, 0.05 * k, -0.45 * k), Vector3(1.0, 0.85, 1.1), 10)
		Build.torus(body, r * 0.9, r * 1.02, dark, Vector3(0, 0.05 * k, -0.45 * k + 0.25), Vector3(90, 0, 0))
	Build.sphere(body, 0.5, belly, Vector3(0, -0.25, 0.1), Vector3(1.0, 0.6, 1.3), 10)
	var head := Build.pivot(body, Vector3(0, 0.15, 0.55))
	_parts["head"] = head
	Build.sphere(head, 0.55, shell, Vector3(0, 0.05, 0.1), Vector3(1.0, 0.9, 0.9), 12)
	Build.cyl(head, 0.42, 0.2, Build.mat(Color(0.35, 0.08, 0.1), 0.9), Vector3(0, 0.0, 0.48), Vector3(90, 0, 0), -1.0, 14)
	for i in 10:
		var a := i * TAU / 10.0
		Build.cyl(head, 0.06, 0.22, tooth, Vector3(cos(a) * 0.34, sin(a) * 0.34, 0.55), Vector3(90, 0, 0) + Vector3(-sin(a) * 25.0, cos(a) * 25.0, 0), 0.0, 4)
	_eye = Build.box(head, Vector3(0.5, 0.06, 0.05), Build.glow(Color(1.0, 0.85, 0.3), 3.5), Vector3(0, 0.42, 0.42))
	for k in 3:
		var fin := Build.cyl(body, 0.18, 0.55 - k * 0.1, Build.mat(Color(0.5, 0.3, 0.18), 0.5), Vector3(0, 0.62 - k * 0.04, -0.15 - k * 0.45), Vector3(-30, 0, 0), 0.0, 4)
		fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1, 1]:
		var arm := Build.pivot(body, Vector3(0.5 * side, -0.25, 0.4))
		Build.box(arm, Vector3(0.2, 0.7, 0.24), shell, Vector3(0, -0.3, 0.12), Vector3(30, 0, 0))
		Build.box(arm, Vector3(0.12, 0.1, 0.4), dark, Vector3(0, -0.62, 0.35))
		_parts["arm%d" % side] = arm
	# What shows above the sand while it swims: a ridge of fins and a dust wake
	_fin = Node3D.new()
	add_child(_fin)
	for k in 3:
		var f := Build.cyl(_fin, 0.22, 0.7 - k * 0.15, Build.mat(Color(0.5, 0.3, 0.18), 0.5), Vector3(0, 0.25, -k * 0.55), Vector3(-25, 0, 0), 0.0, 4)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.sphere(_fin, 0.9, Build.mat(Color(0.86, 0.68, 0.45), 0.95), Vector3(0, -0.1, -0.5), Vector3(1.0, 0.25, 1.8), 8)
	_fin.visible = false
	_warn = Build.cyl(self, 2.4, 0.05, Build.glow(Color(1.0, 0.45, 0.2, 0.5), 1.5), Vector3(0, 0.08, 0), Vector3.ZERO, -1.0, 24)
	_warn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_warn.top_level = true
	_warn.visible = false
	_set_burrowed(true)

func _set_burrowed(on: bool) -> void:
	burrowed = on
	_fin.visible = on
	_model.visible = not on
	collision_layer = 0 if on else 4

func _duneborer(delta: float, to_player: Vector3, dist: float) -> void:
	## Swims under the sand toward Jax, circles, marks a strike spot, then erupts under it. It can
	## only be hurt while it's up out of the ground.
	var flat := Vector3(to_player.x, 0, to_player.z)
	var speed: float = cfg["speed"]
	var move := Vector3.ZERO
	if _state in ["idle", "chase", "return"] and not burrowed:
		_set_burrowed(true)
		_model.position.y = 0.0
		_warn.visible = false
	match _state:
		"windup":
			_warn.global_position = Vector3(global_position.x, Terrain.height_at(global_position.x, global_position.z) + 0.08, global_position.z)
			_warn.scale = Vector3.ONE * (0.5 + clamp(_state_t / 0.7, 0.0, 1.0) * 0.5)
			if _state_t > 0.7:
				_warn.visible = false
				_set_burrowed(false)
				_state = "erupt"
				_state_t = 0.0
				_model.position.y = -1.6
				FX.ring(global_position + Vector3.UP * 0.2, Color(0.95, 0.75, 0.45), 3.5, 0.4)
				FX.sparks(global_position + Vector3.UP * 0.5, Color(0.92, 0.75, 0.5), 26, 9.0)
				Sfx.play_at("explode", global_position, -6.0, 1.6)
				if _player.global_position.distance_to(global_position) < 2.6:
					_player.take_damage(cfg["damage"] * (1.4 if elite else 1.0), global_position, "erupt")
					_player.velocity += Vector3.UP * 9.0 + flat.normalized() * 3.0
					_player.shake(0.5)
		"erupt":
			_model.position.y = lerp(-1.6, 0.0, clamp(_state_t / 0.25, 0.0, 1.0))
			_face(flat, delta, 10.0)
			if _state_t > 0.3:
				_state = "exposed"
				_state_t = 0.0
				_attack_cd = 0.6
		"exposed":
			if _stagger <= 0.0:
				_face(flat, delta, 6.0)
				if dist < 2.6 and _attack_cd <= 0.0:
					_attack_cd = 1.3
					var fwd := Basis(Vector3.UP, _model.rotation.y) * Vector3(0, 0, 1)
					if fwd.dot(flat.normalized()) > 0.3:
						_player.take_damage(cfg["damage"] * 0.7, global_position, "bite")
					Sfx.play_at("wrench", global_position, -4.0, 0.5)
				elif dist > 2.2:
					move = flat.normalized() * speed * 0.35
			if _state_t > (2.8 if not elite else 2.0):
				_state = "dive"
				_state_t = 0.0
		"dive":
			_model.position.y = lerp(0.0, -1.8, clamp(_state_t / 0.35, 0.0, 1.0))
			if _state_t > 0.35:
				_set_burrowed(true)
				_model.position.y = 0.0
				_state = "chase" if active else "idle"
				_state_t = 0.0
				_attack_cd = randf_range(1.2, 2.2)
				FX.sparks(global_position + Vector3.UP * 0.3, Color(0.92, 0.75, 0.5), 14, 5.0)
		_:
			if active and not _player.dead:
				var want := flat.normalized()
				if dist < 9.0:
					want = (want + want.rotated(Vector3.UP, PI * 0.5) * _orbit * 0.6).normalized()
				move = want * speed * 1.25
				_face(flat, delta, 5.0)
				if _attack_cd <= 0.0 and dist < 4.5 and _player.is_on_floor():
					_state = "windup"
					_state_t = 0.0
					_warn.visible = true
					_orbit = -_orbit
					Sfx.play_at("alarm", global_position, -10.0, 0.5)
			else:
				_wander_t -= delta
				if _state == "return" and global_position.distance_to(home) < 3.0:
					_state = "idle"
					hp = max_hp
				if _wander_t <= 0.0:
					_wander_t = randf_range(2.0, 4.0)
					_wander_target = home + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))
				var tw := (home if _state == "return" else _wander_target) - global_position
				tw.y = 0
				if tw.length() > 1.0:
					move = tw.normalized() * speed * (1.0 if _state == "return" else 0.5)
					_face(tw, delta, 4.0)
	if burrowed:
		_fin.rotation.y = _model.rotation.y
		_dust_t -= delta
		if _dust_t <= 0.0 and Vector3(velocity.x, 0, velocity.z).length() > 1.0:
			_dust_t = 0.12
			FX.sparks(global_position + Vector3.UP * 0.2, Color(0.9, 0.74, 0.5), 3, 2.5)
	if move.length() > 0.1 and _ledge_ahead(move):
		move = Vector3.ZERO
	if is_on_wall() and move.length() > 0.1:
		move = move.rotated(Vector3.UP, 0.9 * _orbit)
	var hv := Vector3(velocity.x, 0, velocity.z).lerp(move, clamp(delta * 6.0, 0.0, 1.0))
	velocity.x = hv.x
	velocity.z = hv.z
	_gravity_move(delta)
	var body: Node3D = _parts["body"]
	body.rotation.x = -0.35 if _state == "erupt" else (0.0 if _state != "exposed" else sin(_anim * 3.0) * 0.08)
	_parts["head"].rotation.x = sin(_anim * 5.0) * 0.1
	_parts["arm-1"].rotation.x = sin(_anim * 6.0) * 0.4
	_parts["arm1"].rotation.x = -sin(_anim * 6.0) * 0.4

func _gravity_move(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	elif velocity.y < 0.0:
		velocity.y = -1.0
	move_and_slide()

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _impulse.length() > 0.05:
		if (_last_kind == "pellet" or _last_kind == "wrench_heavy" or type == "hornet") or not _ledge_ahead(_impulse):
			move_and_collide(_impulse * delta)
		else:
			_impulse = Vector3.ZERO
		_impulse = _impulse.move_toward(Vector3.ZERO, (22.0 if is_on_floor() else 7.0) * delta)
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	_attack_cd -= delta
	_stagger -= delta
	_state_t += delta
	_anim += delta
	_chill = max(0.0, _chill - delta * 0.35)
	if frozen_t > 0.0:
		frozen_t -= delta
		if frozen_t <= 0.0:
			_thaw()
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			_gravity_move(delta)
			return
	if lifted_t > 0.0:
		lifted_t -= delta
		_float_in_well(delta)
		if lifted_t <= 0.0:
			grav_release()
		return
	var to_player := _player.global_position - global_position
	var dist := to_player.length()
	if global_position.y < -60.0:
		_die()  # knocked off a sky platform counts as a takedown
		return
	if not active and dist > 65.0:
		return  # Far-away idle robots sleep until Jax comes near
	if not active and dist < aggro_range and not _player.dead:
		active = true
		_state = "chase"
	if active and (_player.dead or global_position.distance_to(home) > 55.0 and dist > 25.0):
		active = false
		_state = "return"
	if type == "hornet":
		_fly(delta, to_player, dist)
	elif type == "trooper" or type == "aegis" or type == "bulwark":
		_trooper(delta, to_player, dist)
		if _stagger > 0.0:
			_humanoid.hurt()
		return
	elif (type == "rimeback" or type == "duskhound") and _rimeback(delta, to_player, dist):
		pass
	elif type == "duneborer":
		_duneborer(delta, to_player, dist)
		return
	else:
		_walk(delta, to_player, dist)
	_animate(delta)

func _end_flash() -> void:
	Surf.fx(_model, "flash", 0.0)

func _walk(delta: float, to_player: Vector3, dist: float) -> void:
	var move := Vector3.ZERO
	var speed: float = cfg["speed"]
	var flat := Vector3(to_player.x, 0, to_player.z)
	if _stagger > 0.0:
		pass
	elif _state == "windup":
		if _state_t > (0.75 if (type == "bruiser" or type == "golem") else 0.4):
			_do_melee(dist)
			_state = "recover"
			_state_t = 0.0
	elif _state == "recover":
		if _state_t > (0.9 if (type == "bruiser" or type == "golem") else 0.6):
			_state = "chase"
	elif active:
		var reach := 1.9 if (type == "scrapper" or type == "duskhound") else (2.6 if type == "rimeback" or type == "magmite" else 3.2)
		if type == "magmite" and dist > 6.0 and dist < 20.0 and _attack_cd <= 0.0:
			_attack_cd = randf_range(2.6, 3.4)
			_lob()
		if dist < reach and _attack_cd <= 0.0:
			_state = "windup"
			_state_t = 0.0
			_attack_cd = 1.6 if type == "scrapper" else 2.6
			if type == "bruiser" or type == "golem":
				Sfx.play_at("alarm", global_position, -6.0, 0.7)
		elif dist > reach * 0.8:
			move = flat.normalized() * speed
		else:
			move = flat.normalized().rotated(Vector3.UP, PI * 0.5) * _strafe_dir * speed * 0.4
		_face(flat, delta, 8.0)
	else:
		# Wander around home or walk back to it
		_wander_t -= delta
		if _state == "return" and global_position.distance_to(home) < 3.0:
			_state = "idle"
			hp = max_hp
		if _wander_t <= 0.0:
			_wander_t = randf_range(3.0, 6.0)
			_wander_target = home + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		var tw := (home if _state == "return" else _wander_target) - global_position
		tw.y = 0
		if tw.length() > 1.0:
			move = tw.normalized() * speed * (1.0 if _state == "return" else 0.35)
			_face(tw, delta, 4.0)
	if is_on_wall() and move.length() > 0.1:
		move = move.rotated(Vector3.UP, 0.9 * _strafe_dir)
	if move.length() > 0.1 and _ledge_ahead(move):
		move = Vector3.ZERO
	var hv := Vector3(velocity.x, 0, velocity.z).lerp(move, clamp(delta * 8.0, 0.0, 1.0))
	velocity.x = hv.x
	velocity.z = hv.z
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	elif velocity.y < 0.0:
		velocity.y = -1.0
	move_and_slide()

## Caught in a Grav Sling well: dragged towards its centre and held, spinning, off the ground.
func grav_lift(centre: Vector3, time: float) -> void:
	if _dead:
		return
	if lifted_t <= 0.0:
		_state = "chase"
		active = true
	lifted_t = maxf(lifted_t, time)
	_lift_c = centre

func grav_release() -> void:
	lifted_t = 0.0
	_stagger = maxf(_stagger, 0.6)
	velocity = Vector3(0, -3.0, 0)
	if _model and type != "hornet":
		_model.rotation.z = 0.0

func _float_in_well(delta: float) -> void:
	var goal := _lift_c
	var ground := Terrain.height_at(global_position.x, global_position.z)
	if type == "bruiser":
		goal.y = global_position.y
	else:
		goal.y = maxf(_lift_c.y - 0.8, ground + 1.4)
	var to := goal - global_position
	var v := to * 3.5
	if v.length() > 11.0:
		v = v.normalized() * 11.0
	velocity = velocity.lerp(v, clampf(delta * 6.0, 0.0, 1.0))
	move_and_slide()
	_model.rotation.y += delta * 2.5
	if type != "bruiser":
		_model.rotation.z = sin(_anim * 3.0) * 0.25
	_anim += delta
	if _humanoid:
		_humanoid.hurt()

func _ledge_ahead(move: Vector3) -> bool:
	## Stops walkers stepping off a drop (sky platforms) while chasing
	var ahead: Vector3 = global_position + move.normalized() * (cfg["radius"] + 1.0)
	return Terrain.height_at(ahead.x, ahead.z) < global_position.y - 2.5

func _fly(delta: float, to_player: Vector3, dist: float) -> void:
	var target := global_position
	var ground := Terrain.height_at(global_position.x, global_position.z)
	if active:
		var flat := Vector3(to_player.x, 0, to_player.z)
		var dir := flat.normalized()
		var want := 11.0
		target = _player.global_position - dir * want + dir.rotated(Vector3.UP, PI * 0.5) * _strafe_dir * 4.0
		target.y = _player.global_position.y + 4.5 + sin(_anim * 1.5) * 0.8
		if _state_t > 3.0:
			_state_t = 0.0
			_strafe_dir *= -1.0
		_face(flat, delta, 6.0)
		if _attack_cd <= 0.0 and dist < 28.0 and _stagger <= 0.0:
			_attack_cd = randf_range(1.6, 2.4)
			_shoot()
	else:
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = randf_range(2.0, 4.0)
			_wander_target = home + Vector3(randf_range(-8, 8), 4.0, randf_range(-8, 8))
		target = _wander_target
		var tw := target - global_position
		tw.y = 0
		if tw.length() > 0.5:
			_face(tw, delta, 3.0)
	target.y = max(target.y, ground + 2.5)
	var desired := (target - global_position)
	var spd: float = cfg["speed"] * (1.0 if active else 0.4)
	if desired.length() > spd:
		desired = desired.normalized() * spd
	if _stagger > 0.0:
		desired = Vector3.ZERO
	velocity = velocity.lerp(desired, clamp(delta * 3.0, 0.0, 1.0))
	move_and_slide()

func _face(dir: Vector3, delta: float, rate: float) -> void:
	if dir.length() < 0.05:
		return
	var a := atan2(dir.x, dir.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, a, clamp(rate * delta, 0.0, 1.0))

func _lob() -> void:
	## Magmites spit a glob of magma in a high arc at where Jax is standing
	var from := global_position + Vector3.UP * 1.3
	var target := _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.4
	var t := 1.1
	var g := 14.0
	var vel := (target - from) / t + Vector3.UP * 0.5 * g * t
	var p := Projectile.spawn(get_parent(), from, vel, cfg["damage"] * (1.4 if elite else 1.0), "mortar", "enemy", Color(1.0, 0.45, 0.15))
	p.gravity = g
	p.explode_radius = 2.0
	p.exclude = [get_rid()]
	p.life = 3.0
	Sfx.play_at("blaster", from, -6.0, 0.45)

func _shoot() -> void:
	var body: Node3D = _parts["body"]
	var from := body.global_position + Vector3(0, -0.1, 0)
	var aim := _player.global_position + Vector3(0, 1.0, 0) + _player.velocity * 0.25
	var dir := (aim - from).normalized()
	var p := Projectile.spawn(get_parent(), from, dir * 22.0, cfg["damage"], "plasma", "enemy", Color(1.0, 0.4, 0.2))
	p.exclude = [get_rid()]
	p.life = 3.0
	Sfx.play_at("blaster", from, -4.0, 0.6)

func _do_melee(dist: float) -> void:
	if type == "bruiser" or type == "golem":
		# Ground slam shockwave
		var front := global_position + Basis(Vector3.UP, _model.rotation.y) * Vector3(0, 0, 1.5)
		FX.ring(front + Vector3.UP * 0.2, Color(1.0, 0.5, 0.2), 5.0, 0.45)
		FX.sparks(front, Color(1.0, 0.7, 0.3), 20, 8.0)
		Sfx.play_at("explode", front, -4.0, 1.4)
		if _player.global_position.distance_to(front) < 14.0:
			_player.shake(0.6)
		if _player.global_position.distance_to(front) < 5.0 and _player.is_on_floor():
			_player.take_damage(cfg["damage"], front, "slam")
	else:
		if dist < 2.4:
			var fwd := Basis(Vector3.UP, _model.rotation.y) * Vector3(0, 0, 1)
			var to := (_player.global_position - global_position)
			to.y = 0
			if fwd.dot(to.normalized()) > 0.3:
				_player.take_damage(cfg["damage"] * (1.5 if elite else 1.0), global_position, "claw")
		Sfx.play_at("wrench", global_position, -4.0, 0.7)

func _animate(_delta: float) -> void:
	var body: Node3D = _parts.get("body")
	var hv := Vector3(velocity.x, 0, velocity.z).length()
	if type == "hornet":
		for k in ["rotor-1", "rotor1"]:
			if _parts.has(k):
				_parts[k].rotation.y += 0.9
		body.position.y = 0.4 + sin(_anim * 3.0) * 0.08
		body.rotation.x = clamp(hv * 0.05, 0.0, 0.35)
		return
	var step: float = sin(_anim * (4.0 + hv * 1.6)) * clamp(hv / 3.0, 0.0, 1.0) * 0.6
	if (type == "rimeback" or type == "duskhound") and _state == "charge":
		step = sin(_anim * 22.0) * 0.8
	if _parts.has("leg-1"):
		_parts["leg-1"].rotation.x = step
		_parts["leg1"].rotation.x = -step
	var base_y := 0.85 if type == "scrapper" else (1.15 if type == "rimeback" else (0.8 if (type == "magmite" or type == "duskhound") else 1.6))
	if (type == "rimeback" or type == "duskhound") and _state == "charge_windup":
		body.rotation.x = -0.15
		_parts["arm-1"].rotation.x = -0.6
		_parts["arm1"].rotation.x = -0.6
		body.position.y = base_y
		return
	body.position.y = base_y + abs(step) * 0.08
	var arm_l: Node3D = _parts.get("arm-1")
	var arm_r: Node3D = _parts.get("arm1")
	if _state == "windup":
		var k: float = clamp(_state_t / (0.75 if (type == "bruiser" or type == "golem") else 0.4), 0.0, 1.0)
		arm_l.rotation.x = -k * 2.2
		arm_r.rotation.x = -k * 2.2
		body.rotation.x = -k * 0.25
	elif _state == "recover":
		arm_l.rotation.x = lerp(0.8, 0.0, clamp(_state_t * 2.0, 0.0, 1.0))
		arm_r.rotation.x = arm_l.rotation.x
		body.rotation.x = 0.2 * (1.0 - clamp(_state_t * 2.0, 0.0, 1.0))
	else:
		arm_l.rotation.x = -step * 0.5
		arm_r.rotation.x = step * 0.5
		body.rotation.x = 0.0
	if _stagger > 0.0:
		body.rotation.z = sin(_anim * 40.0) * 0.08
	else:
		body.rotation.z = 0.0

# ------------------------------------------------------------------ damage
func take_damage(amount: float, from: Vector3, kind := "") -> void:
	if _dead or burrowed:
		return
	if type == "bulwark" and frozen_t <= 0.0 and _shield_blocks(from):
		FX.sparks(_parts["shield"].global_position, Color(1.0, 0.85, 0.4), 4, 3.0)
		Sfx.play_at("clang", global_position, -8.0, 1.4)
		get_tree().call_group("hud", "damage_number", global_position + Vector3.UP * 2.3, 0.0, false)
		if not active:
			active = true
			_state = "chase"
		if not Game.flags.has("bulwark_hint"):
			Game.flags["bulwark_hint"] = true
			Game.say("Pip", "Riot shield! See the glowing ring on the front? Tether it - key G - and pull!" if Game.flags.has("tether") else "Riot shield! Get round the side of him.")
		return
	if type == "aegis" and frozen_t <= 0.0 and _shield_blocks(from):
		if kind.begins_with("prism") or kind.begins_with("grav"):
			_shatter_shield()
			amount *= 0.5
		else:
			FX.sparks(_parts["shield"].global_position, Color(0.6, 0.95, 1.0), 4, 3.0)
			Sfx.play_at("shield", global_position, -8.0, 1.5)
			get_tree().call_group("hud", "damage_number", global_position + Vector3.UP * 2.2, 0.0, false)
			if not active:
				active = true
				_state = "chase"
			if not Game.flags.has("aegis_hint"):
				Game.flags["aegis_hint"] = true
				Game.say("Pip", "Starglass shield! Hit it from the side - or crack it with the Prism Cannon." if Game.weapons.has("prism") else "Starglass shield! Get round the side of him.")
			return
	var crit := kind == "bolt" and randf() < 0.25
	if crit:
		amount *= 1.6
	if (frozen_t > 0.0 and kind != "frost") or (lifted_t > 0.0 and type == "golem"):
		amount *= 1.5
	elif type == "magmite" and kind != "frost":
		amount *= 0.55
	elif type == "golem" and not kind.begins_with("grav"):
		amount *= 0.3
		if not Game.flags.has("golem_hint"):
			Game.flags["golem_hint"] = true
			Game.say("Pip", "That golem's solid stone! Lift it with the Grav Sling - key 9 - then hit it while it's floating." if Game.weapons.has("grav") else "That thing's solid stone. We need a way to get it off its feet.")
	if kind == "frost" and frozen_t <= 0.0:
		_chill += (0.12 if (elite or type == "bruiser") else 0.2) * (1.0 + Game.upgrades.get("frost", 0) * 0.25)
		if _chill >= 1.0:
			_freeze(1.6 if elite else 2.6)
	hp -= amount
	last_hit = Game.clock
	if not active:
		active = true
		_state = "chase"
		# Alert nearby friends
		for e in get_tree().get_nodes_in_group("enemy"):
			if e != self and e.global_position.distance_to(global_position) < 15.0:
				e.active = true
	get_tree().call_group("hud", "damage_number", global_position + Vector3.UP * (cfg["height"] + 0.4), amount, crit)
	_last_kind = kind
	_last_from = from
	var beast := type in ["rimeback", "duneborer", "duskhound"]
	Sfx.play_at("imp_beast" if beast else ("imp_stone" if type in ["golem", "magmite"] else "imp_robot"), global_position, -6.0 if kind in ["phaser", "frost", "pellet"] else -3.0)
	var push := global_position - from
	push.y = 0
	push = push.normalized()
	var weight: float = WEIGHT.get(type, 1.0) * (1.4 if elite else 1.0)
	var sh: Array = SHOVE.get(kind, SHOVE["blaster"])
	_impulse = (_impulse + push * float(sh[0]) / weight).limit_length(15.0)
	if sh[1] > 0.0 and (type != "bruiser" and type != "golem"):
		velocity.y = maxf(velocity.y, float(sh[1]) / weight) if kind != "pellet" else minf(velocity.y + sh[1], 3.0)
	if kind == "pellet":
		_stagger = minf(0.5, maxf(_stagger, 0.0) + sh[2] / weight)
	elif sh[2] > 0.0:
		_stagger = maxf(_stagger, float(sh[2]) / weight)
	elif type == "hornet":
		_stagger = maxf(_stagger, 0.08)
	if _stagger >= 0.25 and not elite and type != "bruiser" and type != "golem":
		_burst = 0
		if _state == "windup" or _state == "charge_windup":
			_state = "chase"
			_attack_cd = maxf(_attack_cd, 0.6)
	if _model:
		Surf.fx(_model, "flash", 0.28)
		get_tree().create_timer(0.07, false).timeout.connect(_end_flash)
		# Rock away from the blow, then spring back
		var front := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y)).dot(push) < 0.0
		var base := 1.15 if elite else 1.0
		if _flinch:
			_flinch.kill()
		_flinch = create_tween().set_parallel(true)
		_model.rotation.x = (-0.24 if front else 0.24) / weight * (0.4 if kind in ["phaser", "frost"] else 1.0)
		_model.scale = Vector3(1.06, 0.94, 1.06) * base
		_flinch.tween_property(_model, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_flinch.tween_property(_model, "scale", Vector3.ONE * base, 0.14)
	if hp <= 0.0:
		_die()

## The body is handed to the level so that it can fall apart properly while the enemy itself is already gone.
func _play_death() -> void:
	var mid := global_position + Vector3.UP * float(cfg["height"]) * 0.5
	var level := get_parent()
	if frozen_t > 0.0 and _ice_shell.visible:
		FX.debris(mid, Color(0.7, 0.9, 1.0), 16, 8.0, 0.2)
		FX.flash(mid, Color(0.7, 0.93, 1.0), 1.2, 0.25)
		Sfx.play_at("crystal_break", mid, 0.0)
		return
	var trooper := type in ["trooper", "aegis", "bulwark"]
	Sfx.play_at("en_recall" if trooper else ("en_voice_" + type if type in ["rimeback", "duneborer", "duskhound", "magmite", "golem"] else "en_die_robot"), mid, 0.0)
	if _corpses >= 8 or level == null or not is_inside_tree():
		_burst_fx(mid)
		return
	_corpses += 1
	var m := _model
	var at := m.global_transform
	remove_child(m)
	level.add_child(m)
	m.global_transform = at
	get_tree().create_timer(0.07, false).timeout.connect(func():
		if is_instance_valid(m):
			Surf.fx(m, "flash", 0.0))
	if _humanoid:
		_humanoid.speed = 0.0
		_humanoid.aiming = false
	_model = Node3D.new()
	add_child(_model)
	var away := global_position - _last_from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -at.basis.z
	var kind_of := type
	var h: float = cfg["height"]
	var t := m.create_tween()
	var gone := func():
		Enemy._corpses -= 1
		if is_instance_valid(m):
			m.queue_free()
	var dissolve := func(v: float, c: Color): Surf.fx(m, "dissolve", v, c)
	var blue := Color(0.4, 0.8, 1.0)
	if _last_kind == "wrench_heavy" and kind_of not in ["bruiser", "golem"]:
		# Home run
		t.tween_property(m, "global_position", at.origin + away * 15.0 + Vector3.UP * 9.0, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(m, "rotation", m.rotation + Vector3(13.0, 4.0, 0), 0.75)
		t.parallel().tween_property(m, "scale", Vector3.ONE * 0.35, 0.75).set_ease(Tween.EASE_IN)
		t.tween_callback(func():
			FX.flash(m.global_position, Color(1.0, 0.95, 0.7), 1.0, 0.3)
			Sfx.play_at("sparkle", m.global_position, 0.0))
	elif trooper:
		# Krell recall beacon: a double blink, then he is stretched up a column of light
		FX.ring(at.origin + Vector3.UP * 0.1, blue, 2.0, 0.4)
		t.tween_method(func(v: float): Surf.fx(m, "highlight", v, blue), 0.0, 1.0, 0.12)
		t.tween_method(func(v: float): Surf.fx(m, "highlight", v, blue), 1.0, 0.0, 0.12)
		t.tween_method(func(v: float): Surf.fx(m, "highlight", v, blue), 0.0, 1.0, 0.1)
		t.tween_callback(func():
			FX.flash(at.origin + Vector3.UP, blue, 1.3, 0.3)
			FX.beam(at.origin, at.origin + Vector3.UP * 14.0, blue, 0.35, 0.35))
		t.tween_property(m, "scale", Vector3(0.12, 2.6, 0.12), 0.18).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(m, "global_position", at.origin + Vector3.UP * 2.0, 0.18)
	elif kind_of == "hornet":
		var ground := Terrain.height_at(at.origin.x + away.x * 3.0, at.origin.z + away.z * 3.0)
		var down := Vector3(at.origin.x + away.x * 3.0, maxf(ground, at.origin.y - 14.0) + 0.2, at.origin.z + away.z * 3.0)
		t.tween_property(m, "global_position", down, 0.65).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(m, "rotation", m.rotation + Vector3(1.2, 15.0, 2.0), 0.65)
		for k in 5:
			m.get_tree().create_timer(0.12 * k, false).timeout.connect(func():
				if is_instance_valid(m):
					FX.dust(m.global_position, 2, 0.7, Color(0.25, 0.25, 0.28, 0.7), 0.5))
		t.tween_callback(func(): FX.explosion(m.global_position, 1.8))
	elif kind_of in ["bruiser", "golem"]:
		# Topples like a tree, thumps, then comes apart
		var axis := Vector3.UP.cross(away).normalized()
		var from_q := Quaternion(at.basis.orthonormalized())
		var sc := at.basis.get_scale()
		t.tween_method(func(k: float): m.global_basis = Basis(Quaternion(axis, k * 1.45) * from_q).scaled_local(sc), 0.0, 1.0, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		t.tween_callback(func():
			FX.dust(at.origin + away * h * 0.6, 12, 1.2, Color(0.75, 0.7, 0.62, 0.6), 4.0)
			FX.shake_near(at.origin, 0.5)
			Sfx.play_at("land_hard", at.origin, 2.0))
		t.tween_interval(0.25)
		t.tween_callback(func():
			FX.explosion(at.origin + away * h * 0.5 + Vector3.UP * 0.6, 3.6)
			FX.debris(at.origin + away * h * 0.4 + Vector3.UP, Color(0.42, 0.36, 0.32) if kind_of == "golem" else Color(0.7, 0.28, 0.18), 12, 9.0, 0.3))
	elif kind_of == "scrapper":
		t.tween_property(m, "global_position", at.origin + away * 1.2 + Vector3.UP * 1.3, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(m, "rotation", m.rotation + Vector3(-0.8, 7.0, 0.5), 0.42)
		t.tween_property(m, "global_position", at.origin + away * 2.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(func():
			FX.explosion(m.global_position + Vector3.UP * 0.5, 1.8)
			FX.debris(m.global_position + Vector3.UP * 0.5, Color(0.95, 0.72, 0.15), 8, 7.0, 0.2))
	else:
		# Beasts are never killed: beaten, they dive into the ground and away
		var dc: Color = {"rimeback": Color(0.9, 0.95, 1.0), "duneborer": Color(0.92, 0.75, 0.5), "duskhound": Color(0.7, 0.45, 1.0), "magmite": Color(1.0, 0.5, 0.15)}.get(kind_of, Color(0.8, 0.8, 0.8))
		FX.flash(mid, dc, 1.0, 0.25)
		t.tween_property(m, "global_position", at.origin + Vector3.UP * 0.7 + away * 0.8, 0.18).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(m, "rotation:x", -0.7, 0.18)
		t.tween_property(m, "global_position", at.origin + away * 2.2 - Vector3.UP * (h + 0.4), 0.35).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(m, "rotation:x", 1.2, 0.3)
		t.parallel().tween_callback(func():
			FX.dust(at.origin + away * 1.6, 12, 0.9, Color(dc, 0.7), 3.0)
			FX.sparks(at.origin + away * 1.6, dc, 18, 7.0)).set_delay(0.12)
	t.tween_callback(gone)

func _burst_fx(mid: Vector3) -> void:
	FX.explosion(mid, 2.0 if type != "bruiser" else 4.0)

func _freeze(time: float) -> void:
	frozen_t = time
	_chill = 0.0
	_state = "chase"
	_ice_shell.visible = true
	FX.sparks(global_position + Vector3.UP * cfg["height"] * 0.5, Color(0.8, 0.95, 1.0), 14, 4.0)
	Sfx.play_at("crystal", global_position, -4.0, 1.4)
	if type == "magmite" and _parts.has("glow"):
		for g in _parts["glow"]:
			g.material_override = Build.glow(Color(0.5, 0.85, 1.0), 2.0)

## Pip's Uplink: scrambles the robot's controller. It stands frozen, shields down, for a few seconds.
func uplink_jam(time: float, _from: Vector3) -> void:
	if _dead or burrowed:
		return
	if not active:
		active = true
	frozen_t = time
	_state = "chase"
	FX.sparks(global_position + Vector3.UP * cfg["height"] * 0.6, Color(1.0, 0.6, 0.25), 14, 4.0)
	FX.ring(global_position + Vector3.UP * cfg["height"] * 0.5, Color(1.0, 0.6, 0.25), 2.0, 0.3)
	Sfx.play_at("clang", global_position, -6.0, 1.6)
	get_tree().call_group("hud", "damage_number", global_position + Vector3.UP * (cfg["height"] + 0.6), 0.0, false)

func _thaw() -> void:
	frozen_t = 0.0
	if not _ice_shell.visible:
		return
	_ice_shell.visible = false
	FX.sparks(global_position + Vector3.UP * cfg["height"] * 0.5, Color(0.8, 0.95, 1.0), 8, 3.0)
	if type == "magmite" and _parts.has("glow"):
		for g in _parts["glow"]:
			g.material_override = Build.glow(Color(1.0, 0.45, 0.12) if not elite else Color(1.0, 0.75, 0.2), 3.0)

func _die() -> void:
	_dead = true
	remove_from_group("enemy")
	remove_from_group("damageable")
	if _warn != null and is_instance_valid(_warn):
		_warn.queue_free()
	_play_death()
	Game.enemies_defeated += 1
	Game.add_xp(cfg["xp"] * (2 if elite else 1))
	var parent := get_parent()
	var credit_range: Array = cfg["credits"]
	var c := randi_range(credit_range[0], credit_range[1]) * (2 if elite else 1)
	var origin := global_position + Vector3.UP * 0.6
	# The same credits as ever, thrown out as a handful of coins
	var coins := clampi(c / 3, 2, 8)
	for k in coins:
		var share := c / coins + (1 if k < c % coins else 0)
		if share > 0:
			Pickup.drop(parent, origin, "credits", share)
	if randf() < 0.35:
		Pickup.drop(parent, origin, "health", 20)
	if drop_bolts and Game.weapons.has("crossbow") and randf() < 0.4:
		Pickup.drop(parent, origin, "bolts", 3)
	get_tree().call_group("hud", "on_kill", elite)
	defeated.emit(self)
	queue_free()
