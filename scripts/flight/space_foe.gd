class_name SpaceFoe
extends Node3D
## One enemy pilot. It makes attack runs, breaks off before it rams you, jinks when you are on its tail, keeps clear of rocks
## and of its friends, and each kind has its own habits (see KINDS). Movement is plain steering: no physics bodies.

const KINDS := {
	"dart": {"model": "dart", "hp": 112.0, "speed": 78.0, "turn": 1.5, "size": 7.3, "scale": 2.44, "range": 380.0, "dmg": 7.0, "burst": 4,
	"rest": 2.4, "credits": 14, "label": "DART"},
	"lancer": {"model": "lancer", "hp": 260.0, "speed": 52.0, "turn": 0.8, "size": 9.6, "scale": 2.65, "range": 620.0, "dmg": 24.0,
	"burst": 1, "rest": 4.2, "credits": 32, "label": "PIKE"},
	"wasp": {"model": "wasp", "hp": 34.0, "speed": 88.0, "turn": 2.1, "size": 5.4, "scale": 3.44, "range": 260.0, "dmg": 4.0, "burst": 2,
	"rest": 1.9, "credits": 5, "label": "WASP"},
	"skiff": {"model": "skiff", "hp": 135.0, "speed": 92.0, "turn": 1.7, "size": 8.0, "scale": 2.54, "range": 200.0, "dmg": 13.0,
	"burst": 1, "rest": 3.0, "credits": 20, "label": "SKIFF"},
	"sentinel": {"model": "sentinel", "hp": 330.0, "speed": 30.0, "turn": 0.9, "size": 9.8, "scale": 3.00, "range": 420.0, "dmg": 5.5,
	"burst": 3, "rest": 3.4, "credits": 40, "label": "SENTINEL"},
	"runner": {"model": "skiff", "hp": 600.0, "speed": 96.0, "turn": 2.6, "size": 7.4, "scale": 2.0, "range": 0.0, "dmg": 0.0,
	"burst": 0, "rest": 9.0, "credits": 160, "label": "THIEF"},
	"ace": {"model": "ace", "hp": 900.0, "speed": 96.0, "turn": 1.75, "size": 8.5, "scale": 2.52, "range": 460.0, "dmg": 9.0, "burst": 6,
	"rest": 1.9, "credits": 150, "label": "ACE"},
}

const RUSH := 0.85

var space: SpaceFlight
var kind := "dart"
var cfg: Dictionary
var title := ""
var hp := 60.0
var max_hp := 60.0
var vel := Vector3.ZERO
var dead := false
var prey: Node3D              # what it is hunting: null means the player
var guard_at := Vector3.INF   # stays near this place until disturbed
var awake := true
var phase := 1
var track := PackedVector3Array()    # a thief's way out, round and round
var _along := 0.0
var _pace := 96.0
var trail := PackedVector3Array()    # where it has been, for its exhaust

var _state := "attack"
var _state_t := 0.0
var _break := Vector3.ZERO
var _fire_t := 0.0
var _shots := 0
var _charge := 0.0
var _seed := randf() * 100.0
var _roll := 0.0
var _spin := 0.0
var _coming := 0.0            # seconds left of the rush in from wherever it was
var _hit_t := 0.0
var _model: Node3D
var _blades: Node3D
var _beam: MeshInstance3D
var open := 0.0               # sentinel: how far its blades have folded back

static func make(p_space: SpaceFlight, p_kind: String, at: Vector3) -> SpaceFoe:
	var f := SpaceFoe.new()
	f.space = p_space
	f.kind = p_kind
	f.cfg = KINDS[p_kind]
	f.max_hp = float(f.cfg["hp"]) * p_space.toughness
	f.hp = f.max_hp
	f._fire_t = randf_range(1.2, 3.0)
	p_space.add_child(f)
	f.global_position = at
	f._build()
	return f

func _build() -> void:
	var paint: Dictionary = space.livery(kind)
	_model = Models.place(self, "space/" + cfg["model"], Vector3.ZERO, 180.0, cfg["scale"], paint, {"dress": 0.0})
	_blades = _model.find_child("blades", true, false) as Node3D
	if kind == "lancer":
		_beam = Build.cyl(self, 0.18, 1.0, Build.glow(Color(1.0, 0.25, 0.2, 0.5), 2.5))
		_beam.top_level = true
		_beam.visible = false
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look_at(space.ship_pos(), Vector3.UP)
	vel = -basis.z * float(cfg["speed"])

## Comes tearing in out of the dark and brakes hard to fighting speed.
func arrive(wait: float) -> void:
	_coming = RUSH + wait
	global_position -= forward() * (RUSH * 1500.0 / 3.0)
	_fire_t += 0.8

func forward() -> Vector3:
	return -global_basis.z

func size() -> float:
	return cfg["size"]

func target_pos() -> Vector3:
	return prey.global_position if prey != null and is_instance_valid(prey) else space.ship_pos()

func target_vel() -> Vector3:
	return prey.get("vel") if prey != null and is_instance_valid(prey) else space.vel

func tick(delta: float) -> void:
	_state_t += delta
	_fire_t -= delta
	_hit_t = maxf(0.0, _hit_t - delta)
	if _coming > 0.0:
		_coming -= delta
		if _coming < RUSH:
			var k := maxf(_coming, 0.0) / RUSH
			global_position += forward() * (float(cfg["speed"]) + 1500.0 * k * k) * delta
			if _coming <= 0.0:
				space.fx.puff(global_position, vel, 0.3, 34.0, Color(1.0, 0.6, 0.4, 0.9))
				space.fx.ring(global_position, forward(), 0.45, 50.0, Color(1.0, 0.6, 0.4, 0.8))
		return
	var at := global_position
	var to := target_pos() - at
	var dist := maxf(to.length(), 0.01)
	if kind == "runner":
		_flee(delta, dist)
		return
	if not awake:
		if at.distance_to(space.ship_pos()) < 300.0:
			awake = true
		else:
			_drift(delta)
			return
	var want := to / dist
	var speed: float = cfg["speed"]
	var turn: float = cfg["turn"]
	match kind:
		"sentinel":
			want = _sentinel(delta, to, dist)
			speed = 0.0 if dist < 170.0 else cfg["speed"]
		"lancer":
			want = _lancer(delta, to, dist)
			speed = 14.0 if _charge > 0.0 else cfg["speed"]
		_:
			want = _hunter(delta, to, dist)
			if kind == "ace":
				speed *= 1.0 + 0.12 * (phase - 1)
	# Being chased: weave, harder the closer the crosshair gets
	if prey == null and kind != "sentinel" and _charge <= 0.0:
		var aim := space.aim_dir()
		var off := (at - space.ship_pos()).normalized()
		if aim.dot(off) > 0.985 and forward().dot(aim) > 0.1 and dist < 420.0:
			var side := aim.cross(Vector3.UP).normalized()
			want = (want + side * sin((_seed + space.clock) * 2.6) * 1.1 + Vector3.UP * cos((_seed + space.clock) * 1.9) * 0.8).normalized()
	want = (want + _keep_clear(at)).normalized()
	_steer(want, turn, delta)
	vel = vel.lerp(forward() * speed, clampf(delta * 1.8, 0.0, 1.0))
	global_position += vel * delta

func _drift(delta: float) -> void:
	if guard_at == Vector3.INF:
		return
	var a := space.clock * 0.35 + _seed
	var want := guard_at + Vector3(cos(a), sin(a * 0.7) * 0.4, sin(a)) * 46.0
	_steer((want - global_position).normalized(), 1.0, delta)
	vel = forward() * 18.0
	global_position += vel * delta

func _steer(want: Vector3, turn: float, delta: float) -> void:
	var fwd := forward()
	var ang := fwd.angle_to(want)
	if ang < 0.001:
		return
	var axis := fwd.cross(want)
	if axis.length() < 0.001:
		axis = global_basis.y
	axis = axis.normalized()
	var step := minf(ang, turn * delta)
	var next := fwd.rotated(axis, step).normalized()
	_roll = lerpf(_roll, clampf(-axis.dot(Vector3.UP) * minf(ang, 0.7) * 1.7, -1.3, 1.3), clampf(delta * 3.0, 0.0, 1.0))
	var up := Vector3.UP if absf(next.y) < 0.97 else global_basis.y
	global_basis = Basis.looking_at(next, up).rotated(next, -_roll + _spin)
	_spin = move_toward(_spin, 0.0, delta * 9.0)

## Room round rocks, wrecks and friends.
func _keep_clear(at: Vector3) -> Vector3:
	var push := Vector3.ZERO
	var r := space.rock_near(at + vel * 0.7, 26.0)
	if r >= 0:
		var away: Vector3 = at + vel * 0.7 - space.rock_pos[r]
		push += away.normalized() * 1.9
	for f in space.foes:
		if f != self and not f.dead:
			var d: Vector3 = at - f.global_position
			var l := d.length()
			if l < 26.0 and l > 0.1:
				push += d / l * (1.0 - l / 26.0) * 1.3
	for h in space.hulks:
		var d2: Vector3 = at - h.global_position
		if d2.length() < h.reach + 40.0:
			push += (d2.normalized() + Vector3.UP * 0.6) * 1.2
	return push

## Along the track, never quite out of reach and never quite caught: it slows for a pilot who has lost it and bolts from one who has not.
func _flee(delta: float, dist: float) -> void:
	var want := lerpf(146.0, 62.0, smoothstep(70.0, 330.0, dist))
	_pace = move_toward(_pace, want, delta * 60.0)
	_along = fmod(_along + _pace * delta / 6.0, float(track.size() - 2))
	var i := int(_along)
	var next := track[i].lerp(track[i + 1], _along - i)
	var ahead := track[mini(i + 5, track.size() - 1)]
	var was := global_position
	global_position = next
	vel = vel.lerp((next - was) / maxf(delta, 0.001), clampf(delta * 8.0, 0.0, 1.0)).limit_length(200.0)
	if ahead.distance_to(next) > 1.0:
		_steer((ahead - next).normalized(), 5.0, delta)
	if _fire_t <= 0.0 and dist < 260.0 and forward().dot((space.ship_pos() - next).normalized()) < -0.4:
		_fire_t = randf_range(3.2, 5.0)
		space.drop_mine(next - forward() * 14.0)

func _hunter(_delta: float, to: Vector3, dist: float) -> Vector3:
	var lead := (target_pos() + target_vel() * (dist / 210.0) - global_position).normalized()
	if _state == "break":
		if _state_t > 2.6:
			_state = "attack"
			_state_t = 0.0
		return _break
	if dist < (75.0 if kind != "wasp" else 40.0) or _state_t > 9.0:
		_state = "break"
		_state_t = 0.0
		var side := to.normalized().cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
		_break = (side * randf_range(0.6, 1.2) + Vector3.UP * randf_range(-0.7, 0.9) - to.normalized() * randf_range(-0.3, 0.7)).normalized()
		return _break
	if kind == "skiff":
		if dist < float(cfg["range"]) and _fire_t <= 0.0 and forward().dot(to.normalized()) > 0.6:
			_fire_t = cfg["rest"]
			space.arc_strike(self, float(cfg["dmg"]))
		return lead
	if dist < float(cfg["range"]) and forward().dot(lead) > 0.985:
		if _fire_t <= 0.0:
			_shots += 1
			_fire_t = 0.13
			if _shots >= int(cfg["burst"]) + (2 * (phase - 1) if kind == "ace" else 0):
				_shots = 0
				_fire_t = float(cfg["rest"]) * randf_range(0.8, 1.3) / (1.0 + 0.25 * (phase - 1))
			space.foe_shot(self, lead, float(cfg["dmg"]), 210.0)
	if kind == "ace" and phase >= 2 and _fire_t > 0.9 and fmod(space.clock + _seed, 6.5) < 0.03:
		space.foe_missile(self)
	return lead

func _lancer(delta: float, to: Vector3, dist: float) -> Vector3:
	var lead := (target_pos() + target_vel() * (dist / 420.0) - global_position).normalized()
	if _charge > 0.0:
		_charge -= delta
		_beam.visible = true
		var a := global_position + forward() * 6.0
		var b := a + forward() * minf(dist, 600.0)
		_beam.global_position = (a + b) * 0.5
		_beam.look_at(b, Vector3.UP if absf(forward().y) < 0.95 else Vector3.RIGHT)
		_beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		_beam.scale = Vector3(1.0 + (1.2 - _charge) * 2.0, a.distance_to(b), 1.0 + (1.2 - _charge) * 2.0)
		if _charge <= 0.0:
			_beam.visible = false
			space.foe_shot(self, forward(), float(cfg["dmg"]), 420.0, true)
			_fire_t = float(cfg["rest"]) * randf_range(0.8, 1.2)
		return lead
	if dist < float(cfg["range"]) and forward().dot(lead) > 0.99 and _fire_t <= 0.0:
		_charge = 1.2
		Sfx.play_at("power_charge", global_position, 2.0, 1.3)
	if dist < 170.0:
		return (to.normalized().cross(Vector3.UP) * (1.0 if _seed > 50.0 else -1.0) - to.normalized() * 0.6).normalized()
	return lead

func _sentinel(delta: float, to: Vector3, dist: float) -> Vector3:
	# Blades out, it is armoured. To shoot, it has to fold them back.
	if _blades:
		_blades.rotation.z += delta * (0.7 + open * 5.0)
		_blades.scale = Vector3.ONE * (1.0 - open * 0.3)
	var firing := _fire_t < 1.0 and dist < float(cfg["range"])
	open = move_toward(open, 1.0 if firing else 0.0, delta * 1.6)
	if firing and _fire_t <= 0.0:
		_shots += 1
		_fire_t = 0.32
		for k in 5:
			var a := k * TAU / 5.0 + _shots * 0.4
			space.foe_shot(self, (to.normalized() + (global_basis.x * cos(a) + global_basis.y * sin(a)) * 0.075).normalized(), float(cfg["dmg"]), 130.0)
		if _shots >= int(cfg["burst"]):
			_shots = 0
			_fire_t = cfg["rest"]
	return to.normalized()

func hurt(amount: float) -> void:
	if dead:
		return
	awake = true
	if kind == "sentinel" and open < 0.4:
		amount *= 0.22
		Sfx.play_at("imp_armour_ping", global_position, 0.0)
	hp -= amount
	if _hit_t <= 0.0:
		_hit_t = 0.07
		Surf.fx(_model, "flash", 0.5)
		get_tree().create_timer(0.06, false).timeout.connect(func():
			if is_instance_valid(_model):
				Surf.fx(_model, "flash", 0.0))
	if kind in ["ace", "runner"]:
		var want := 1 if hp > max_hp * 0.66 else (2 if hp > max_hp * 0.33 else 3)
		if want > phase:
			phase = want
			_spin = TAU * 2.0
			if kind == "ace":
				space.ace_phase(self)
			else:
				space.shed(self)
	if hp <= 0.0:
		dead = true
		space.foe_down(self)

## The ace throws off missiles with a roll now and then.
func dodge() -> bool:
	if kind == "ace" and randf() < 0.45:
		_spin = TAU
		return true
	return false
