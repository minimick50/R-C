class_name LastCalm
extends Node
## Where Jax wakes up after a defeat. The story has its checkpoints, but he may have gone a long way from the last one, and walking back is no fun: so
## the places where he last stood in peace are remembered, and if one of them is nearer than the checkpoint he wakes there. Fights with a boss keep
## the place that was chosen for them.

const EVERY := 0.7
const KEEP := 14
const APART := 6.0
const QUIET := 26.0             # no robot that is awake may be nearer than this, and none at all nearer than SHY
const SHY := 15.0

var w: EpisodeWorld
var _spots: Array = []          # [place, the way he faced], newest last
var _t := 0.0

static func add_to(scene: Node) -> void:
	if scene is EpisodeWorld and scene.player != null and not scene.has_node("LastCalm"):
		var c := LastCalm.new()
		c.name = "LastCalm"
		c.w = scene
		scene.add_child(c)

func _ready() -> void:
	w.player.died.connect(_on_died)

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = EVERY
	var p := w.player
	if p.dead or Indoors.outside != Vector3.INF or w._busy() or not p.controls_enabled or not p.is_on_floor() or p.swimming:
		return
	var at := p.global_position
	if not _spots.is_empty() and at.distance_to(_spots[-1][0]) < APART:
		return
	if _peace(at) and _firm(p):
		_spots.append([at, p._facing])
		if _spots.size() > KEEP:
			_spots.pop_front()

## No robot about, and not inside a place that sets something off.
func _peace(at: Vector3) -> bool:
	for e in get_tree().get_nodes_in_group("enemy"):
		var foe := e as Enemy
		if foe == null or foe._dead:
			continue
		var d := foe.global_position.distance_to(at)
		if d < SHY or (foe.active and d < QUIET):
			return false
	for t in w.triggers:
		var c: Vector3 = t[0]
		if Vector2(at.x - c.x, at.z - c.z).length() < float(t[1]) + 3.0:
			return false
	return not _boss()

func _boss() -> bool:
	for b in get_tree().get_nodes_in_group("boss"):
		if b.get("active"):
			return true
	return false

## Solid ground that stays where it is, with more of it all round.
func _firm(p: Player) -> bool:
	var space := p.get_world_3d().direct_space_state
	for o in [Vector3.ZERO, Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
		var from: Vector3 = p.global_position + o + Vector3.UP * 1.2
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.4, 1))
		if hit.is_empty() or not hit["collider"] is StaticBody3D or hit["collider"] is AnimatableBody3D:
			return false
	return true

func _on_died() -> void:
	if Indoors.outside != Vector3.INF or _boss():
		return
	var here := w.player.global_position
	var best: Array = []
	var near := w.checkpoint.distance_to(here)
	for s in _spots:
		var d: float = (s[0] as Vector3).distance_to(here)
		if d < near and d > 12.0 and _peace(s[0]):
			near = d
			best = s
	if best.is_empty():
		return
	var kept := [w.checkpoint, w.checkpoint_yaw]
	w.checkpoint = best[0] + Vector3.UP * 0.3
	w.checkpoint_yaw = best[1]
	while is_inside_tree() and w.player.dead:
		await get_tree().process_frame
	# The story's own place stays the one that is saved
	if is_inside_tree() and w.checkpoint == best[0] + Vector3.UP * 0.3:
		w.checkpoint = kept[0]
		w.checkpoint_yaw = kept[1]
