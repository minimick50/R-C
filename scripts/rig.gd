extends Node3D
## A sculpted figure that bends. joint("arm_l") is a Node3D you can turn or hang
## things on; every frame the skeleton copies the joints, so elbows, knees and
## coat tails flex smoothly while the rest of the code just turns nodes.

const Toon = preload("res://scripts/toon.gd")

var skel: Skeleton3D
var mesh: MeshInstance3D
var mat: ShaderMaterial
var joints := {}
var _nodes: Array[Node3D] = []

static var _scenes := {}


static func make(parent: Node3D, model_name: String, colors: Array, face := {}) -> Node3D:
	if not _scenes.has(model_name):
		_scenes[model_name] = load("res://models/%s.glb" % model_name)
	var r := new()
	var inst: Node = _scenes[model_name].instantiate()
	r.add_child(inst)
	var stack: Array = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			r.skel = n
		elif n is MeshInstance3D:
			r.mesh = n
		stack.append_array(n.get_children())
	r.mat = Toon.mat_pal(colors, face)
	r.mesh.material_override = r.mat
	r.mesh.extra_cull_margin = 0.7
	for i in r.skel.get_bone_count():
		var j := Node3D.new()
		j.name = r.skel.get_bone_name(i)
		j.position = r.skel.get_bone_rest(i).origin
		var p: int = r.skel.get_bone_parent(i)
		if p < 0:
			r.add_child(j)
		else:
			r._nodes[p].add_child(j)
		r._nodes.append(j)
		r.joints[String(j.name)] = j
	parent.add_child(r)
	r.pose()
	return r


func joint(joint_name: String) -> Node3D:
	return joints[joint_name]


func has_joint(joint_name: String) -> bool:
	return joints.has(joint_name)


func pose() -> void:
	for i in _nodes.size():
		var n := _nodes[i]
		skel.set_bone_pose_position(i, n.position)
		skel.set_bone_pose_rotation(i, n.quaternion)
		skel.set_bone_pose_scale(i, n.scale)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		pose()
