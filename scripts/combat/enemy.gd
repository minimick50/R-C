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
## Farthing's lost post fights back: boxers sit about looking like parcels until Jax is close, then the lid lifts and the
## gloves come out; stampers hop after him and leap to stamp the ground he stands on (a ring shows where); paperwings
## are folded birds that circle in flocks and dive.
## Jubilee's fairground robots: prize geese put their heads down and charge; skittles hop about in tens and knock each other
## flying when one goes down; and jacks sit in their boxes lobbing fireworks, ducking under the lid between volleys.
## Any enemy hit by enough Frost Lance shards freezes solid for a few seconds and takes extra damage.

signal defeated(enemy: Enemy)

## These two charge in the same way.
const HOUNDS := ["duskhound", "goose"]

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
	"boxer": {"name": "Boxed Boxer", "hp": 80.0, "speed": 5.4, "damage": 14.0, "xp": 30, "credits": [8, 14], "radius": 0.6, "height": 1.5},
	"stamper": {"name": "Stamper", "hp": 150.0, "speed": 5.0, "damage": 20.0, "xp": 48, "credits": [12, 20], "radius": 0.75, "height": 2.4},
	"paperwing": {"name": "Paperwing", "hp": 30.0, "speed": 8.5, "damage": 9.0, "xp": 16, "credits": [3, 7], "radius": 0.55, "height": 0.8},
	"goose": {"name": "Prize Goose", "hp": 85.0, "speed": 6.0, "damage": 13.0, "xp": 32, "credits": [8, 14], "radius": 0.55, "height": 1.7},
	"skittle": {"name": "Skittle", "hp": 48.0, "speed": 5.6, "damage": 10.0, "xp": 20, "credits": [4, 9], "radius": 0.45, "height": 1.6},
	"jack": {"name": "Jack-in-the-Box", "hp": 110.0, "speed": 0.0, "damage": 14.0, "xp": 38, "credits": [10, 16], "radius": 0.65, "height": 1.9},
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
	"hammer": [6.0, 1.2, 0.35], "hammer_heavy": [11.0, 8.0, 0.9], "hammer_slam": [7.0, 7.0, 0.8], "arc": [0.0, 0.0, 0.18],
	"seeker": [4.0, 2.0, 0.2], "prism": [3.0, 0.0, 0.15], "pip": [0.25, 0.0, 0.0], "pip_big": [4.0, 1.5, 0.25],
	"prism_full": [8.0, 2.0, 0.4], "disc": [3.0, 0.5, 0.2], "grav": [5.0, 3.0, 0.4], "tether": [0.0, 0.0, 0.0],
}
const HORNET_AIM := 0.42        # how long a hornet takes aim, in seconds
const WEIGHT := {"scrapper": 0.8, "hornet": 0.8, "duskhound": 0.8, "paperwing": 0.6, "stamper": 2.2, "bulwark": 1.5, "duneborer": 1.5,
	"rimeback": 1.5, "bruiser": 3.0, "golem": 3.0}
static var _corpses := 0
static var _down := 0           # how many have gone down in the fight that is on
static var _down_at := -100.0
var _impulse := Vector3.ZERO
var _gait := randf() * TAU
var _frost_shown := 0.0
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
var _circle: MeshInstance3D            # the danger circle under a slam that is on its way
var _menace_k := 0.0            # how red it glows while it winds up
var _player: Player
var _dead := false
var _strafe_dir := 1.0
var _held_t := 0.0             # how long it has been walking on the spot
var _side_t := 0.0
var _side := 1.0
var _look_t := randf() * 0.2
var _turn := 0.0
var _humanoid: Humanoid
var _burst := 0
var _burst_t := 0.0
var _charge_dir := Vector3.FORWARD
var _charge_hit := false
var burrowed := false
var _fin: Node3D
var _warn: MeshInstance3D
var _dust_t := 0.0
var _dig_t := 0.0            # a borer that gets no nearer goes under whatever is in its way
var _dig_from := 0.0
var _dig_wall := false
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
	max_hp = cfg["hp"] * (2.2 if elite else 1.0) * Game.toughness()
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
		"boxer": _build_boxer()
		"goose": _use("enemy_goose", {"feather_white": Color(0.98, 0.75, 0.3), "paint_teal": Color(0.8, 0.15, 0.2)} if elite else {})
		"skittle": _use("enemy_skittle", {"paint_white": Color(0.98, 0.78, 0.3)} if elite else {})
		"jack": _build_jack()
		"stamper": _build_stamper()
		"paperwing": _use("enemy_paperwing", {"plain_white": Color(1.0, 0.85, 0.5)} if elite else {})
	if elite:
		_model.scale *= 1.15
	_ice_shell = Build.sphere(self, 1.0, Build.mat(Color(0.7, 0.9, 1.0, 0.55), 0.05, 0.3), Vector3(0, cfg["height"] * 0.5, 0),
		Vector3(cfg["radius"] * 1.6, cfg["height"] * 0.75, cfg["radius"] * 1.6), 10)
	_ice_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ice_shell.visible = false
	_wander_target = home
	_attack_cd = randf_range(0.5, 1.5)
	_strafe_dir = 1.0 if randf() > 0.5 else -1.0

# ------------------------------------------------------------------ models
## Puts a Blender model in place and hands its moving parts to the animation code below.
func _use(id: String, palette := {}) -> Node3D:
	var m := Models.make(id, palette)
	_model.add_child(m)
	var names := {"body": "body", "head": "head", "arm-1": "arm_l", "arm1": "arm_r", "leg-1": "leg_l", "leg1": "leg_r",
		"rotor-1": "rotor_l", "rotor1": "rotor_r", "glove-1": "glove_l", "glove1": "glove_r"}
	for k in names:
		var n := m.find_child(names[k], true, false) as Node3D
		if n:
			_parts[k] = n
	_eye = m.find_child("eye", true, false) as MeshInstance3D
	return m

func _build_scrapper() -> void:
	_use("enemy_scrapper", {"paint_body": Color(0.85, 0.25, 0.2)} if elite else {})

func _build_hornet() -> void:
	_use("enemy_hornet", {"paint_body": Color(0.85, 0.25, 0.2)} if elite else {})

func _build_bruiser() -> void:
	# Named heavies get a livery of their own, so that no two mini-bosses look alike
	var paints := [Color(0.24, 0.3, 0.42), Color(0.2, 0.42, 0.38), Color(0.45, 0.25, 0.5), Color(0.8, 0.52, 0.12), Color(0.3, 0.32, 0.34),
		Color(0.62, 0.16, 0.22)]
	_use("enemy_bruiser", {"paint_red": paints[absi(hash(display_name)) % paints.size()], "glow_eye": Color(1.0, 0.3, 0.2)} if elite else {})

func _build_golem() -> void:
	_use("enemy_golem", {"glow_core": Color(0.75, 0.55, 1.0), "stone_block": Color(0.3, 0.3, 0.4)} if elite else {})
	Build.light(_parts["body"], Vector3(0, 0.3, 1.0), Color(1.0, 0.6, 0.2) if not elite else Color(0.75, 0.55, 1.0), 1.0, 5.0)

func _build_trooper() -> void:
	_humanoid = Humanoid.new()
	_model.add_child(_humanoid)
	var plate := Color(0.95, 0.72, 0.15) if not elite else Color(0.85, 0.25, 0.2)
	_humanoid.build(Cast.soldier(plate))
	var gun := Gear.krell(plate)
	_humanoid.hand_r.add_child(gun)
	gun.rotation_degrees = Vector3(90, 0, 0)
	gun.position = Vector3(0, -0.02, 0.02)
	_parts["gun"] = gun
	_humanoid.hold = gun.get_node("Hold")
	_parts["body"] = _humanoid.torso

func _build_aegis_shield() -> void:
	var shield := Models.make("shield_aegis", {"glass_pane": Color(0.5, 0.92, 1.0, 0.4),
		"paint_body": Color(0.85, 0.25, 0.2) if elite else Color(0.95, 0.72, 0.15)})
	_humanoid.torso.add_child(shield)
	shield.position = Vector3(-0.12, 0.25, 0.62)
	_parts["shield"] = shield

func _build_bulwark_shield() -> void:
	var shield := Models.make("shield_bulwark", {"paint_body": Color(0.85, 0.25, 0.2) if elite else Color(0.95, 0.72, 0.15)})
	_humanoid.torso.add_child(shield)
	shield.position = Vector3(-0.12, 0.18, 0.66)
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
		Game.say("Pip", "Shield's gone! He's just somebody in a very heavy hat now.")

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
	move = _round(move, delta)
	if move.length() > 0.1 and _ledge_ahead(move):
		move = Vector3.ZERO
		_strafe_dir *= -1.0
	# He plants his feet to shoot
	if _burst > 0:
		move *= 0.2
	_humanoid.arm_kick = lerpf(_humanoid.arm_kick, 0.0, clampf(delta * 14.0, 0.0, 1.0))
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
	_humanoid.arm_kick = 16.0
	FX.muzzle(_parts["gun"].get_node("Muzzle"), Color(1.0, 0.45, 0.25), 0.26)
	Sfx.play_at("en_trooper_shot", from, -4.0)

# ------------------------------------------------------------------ AI
func _build_magmite() -> void:
	var m := _use("enemy_magmite", {"basalt_shell": Color(0.36, 0.14, 0.11), "glow_magma": Color(1.0, 0.75, 0.2)} if elite else {})
	_parts["glow"] = [m.find_child("maw", true, false)]
	Build.light(_parts["body"], Vector3(0, 0.6, 0), Color(1.0, 0.45, 0.15), 0.8, 4.0)

func _build_rimeback() -> void:
	_use("enemy_rimeback", {"fur_coat": Color(0.55, 0.6, 0.7), "glow_ice": Color(0.75, 0.5, 1.0)} if elite else {})

func _build_duskhound() -> void:
	_use("enemy_duskhound", {"scales_hide": Color(0.34, 0.12, 0.17), "glow_stripe": Color(1.0, 0.4, 0.3)} if elite else {})

func _build_boxer() -> void:
	_use("enemy_boxer", {"canvas_card": Color(0.45, 0.2, 0.42)} if elite else {})
	_disguise(not elite)

## A boxer at rest is just a parcel: lid shut, gloves in, feet tucked away.
func _disguise(on: bool) -> void:
	for k in ["arm-1", "arm1", "leg-1", "leg1"]:
		_parts[k].visible = not on
	_eye.visible = not on
	_parts["body"].position.y = 0.37 if on else 0.72
	_parts["head"].rotation.x = 0.0

func _boxer_rest(delta: float) -> void:
	if not _parts["arm1"].visible:
		_model.position.y = maxf(0.0, sin(_anim * 0.9) - 0.97) * 3.0
	else:
		_disguise(true)
	velocity.x = 0.0
	velocity.z = 0.0
	_gravity_move(delta)

func _boxer_wake() -> void:
	_disguise(false)
	_model.position.y = 0.0
	_attack_cd = 0.7
	velocity.y = 5.0
	FX.debris(global_position + Vector3.UP * 1.2, Color(0.95, 0.9, 0.78), 6, 4.0, 0.1)
	Sfx.play_at("alarm", global_position, -6.0, 1.7)
	if not Game.flags.has("boxer_hint"):
		Game.flags["boxer_hint"] = true
		Game.say("Pip", "That parcel's got GLOVES! Jax, some of these boxes are boxing!")

func _build_jack() -> void:
	var m := _use("enemy_jack", {"paint_violet": Color(0.75, 0.15, 0.2)} if elite else {})
	for k in ["lid", "spring"]:
		_parts[k] = m.find_child(k, true, false)
	_jack_pose(0.0)

## up: 0 shut in the box, 1 sprung right out.
func _jack_pose(up: float) -> void:
	_parts["lid"].rotation.x = -1.9 * minf(1.0, up * 2.0)
	_parts["spring"].scale.y = maxf(0.05, up * 1.25)
	_parts["spring"].visible = up > 0.05
	_parts["head"].position.y = lerpf(0.28, 1.4, up) + sin(_anim * 9.0) * 0.06 * up
	_parts["head"].scale = Vector3.ONE * lerpf(0.7, 1.0, up)
	_parts["head"].visible = up > 0.03
	_parts["head"].rotation.z = sin(_anim * 6.0) * 0.12 * up

var _jack_up := 0.0

func _jack(delta: float, to_player: Vector3, dist: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_gravity_move(delta)
	var out := active and dist < 34.0 and _stagger <= 0.0 and fmod(_state_t, 5.2) < 3.4
	_jack_up = move_toward(_jack_up, 1.0 if out else 0.0, delta * (5.0 if out else 3.0))
	_jack_pose(_jack_up)
	if not active:
		return
	_face(Vector3(to_player.x, 0, to_player.z), delta, 6.0)
	if _jack_up >= 1.0 and _attack_cd <= 0.0:
		_attack_cd = 0.85 if not elite else 0.55
		var from: Vector3 = _parts["head"].global_position + Vector3.UP * 0.9
		var target := _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.6 + Vector3(randf_range(-1.6, 1.6),
			0, randf_range(-1.6, 1.6))
		var t := 1.15
		var p := Projectile.spawn(get_parent(), from, (target - from) / t + Vector3.UP * 0.5 * 14.0 * t, cfg["damage"], "mortar", "enemy",
			[Color(1.0, 0.4, 0.4), Color(0.4, 0.9, 1.0), Color(1.0, 0.8, 0.3)][randi() % 3])
		p.gravity = 14.0
		p.explode_radius = 2.0
		p.exclude = [get_rid()]
		p.life = 3.0
		Sfx.play_at("boost", from, -4.0, 1.5)

func _build_stamper() -> void:
	_use("enemy_stamper", {"wood_handle": Color(0.25, 0.14, 0.3), "paint_blue": Color(0.7, 0.16, 0.14)} if elite else {})
	_warn = Danger.circle(self, Vector3(0, 0.08, 0), 3.2, Color(1.0, 0.3, 0.25))
	_warn.top_level = true
	_warn.visible = false

func _stamper(delta: float, to_player: Vector3, dist: float) -> void:
	## Hops after Jax, crouches, then leaps to stamp the spot he was standing on.
	var flat := Vector3(to_player.x, 0, to_player.z)
	var body: Node3D = _parts["body"]
	var squash := 1.0
	match _state:
		"crouch":
			squash = 1.0 - 0.35 * clampf(_state_t / 0.5, 0.0, 1.0)
			velocity.x = 0.0
			velocity.z = 0.0
			_face(flat, delta, 10.0)
			_warn.set_instance_shader_parameter("fill", clampf(_state_t / 1.35, 0.02, 1.0))
			if _state_t > 0.55:
				_state = "leap"
				_state_t = 0.0
				var t := 0.8
				var to := _wander_target - global_position
				velocity = Vector3(to.x / t, (to.y + 0.5 * 22.0 * t * t) / t, to.z / t)
				_impulse = Vector3.ZERO
				Sfx.play_at("boost", global_position, -4.0, 0.7)
		"leap":
			squash = 1.15
			_warn.set_instance_shader_parameter("fill", clampf((_state_t + 0.55) / 1.35, 0.02, 1.0))
			if _state_t > 0.3 and is_on_floor():
				_state = "recover"
				_state_t = 0.0
				_attack_cd = randf_range(1.8, 2.6)
				_warn.visible = false
				FX.ring(global_position + Vector3.UP * 0.15, Color(1.0, 0.35, 0.3), 4.0, 0.4)
				FX.dust(global_position, 10, 0.8, Color(0.85, 0.75, 0.55, 0.6), 4.0)
				Sfx.play_at("land_hard", global_position, 2.0, 1.1)
				if dist < 14.0:
					_player.shake(0.4)
				if flat.length() < 3.2 and absf(to_player.y) < 1.2:
					_player.take_damage(cfg["damage"] * (1.3 if elite else 1.0), global_position, "stamp")
		"recover":
			squash = 0.75 + 0.25 * clampf(_state_t / 0.5, 0.0, 1.0)
			velocity.x = 0.0
			velocity.z = 0.0
			if _state_t > (0.9 if not elite else 0.5):
				_state = "chase"
		_:
			_warn.visible = false
			var goal := flat
			if not active:
				_wander_t -= delta
				if _state == "return" and global_position.distance_to(home) < 3.0:
					_state = "idle"
					hp = max_hp
				if _wander_t <= 0.0:
					_wander_t = randf_range(3.0, 6.0)
					_wander_target = home + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
				goal = (home if _state == "return" else _wander_target) - global_position
				goal.y = 0.0
			_face(goal, delta, 6.0)
			if active and _stagger <= 0.0 and _attack_cd <= 0.0 and dist < 14.0 and is_on_floor() and absf(to_player.y) < 5.0:
				_state = "crouch"
				_state_t = 0.0
				_wander_target = _player.global_position + Vector3(_player.velocity.x, 0, _player.velocity.z) * 0.35
				_warn.global_position = _wander_target + Vector3.UP * 0.1
				_warn.visible = true
			elif is_on_floor():
				velocity.x = 0.0
				velocity.z = 0.0
				squash = 0.85
				if _stagger <= 0.0 and goal.length() > (3.0 if active else 1.0) and _orbit <= 0.0 and not _ledge_ahead(goal):
					var v := goal.normalized() * float(cfg["speed"]) * (1.0 if active or _state == "return" else 0.5)
					velocity = Vector3(v.x, 4.2, v.z)
					_orbit = 0.22
				_orbit -= delta
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	move_and_slide()
	body.scale = body.scale.lerp(Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash)), clampf(delta * 14.0, 0.0, 1.0))
	_parts["head"].rotation.x = clampf(-velocity.y * 0.03, -0.3, 0.3)
	_parts["arm-1"].rotation.z = clampf(-velocity.y * 0.12, -0.9, 0.6)
	_parts["arm1"].rotation.z = -_parts["arm-1"].rotation.z

func _paperwing(delta: float, to_player: Vector3, dist: float) -> void:
	## Circles above Jax with the flock, folds its wings, and dives straight through him.
	var flat := Vector3(to_player.x, 0, to_player.z)
	var want := Vector3.ZERO
	var flap := sin(_anim * (16.0 if _state != "dive" else 0.0)) * 0.55
	if _state == "dive":
		flap = -0.7
		want = _charge_dir * 20.0
		velocity = want
		if not _charge_hit and global_position.distance_to(_player.global_position + Vector3.UP * 0.9) < 1.5:
			_charge_hit = true
			_player.take_damage(cfg["damage"] * (1.4 if elite else 1.0), global_position, "dive")
		if _state_t > 0.85 or is_on_floor() or is_on_wall():
			_state = "chase"
			_state_t = 0.0
			_attack_cd = randf_range(2.2, 3.6)
			velocity = Vector3(velocity.x * 0.4, 7.0, velocity.z * 0.4)
	else:
		var target := _wander_target + Vector3.UP * 4.0
		if active:
			var around := (-flat).normalized().rotated(Vector3.UP, 0.7 * _strafe_dir) * 8.0
			target = _player.global_position + around + Vector3.UP * (5.0 + sin(_anim * 1.3 + _gait) * 0.8)
			if _attack_cd <= 0.0 and _stagger <= 0.0 and dist < 16.0:
				_state = "dive"
				_state_t = 0.0
				_charge_hit = false
				_charge_dir = (_player.global_position + Vector3.UP * 0.9 + _player.velocity * 0.2 - global_position).normalized()
				Sfx.play_at("hammer", global_position, -8.0, 2.0)
		else:
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(2.0, 4.0)
				_wander_target = home + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
		target.y = maxf(target.y, Terrain.height_at(global_position.x, global_position.z) + 2.5)
		want = (target - global_position).limit_length(float(cfg["speed"]) * (1.0 if active else 0.5))
		velocity = velocity.lerp(Vector3.ZERO if _stagger > 0.0 else want, clampf(delta * 3.5, 0.0, 1.0))
	move_and_slide()
	_face(Vector3(velocity.x, 0, velocity.z) if _state == "dive" or not active else flat, delta, 9.0)
	_parts["body"].rotation.x = lerpf(_parts["body"].rotation.x, clampf(-velocity.y * 0.05, -0.6, 0.9), clampf(delta * 8.0, 0.0, 1.0))
	_parts["arm1"].rotation.z = flap
	_parts["arm-1"].rotation.z = -flap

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
		var spd: float = cfg["speed"] * (2.6 if type in HOUNDS else 3.4)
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
	_use("enemy_duneborer", {"chitin_shell": Color(0.55, 0.25, 0.2)} if elite else {})
	# What shows above the sand while it swims: a ridge of fins and a dust wake
	_fin = Node3D.new()
	add_child(_fin)
	for k in 3:
		var f := Build.cyl(_fin, 0.22, 0.7 - k * 0.15, Build.mat(Color(0.5, 0.3, 0.18), 0.5), Vector3(0, 0.25, -k * 0.55), Vector3(-25, 0, 0), 0.0, 4)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.sphere(_fin, 0.9, Build.mat(Color(0.86, 0.68, 0.45), 0.95), Vector3(0, -0.1, -0.5), Vector3(1.0, 0.25, 1.8), 8)
	_fin.visible = false
	_warn = Danger.circle(self, Vector3(0, 0.08, 0), 2.6, Color(1.0, 0.45, 0.2))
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
			_warn.set_instance_shader_parameter("fill", clampf(_state_t / 0.7, 0.02, 1.0))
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
					Sfx.play_at("hammer", global_position, -4.0, 0.5)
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
	if burrowed and active:
		_dig_wall = _dig_wall or is_on_wall()
		_dig_t += delta
		if _dig_t > 1.0:
			if _dig_wall and dist > 5.0 and dist > _dig_from - 1.0:
				_dig_under(flat.normalized())
			_dig_t = 0.0
			_dig_from = dist
			_dig_wall = false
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
		if (_last_kind == "pellet" or _last_kind == "hammer_heavy" or type in ["hornet", "paperwing"]) or not _ledge_ahead(_impulse):
			move_and_collide(_impulse * delta)
		else:
			_impulse = Vector3.ZERO
		_impulse = _impulse.move_toward(Vector3.ZERO, (22.0 if is_on_floor() else 7.0) * delta)
	if _player == null or not is_instance_valid(_player):
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
		if not active and not type in ["hornet", "paperwing", "duneborer"]:
			Tidy.robot(self)
	_attack_cd -= delta
	_stagger -= delta
	_state_t += delta
	_anim += delta
	_chill = max(0.0, _chill - delta * 0.35)
	var frost := 1.0 if frozen_t > 0.0 and _ice_shell.visible else _chill * 0.75
	if absf(frost - _frost_shown) > 0.02 or (frost == 0.0 and _frost_shown > 0.0):
		_frost_shown = frost
		Surf.fx(_model, "frost", frost)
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
	# Nobody attacks a man who is lying down, or in the middle of a conversation
	var spared := _player.dead or DialogueUI.open
	if not active and dist < aggro_range and not spared:
		active = true
		_state = "chase"
	if active and (spared or global_position.distance_to(home) > 55.0 and dist > 25.0):
		active = false
		_state = "return"
	if type == "boxer":
		if not active and _state != "return":
			_boxer_rest(delta)
			return
		if active and not _parts["arm1"].visible:
			_boxer_wake()
	if type == "hornet":
		_fly(delta, to_player, dist)
	elif type == "stamper":
		_stamper(delta, to_player, dist)
		return
	elif type == "jack":
		_jack(delta, to_player, dist)
		return
	elif type == "paperwing":
		_paperwing(delta, to_player, dist)
		return
	elif type == "trooper" or type == "aegis" or type == "bulwark":
		_trooper(delta, to_player, dist)
		if _stagger > 0.0:
			_humanoid.hurt()
		return
	elif (type == "rimeback" or type in HOUNDS) and _rimeback(delta, to_player, dist):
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
			if type == "scrapper" and dist > 1.3:
				_impulse += flat.normalized() * 5.0
	elif _state == "recover":
		if _state_t > (0.9 if (type == "bruiser" or type == "golem") else 0.6):
			_state = "chase"
	elif active:
		var reach := 1.9 if (type == "scrapper" or type in HOUNDS) else (2.6 if type in ["rimeback", "magmite", "boxer"] else 3.2)
		if type == "magmite" and dist > 6.0 and dist < 20.0 and _attack_cd <= 0.0:
			_attack_cd = randf_range(2.6, 3.4)
			_lob()
		if dist < reach and _attack_cd <= 0.0:
			_state = "windup"
			_state_t = 0.0
			_attack_cd = 1.6 if type in ["scrapper", "boxer"] else 2.6
			_telegraph()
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
	move = _round(move, delta)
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

## Up again on the far side of a crate, a wall or a shut door: the first clear bit of the same floor, two to eight metres on.
func _dig_under(way: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = cfg["radius"]
	room.shape = ball
	room.collision_mask = 1
	for k in range(4, 17):
		var at := global_position + way * k * 0.5
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at + Vector3.DOWN, 1))
		if hit.is_empty() or absf(hit.position.y - global_position.y) > 0.6:
			continue
		room.transform.origin = hit.position + Vector3.UP * (float(cfg["radius"]) + 0.25)
		if space.intersect_shape(room, 1).is_empty():
			FX.sparks(global_position + Vector3.UP * 0.2, Color(0.9, 0.74, 0.5), 8, 3.0)
			global_position = hit.position + Vector3.UP * 0.05
			return

## Looks where it is going, a few times a second, and bears off to whichever side is open when something is in the way. One that is
## walking on the spot all the same tries first one way and then the other.
func _round(move: Vector3, delta: float) -> Vector3:
	if move.length() < 0.1:
		_held_t = 0.0
		return move
	if _side_t > 0.0:
		_side_t -= delta
		return move.rotated(Vector3.UP, 1.4 * _side)
	var got := get_real_velocity()
	if Vector2(got.x, got.z).length() < move.length() * 0.2:
		_held_t += delta
	else:
		_held_t = maxf(0.0, _held_t - delta * 2.0)
	if _held_t > 0.45:
		_held_t = 0.0
		_side_t = 0.75
		_side = -_side
		RockSolids.let_out(self)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.2
		_turn = _open_way(move.normalized())
	return move.rotated(Vector3.UP, _turn) if _turn != 0.0 else move

func _open_way(way: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var eye := global_position + Vector3.UP * 0.7
	for a: float in [0.0, 0.6 * _side, -0.6 * _side, 1.2 * _side, -1.2 * _side, 1.9 * _side, -1.9 * _side]:
		var ray := PhysicsRayQueryParameters3D.create(eye, eye + way.rotated(Vector3.UP, a) * (float(cfg["radius"]) + 2.2), 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or (hit["normal"] as Vector3).y > 0.6:
			if a != 0.0:
				_side = signf(a)
			return a
	return 0.0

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
		# It hangs still and its eye fills with light before it fires; a good hit in that moment spoils the shot
		if _attack_cd <= 0.0 and dist < 28.0 and _stagger <= 0.0 and _burst == 0:
			_attack_cd = randf_range(2.0, 2.8)
			_burst = 1
			_burst_t = HORNET_AIM
			FX.flash((_eye if _eye else _parts["body"]).global_position, Color(1.0, 0.45, 0.2), 0.34, HORNET_AIM)
		elif _burst > 0:
			_burst_t -= delta
			if _burst_t <= 0.0:
				_burst = 0
				_shoot()
				_impulse -= flat.normalized() * 4.0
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
		_burst = 0
	elif _burst > 0:
		desired *= 0.2
	velocity = velocity.lerp(desired, clamp(delta * (3.0 if _burst == 0 else 7.0), 0.0, 1.0))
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
		if dist < (3.4 if type == "boxer" else 2.4):
			var fwd := Basis(Vector3.UP, _model.rotation.y) * Vector3(0, 0, 1)
			var to := (_player.global_position - global_position)
			to.y = 0
			if fwd.dot(to.normalized()) > 0.3:
				_player.take_damage(cfg["damage"] * (1.5 if elite else 1.0), global_position, "claw")
				if type == "boxer":
					_player.shove(to.normalized() * 9.0)
		Sfx.play_at("hammer", global_position, -4.0, 0.7)

## Stretches a boxer's spring while the glove on the end of it keeps its shape.
func _punch(side: int, reach: float) -> void:
	_parts["arm%d" % side].scale = Vector3(1, 1, reach)
	_parts["glove%d" % side].scale = Vector3(1, 1, 1.0 / reach)

## Fair warning: a glint in the eye, and for the heavies a circle on the ground where the blow will land.
func _telegraph() -> void:
	var red := Color(1.0, 0.3, 0.2)
	FX.flash(_eye.global_position if _eye else global_position + Vector3.UP * float(cfg["height"]), red, 0.5 if type != "scrapper" else 0.32, 0.18)
	if type == "bruiser" or type == "golem":
		Sfx.play_at("alarm", global_position, -6.0, 0.7)
		_circle = Danger.circle(get_parent(), global_position + Basis(Vector3.UP, _model.rotation.y) * Vector3(0, 0, 1.5) + Vector3.UP * 0.08, 5.0,
			Color(1.0, 0.26, 0.18), 0.75)
		_circle.create_tween().tween_callback(_circle.queue_free).set_delay(0.75)
	else:
		Sfx.play_at("ui", global_position, -14.0, 1.9)

func _menace(k: float) -> void:
	if k == _menace_k or _model == null:
		return
	_menace_k = k
	Surf.fx(_model, "highlight", k, Color(1.0, 0.3, 0.2))

func _animate(delta: float) -> void:
	var body: Node3D = _parts.get("body")
	if frozen_t <= 0.0:
		_menace(snappedf(clampf(_state_t / (0.75 if type in ["bruiser", "golem"] else 0.4), 0.0, 1.0) * 0.8,
			0.1) if _state == "windup" else (snappedf(clampf(1.0 - _burst_t / HORNET_AIM, 0.0, 1.0) * 0.8,
			0.1) if type == "hornet" and _burst > 0 else 0.0))
	var hv := Vector3(velocity.x, 0, velocity.z).length()
	if type == "hornet":
		for k in ["rotor-1", "rotor1"]:
			if _parts.has(k):
				_parts[k].rotation.y += 54.0 * delta
		body.position.y = 0.4 + sin(_anim * 3.0) * 0.08
		body.rotation.x = clamp(hv * 0.05, 0.0, 0.35)
		return
	_gait += delta * (4.0 + hv * 1.6)
	if type == "skittle":
		# It hops, and it wobbles, and it never quite falls over
		body.position.y = 0.12 + absf(sin(_gait)) * 0.22 * clampf(hv / 2.0, 0.0, 1.0)
		body.rotation.z = sin(_gait) * 0.2 * clampf(hv / 2.0, 0.15, 1.0)
		body.rotation.x = -0.4 * clampf(_state_t / 0.4, 0.0, 1.0) if _state == "windup" else (lerpf(0.7, 0.0,
			clampf(_state_t / 0.4, 0.0, 1.0)) if _state == "recover" else 0.0)
		return
	if type == "boxer":
		var bob := absf(sin(_gait * 1.5))
		body.position.y = 0.72 + bob * 0.1
		body.rotation.z = sin(_gait * 1.5) * 0.08 + (sin(_anim * 40.0) * 0.08 if _stagger > 0.0 else 0.0)
		_parts["head"].rotation.x = -0.32 - bob * 0.12
		_parts["leg1"].rotation.x = sin(_gait) * 0.7 * clampf(hv / 3.0, 0.0, 1.0)
		_parts["leg-1"].rotation.x = -_parts["leg1"].rotation.x
		var jab := 1.0 + sin(_gait * 1.5) * 0.12
		var other := 1.0 - sin(_gait * 1.5) * 0.12
		if _state == "windup":
			jab = 1.0 - 0.5 * clampf(_state_t / 0.4, 0.0, 1.0)
		elif _state == "recover":
			jab = lerpf(3.4, 1.0, clampf(_state_t / 0.35, 0.0, 1.0))
		var lead := 1 if _strafe_dir > 0.0 else -1
		_punch(lead, jab)
		_punch(-lead, other)
		return
	var step: float = sin(_gait) * clamp(hv / 3.0, 0.0, 1.0) * 0.6
	if (type == "rimeback" or type in HOUNDS) and _state == "charge":
		step = sin(_anim * 22.0) * 0.8
	if _parts.has("head") and type != "duneborer":
		_parts["head"].rotation.x = sin(_gait * 2.0) * 0.05 * clampf(hv, 0.0, 1.0) + sin(_anim * 1.7) * 0.04
		_parts["head"].rotation.y = sin(_anim * 0.8) * 0.12 * (1.0 - clampf(hv, 0.0, 1.0))
	if _parts.has("leg-1"):
		_parts["leg-1"].rotation.x = step
		_parts["leg1"].rotation.x = -step
	var base_y := 0.85 if type == "scrapper" else (1.15 if type == "rimeback" else (0.8 if (type == "magmite" or type in HOUNDS) else 1.6))
	if (type == "rimeback" or type in HOUNDS) and _state == "charge_windup":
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
		# Up quickly, then a held breath with a tremble in it
		var e := 1.0 - pow(1.0 - k, 3.0)
		var shiver := sin(_anim * 55.0) * 0.05 * smoothstep(0.5, 1.0, k)
		arm_l.rotation.x = -e * 2.3 + shiver
		arm_r.rotation.x = -e * 2.3 - shiver
		body.rotation.x = -e * 0.28
	elif _state == "recover":
		# Down in a blur, the whole body behind it, and slowly upright again
		var hit := clampf(_state_t / 0.07, 0.0, 1.0)
		var back := smoothstep(0.12, 0.55, _state_t)
		arm_l.rotation.x = lerpf(lerpf(-2.3, -0.5, hit), 0.0, back)
		arm_r.rotation.x = arm_l.rotation.x
		body.rotation.x = lerpf(lerpf(-0.28, 0.42, hit), 0.0, back)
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
	if not crit and kind != "" and Mastery.weapon_of(kind) != "" and randf() < 0.06 * Mastery.rank("eye"):
		crit = true
		amount *= 2.0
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
	Sfx.play_at("imp_beast" if beast else ("imp_stone" if type in ["golem", "magmite"] else "imp_robot"), global_position,
		-13.0 if kind == "pip" else -6.0 if kind in ["phaser", "frost", "pellet"] else -3.0)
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
		_model.rotation.x = (-0.24 if front else 0.24) / weight * (0.4 if kind in ["phaser", "frost", "pip"] else 1.0)
		_model.scale = Vector3(1.06, 0.94, 1.06) * base
		_flinch.tween_property(_model, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_flinch.tween_property(_model, "scale", Vector3.ONE * base, 0.14)
	if hp <= 0.0:
		_die()

## The body is handed to the level so that it can fall apart properly while the enemy itself is already gone.
## Three or more of them gone, and nobody left who is after him: the last goes down a little slowly, and what they dropped comes to him.
func _was_it_the_last() -> void:
	_down = _down + 1 if Game.clock - _down_at < 14.0 else 1
	_down_at = Game.clock
	if _down < 3 or _player == null or not is_inside_tree():
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != self and e.get("active") == true and (e as Node3D).global_position.distance_to(_player.global_position) < 45.0:
			return
	for b in get_tree().get_nodes_in_group("boss"):
		if b.get("active") == true:
			return
	_down = 0
	Feel.slowmo(0.3, 0.16, 0.4)
	Sfx.play("sparkle", -4.0, 0.8)
	FX.ring(global_position + Vector3.UP * 0.2, Color(1.0, 0.85, 0.45), 6.0, 0.7)
	Pickup.call_in(get_parent(), _player.global_position, 45.0)

func _play_death() -> void:
	var mid := global_position + Vector3.UP * float(cfg["height"]) * 0.5
	var level := get_parent()
	if frozen_t > 0.0 and _ice_shell.visible:
		FX.debris(mid, Color(0.7, 0.9, 1.0), 16, 8.0, 0.2)
		FX.flash(mid, Color(0.7, 0.93, 1.0), 1.2, 0.25)
		Sfx.play_at("crystal_break", mid, 0.0)
		return
	var trooper := type in ["trooper", "aegis", "bulwark"]
	Sfx.play_at("en_recall" if trooper else ("en_voice_" + type if type in ["rimeback", "duneborer", "duskhound", "magmite",
		"golem"] else "en_die_robot"), mid, 0.0)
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
	var blue := Color(0.4, 0.8, 1.0)
	if _last_kind == "hammer_heavy" and kind_of not in ["bruiser", "golem"]:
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
	elif kind_of in ["hornet", "paperwing"]:
		var ground := Terrain.height_at(at.origin.x + away.x * 3.0, at.origin.z + away.z * 3.0)
		var down := Vector3(at.origin.x + away.x * 3.0, maxf(ground, at.origin.y - 14.0) + 0.2, at.origin.z + away.z * 3.0)
		t.tween_property(m, "global_position", down, 0.65).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(m, "rotation", m.rotation + Vector3(1.2, 15.0, 2.0), 0.65)
		for k in 5:
			m.get_tree().create_timer(0.12 * k, false).timeout.connect(func():
				if is_instance_valid(m):
					FX.dust(m.global_position, 2, 0.7, Color(0.25, 0.25, 0.28, 0.7), 0.5))
		t.tween_callback(func():
			FX.explosion(m.global_position, 1.8)
			Wreck.burst(level, m, away, 5.0))
	elif kind_of in ["bruiser", "golem", "stamper"]:
		# Topples like a tree, thumps, then comes apart
		var axis := Vector3.UP.cross(away).normalized()
		var from_q := Quaternion(at.basis.orthonormalized())
		var sc := at.basis.get_scale()
		t.tween_method(func(k: float): m.global_basis = Basis(Quaternion(axis, k * 1.45) * from_q).scaled_local(sc), 0.0, 1.0,
			0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		t.tween_callback(func():
			FX.dust(at.origin + away * h * 0.6, 12, 1.2, Color(0.75, 0.7, 0.62, 0.6), 4.0)
			FX.shake_near(at.origin, 0.5)
			Sfx.play_at("land_hard", at.origin, 2.0))
		t.tween_interval(0.25)
		t.tween_callback(func():
			FX.explosion(at.origin + away * h * 0.5 + Vector3.UP * 0.6, 3.6)
			FX.debris(at.origin + away * h * 0.4 + Vector3.UP, Color(0.42, 0.36, 0.32) if kind_of == "golem" else Color(0.7, 0.28, 0.18), 12, 9.0, 0.3)
			Wreck.burst(level, m, away, 7.5))
	elif kind_of in ["scrapper", "boxer", "skittle", "jack", "goose"]:
		t.tween_property(m, "global_position", at.origin + away * 1.2 + Vector3.UP * 1.3, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(m, "rotation", m.rotation + Vector3(-0.8, 7.0, 0.5), 0.42)
		t.tween_property(m, "global_position", at.origin + away * 2.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(func():
			FX.explosion(m.global_position + Vector3.UP * 0.5, 1.8)
			FX.debris(m.global_position + Vector3.UP * 0.5, Color(0.95, 0.72, 0.15) if kind_of == "scrapper" else Color(0.8, 0.6, 0.38), 8, 7.0, 0.2)
			Wreck.burst(level, m, away, 6.0))
	else:
		# Beasts are never killed: beaten, they dive into the ground and away
		var dc: Color = {"rimeback": Color(0.9, 0.95, 1.0), "duneborer": Color(0.92, 0.75, 0.5), "duskhound": Color(0.7, 0.45, 1.0),
			"magmite": Color(1.0, 0.5, 0.15)}.get(kind_of, Color(0.8, 0.8, 0.8))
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
	if is_instance_valid(_circle):
		_circle.queue_free()
	_play_death()
	if type == "skittle":
		# Strike!
		for e in get_tree().get_nodes_in_group("enemy"):
			if e != self and e.type == "skittle" and is_instance_valid(e) and e.global_position.distance_to(global_position) < 3.4:
				var push: Vector3 = (e.global_position - global_position).normalized()
				e._impulse = push * 11.0
				e.take_damage.call_deferred(max_hp * 0.55, global_position, _last_kind)
	Rogues.beat(type)
	Game.add_xp(cfg["xp"] * (2 if elite else 1))
	Mastery.gain(_last_kind, cfg["xp"] * (2 if elite else 1) * 0.5)
	if _last_kind.begins_with("pip"):
		get_tree().call_group("pip", "scored")
	if Mastery.rank("overkill") > 0 and _last_kind != "":
		var mid := global_position + Vector3.UP
		FX.explosion(mid, 3.5, Color(1.0, 0.6, 0.25))
		for e in get_tree().get_nodes_in_group("enemy"):
			if e != self and is_instance_valid(e) and e.global_position.distance_to(global_position) < 4.5:
				e.take_damage.call_deferred(max_hp * 0.3, mid, "")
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
		Pickup.drop(parent, origin, "thorns", 3)
	get_tree().call_group("hud", "on_kill", elite)
	_was_it_the_last()
	defeated.emit(self)
	queue_free()
