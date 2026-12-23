class_name PostHammer
extends Node3D
## A postmarking hammer: up, a shiver, down, and up again. Whoever is under it gets stamped. Its feet are where it lands.

const UP := 4.3
const HALF := 1.5

var period := 2.8
var phase := 0.0
var damage := 16.0
var _t := 0.0
var _head: Node3D
var _block: CollisionShape3D
var _shade: MeshInstance3D
var _player: Player
var _down := false

static func make(parent: Node3D, pos: Vector3, p_period: float, p_phase: float, palette := {}) -> PostHammer:
	var h := PostHammer.new()
	h.period = p_period
	h.phase = p_phase
	h.position = pos
	parent.add_child(h)
	h._head = Models.place(h, "undermail/stamper", Vector3.UP * UP, 0.0, 1.0, palette)
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	h.add_child(body)
	h._block = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(HALF * 2.0, 2.2, HALF * 2.0)
	h._block.shape = b
	h._block.position.y = 1.1
	h._block.disabled = true
	body.add_child(h._block)
	h._shade = Build.box(h, Vector3(3.0, 0.02, 3.0), Build.glow(Color(1.0, 0.25, 0.12, 0.35), 1.1), Vector3(0, 0.03, 0))
	h._shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return h

## How long until it next comes down (for anybody counting).
func until_down() -> float:
	return fposmod(-fposmod(_t + phase * period, period), period)

func _physics_process(delta: float) -> void:
	_t += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	# 0: it lands. Then it rests, climbs, waits at the top, shivers and falls.
	var t := fposmod(_t + phase * period, period)
	var rest := 0.32
	var climb := 0.7
	var y := UP
	if t < rest:
		y = 0.0
	elif t < rest + climb:
		y = UP * smoothstep(0.0, 1.0, (t - rest) / climb)
	elif t > period - 0.13:
		y = UP * (1.0 - pow((t - period + 0.13) / 0.13, 2.0))
	var shiver := t > period - 0.6 and t <= period - 0.13
	_head.position = Vector3(randf_range(-0.04, 0.04) if shiver else 0.0, y + (0.12 if shiver else 0.0), 0)
	_shade.visible = t > period - 0.75
	if t < rest and not _down:
		_down = true
		_land()
	elif t >= rest:
		_down = false
	var under := _under()
	_block.disabled = not (t < rest + 0.25 and not under)

func _under() -> bool:
	var p := to_local(_player.global_position)
	return absf(p.x) < HALF + 0.3 and absf(p.z) < HALF + 0.3 and p.y > -0.6 and p.y < 2.0

func _land() -> void:
	var d := _player.global_position.distance_to(global_position)
	if d < 26.0:
		Sfx.play_at("slam_heavy", global_position, -5.0, randf_range(0.85, 0.95))
		FX.dust(global_position + Vector3.UP * 0.1, 6, 0.6, Color(0.85, 0.82, 0.75, 0.45), 3.0)
		FX.shake_near(global_position, 0.14)
	if _under():
		var p := to_local(_player.global_position)
		var away := to_global(Vector3(0, 0, -signf(p.z) if absf(p.z) > 0.05 else 1.0) * 0.6)
		_player.take_damage(damage, away)
		_player.shove(global_basis * Vector3(0, 5.0, (1.0 if p.z > 0.0 else -1.0) * 9.0))
