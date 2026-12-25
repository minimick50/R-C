class_name Crowd
extends Node3D
## People by the dozen, for stands and terraces: a few of the locals, dressed as they are in the streets, caught with their arms up and
## with their arms down, and set out over and over. They are drawn in batches and never move a finger; what moves is which of the two
## they are showing, a few of them at a time.

const LOOKS := 9
const FINE := 0.045              # how much of each figure is kept: they are looked at from a dozen metres, not from two

var spots: Array = []
var reach := 120.0
var _pairs: Array = []           # [arms down, arms up, when it changes next]
var _t := 0.0

## `spots`: where each stands and which way they face, in the parent's own terms.
static func fill(parent: Node3D, p_spots: Array, p_reach := 120.0) -> Crowd:
	var c := Crowd.new()
	c.name = "Crowd"
	c.spots = p_spots
	c.reach = p_reach
	parent.add_child(c)
	return c

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless" or spots.is_empty():
		return
	for i in LOOKS:
		await _one_look(i)
		if not is_inside_tree():
			return
	set_process(true)

func _one_look(i: int) -> void:
	var h := Humanoid.new()
	h.plants = false
	add_child(h)
	h.position = Vector3(0, -400, 0)
	h.set_process(false)
	h.build(Cast.local(i * 3 + 1, Color.from_hsv(fmod(i * 0.381, 1.0), 0.5 + 0.06 * (i % 4), 0.62 + 0.05 * (i % 5)), i % 5 == 4))
	var parts: Array[MeshInstance3D] = []
	for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		if m.skin and not String(m.name) in ["OneShadow", "FarFigure"] and not String(m.name).ends_with("_lash") \
				and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			parts.append(m)
	var held := []
	for up in 2:
		if up == 1:
			h.cheer()
		for k in 8 + i % 3:
			h._rig._update_pose(0.05, h)
		h._rig.skel.force_update_all_bone_transforms()
		var mesh: ArrayMesh = await OneShadow.still(parts, FINE)
		if not is_inside_tree() or not is_instance_valid(h):
			return
		held.append(mesh)
	var inside: Transform3D = global_transform.affine_inverse() * (parts[0].get_parent() as Node3D).global_transform
	inside.origin -= h.position
	h.queue_free()
	var pair := []
	for mesh: ArrayMesh in held:
		if mesh == null:
			return
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var mine := range(i, spots.size(), LOOKS)
		mm.instance_count = mine.size()
		for k in mine.size():
			var t: Transform3D = spots[mine[k]]
			mm.set_instance_transform(k, Transform3D(t.basis * Basis.from_scale(Vector3.ONE * (0.94 + 0.04 * (k % 4))), t.origin) * inside)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = OneShadow.plain()
		mi.visibility_range_end = reach
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = pair.is_empty()
		add_child(mi)
		pair.append(mi)
	_pairs.append([pair[0], pair[1], randf_range(0.2, 1.5)])

func _process(delta: float) -> void:
	_t += delta
	for p in _pairs:
		p[0].position.y = absf(sin(_t * 5.0 + p[2] * 9.0)) * 0.05
		p[1].position.y = absf(sin(_t * 9.0 + p[2] * 9.0)) * 0.12
		p[2] -= delta
		if p[2] <= 0.0:
			var up: bool = p[0].visible
			p[2] = randf_range(0.5, 1.1) if up else randf_range(1.0, 3.2)
			p[0].visible = not up
			p[1].visible = up
