class_name TalkCam
extends Camera3D
## The camera of a conversation: over the shoulder of whoever is listening, on to the face of whoever speaks, always from the same side of the two. It
## glides in from behind Jax and back again, and leaves the view alone where a wall or a third person would be in it.

const LENS := 34.0
const REACH := 5.5              # further apart than this they are calling to one another, not talking
var him: Player
var other: Humanoid
var _side := 0.0                # -1 or 1 once it has been chosen
var _from := Transform3D()
var _from_lens := 60.0
var _to := Transform3D()
var _k := 0.0                   # how far it has glided
var _on: Node3D
var _leaving := false
var _round: Array = []          # what stands about here without being solid, bushes and the like: [Transform3D into its own space, TriangleMesh]

static func begin(player: Player, with: Humanoid) -> TalkCam:
	var c := TalkCam.new()
	c.him = player
	c.other = with
	player.get_parent().add_child(c)
	c._look_round()
	return c

## Somebody has begun to speak: `who` is a Humanoid, or Pip, or nobody who can be seen.
func turn(who: Node3D) -> void:
	if not (is_instance_valid(other) and other.is_visible_in_tree()) or flat(other.face_at() - him.model.face_at()).length() > REACH:
		leave()
		return
	if who != him.model and who != other and not (who is Pip):
		who = _on if _on else other
	if who == _on and not _leaving:
		return
	var shot := _shot(who)
	if shot.is_empty():
		if not current:
			leave()
		return
	_leaving = false
	_on = who
	_to = shot[0]
	if current:
		_from = _to
		_k = 1.0
		global_transform = _to
	elif get_viewport().get_camera_3d() == him.camera:
		_from = him.camera.global_transform
		_from_lens = him.camera.fov
		_k = 0.0
		global_transform = _from
		fov = _from_lens
		make_current()
		him.put_weapon_away(true)

func leave() -> void:
	if not current:
		queue_free()
	elif not _leaving:
		_leaving = true
		_from = global_transform
		_from_lens = fov
		_k = 0.0

func _exit_tree() -> void:
	if is_instance_valid(him) and him.put_away:
		him.put_weapon_away(false)

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

func _process(delta: float) -> void:
	if not current or not is_instance_valid(him):
		queue_free()              # something else is being shown
		return
	if _leaving:
		_k = minf(1.0, _k + delta / 0.45)
		var e := smoothstep(0.0, 1.0, _k)
		global_transform = _from.interpolate_with(him.camera.global_transform, e)
		fov = lerpf(_from_lens, him.camera.fov, e)
		if _k >= 1.0:
			him.camera.make_current()
			queue_free()
		return
	# Jax turns to them as they do to him
	if is_instance_valid(other) and flat(him.velocity).length() < 0.5:
		var there := other.global_position - him.global_position
		him._facing = rotate_toward(him._facing, atan2(there.x, there.z), delta * 4.0)
	if _k < 1.0:
		_k = minf(1.0, _k + delta / 0.7)
		var e := smoothstep(0.0, 1.0, _k)
		global_transform = _from.interpolate_with(_to, e)
		fov = lerpf(_from_lens, LENS, e)
	else:
		fov = LENS
		global_position += -global_basis.z * delta * 0.02        # a slow push in, so that it is never quite still

## Where to stand to see `who` speak, or nothing if there is nowhere to. [Transform3D]
func _shot(who: Node3D) -> Array:
	var sides := [_side] if _side != 0.0 else [1.0, -1.0]
	for kind: Callable in [_over, _alone] if who is Humanoid else [_alone]:
		for s: float in sides:
			for tight in [0.0, 0.5, 1.0]:
				var t: Transform3D = kind.call(who, s, tight)
				if _clear(t.origin, who):
					_side = s
					return [t]
	for s: float in sides:
		for tight in [0.0, 1.0]:
			var t := _both(s, tight)
			if _clear(t.origin, other) and _clear(t.origin, him.model):
				_side = s
				return [t]
	return []

## Over the shoulder of the one who listens.
func _over(who: Humanoid, s: float, tight: float) -> Transform3D:
	var ear: Humanoid = him.model if who == other else other
	var a := who.face_at()
	var b := ear.face_at()
	var back := flat(b - a).normalized()
	var aside := back.cross(Vector3.UP) * (s if who == other else -s)
	var wide: float = 0.86 + 0.24 * float(ear.look.get("frame", "") == "big")
	var at := b + back * lerpf(1.55, 0.4, tight) + aside * lerpf(wide, wide - 0.12, tight)
	at.y = lerpf(b.y, a.y, 0.35) + 0.16
	return Transform3D(Basis(), at).looking_at(a - Vector3.UP * 0.2 - aside * 0.3)

## Only the one who speaks, from between the two; Pip too, who is lower down.
func _alone(who: Node3D, s: float, tight: float) -> Transform3D:
	var a := _face(who)
	var b := (him.model.face_at() + other.face_at()) * 0.5 if who is Pip else him.model.face_at() if who == other else other.face_at()
	var away := flat(b - a).normalized().rotated(Vector3.UP, 0.3 * (s if who != him.model else -s))
	var at := a + away * lerpf(2.1, 1.4, tight) + Vector3.UP * (0.45 if who is Pip else 0.1)
	return Transform3D(Basis(), at).looking_at(a - Vector3.UP * (0.12 if who is Pip else 0.22))

func _face(who: Node3D) -> Vector3:
	return who.call("face_at")

## Both of them from the side.
func _both(s: float, tight: float) -> Transform3D:
	var a := him.model.face_at()
	var b := other.face_at()
	var mid := (a + b) * 0.5
	var along := flat(b - a)
	var aside := along.normalized().cross(Vector3.UP) * -s
	var at := mid + aside * (along.length() * lerpf(0.9, 0.7, tight) + lerpf(2.3, 1.8, tight)) + Vector3.UP * 0.1
	return Transform3D(Basis(), at).looking_at(mid - Vector3.UP * 0.42)

## Finds the things that can be seen and not bumped into. What is lower than a knee, or as big as a house, does not count.
func _look_round() -> void:
	var mid := (him.global_position + other.global_position) * 0.5
	for id in RenderingServer.instances_cull_aabb(AABB(mid - Vector3(6, 2, 6), Vector3(12, 6, 12)), get_world_3d().scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g == null or not g.is_visible_in_tree():
			continue
		if g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D or mm.mesh.get_aabb().size.y < 0.25:
				continue
			var tris: TriangleMesh = null
			for i in mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count:
				var t := g.global_transform * mm.get_instance_transform(i)
				var box := t * mm.mesh.get_aabb()
				if box.size.y > 0.6 and box.size.y < 7.0 and flat(box.get_center() - mid).length() < 7.0:
					if tris == null:
						tris = mm.mesh.generate_triangle_mesh()
					_round.append([t.affine_inverse(), tris])
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh and (g as MeshInstance3D).skin == null and not _is_somebody(g):
			var box := g.global_transform * g.get_aabb()
			if box.size.y > 0.6 and box.size.length() < 7.0:
				_round.append([g.global_transform.affine_inverse(), (g as MeshInstance3D).mesh.generate_triangle_mesh()])

func _is_somebody(n: Node) -> bool:
	while n and n != him.get_parent():
		if n is Humanoid or n is Pip or n is Player:
			return true
		n = n.get_parent()
	return false

## Nothing between the camera and a face, solid or only seen, and nobody else standing in the way.
func _clear(at: Vector3, who: Node3D) -> bool:
	var face := _face(who)
	var space := him.get_world_3d().direct_space_state
	var ball := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.22
	ball.shape = s
	ball.transform.origin = at
	ball.collision_mask = 1
	if not space.intersect_shape(ball, 1).is_empty():
		return false
	var across := flat(face - at).normalized().cross(Vector3.UP) * 0.24
	for shift in [Vector3.ZERO, Vector3.DOWN * 0.3, across, -across]:
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(face + shift, at, 1)).is_empty():
			return false
		for thing in _round:
			var into: Transform3D = thing[0]
			if not (thing[1] as TriangleMesh).intersect_segment(into * at, into * (face + shift)).is_empty():
				return false
	if who is Pip:
		for m: Humanoid in [him.model, other]:
			if Geometry3D.get_closest_point_to_segment(m.face_at(), at, face).distance_to(m.face_at()) < 0.6:
				return false
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var p := e.global_position + Vector3.UP
		if Geometry3D.get_closest_point_to_segment(p, at, face).distance_to(p) < 1.3:
			return false
	for n: Node3D in get_tree().get_nodes_in_group("npc"):
		var m := n.get("model") as Humanoid
		if m == null or m == who or m == other or not m.is_visible_in_tree():
			continue
		var p := m.face_at()
		if Geometry3D.get_closest_point_to_segment(p, at, face).distance_to(p) < 0.55:
			return false
	return true
