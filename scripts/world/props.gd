class_name Props
extends RefCounted
## The everyday things every world shares, from the models in assets/models/props (made by tools/blender/props.py).
## Each keeps the collision it has always had, so that nothing about playing a level changes.

const YELLOW := Color(0.95, 0.72, 0.15)

## A supply crate, 1.4 x 1.2 x 1.4 (times scale). wood: planks instead of Krell plate.
static func crate(parent: Node3D, pos: Vector3, yaw: float, paint := YELLOW, wood := false, scale := 1.0, snow := false) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = deg_to_rad(yaw)
	parent.add_child(b)
	Build.collider_box(b, Vector3(1.4, 1.2, 1.4) * scale, Vector3(0, 0.6 * scale, 0))
	Models.place(b, "props/prop_crate_wood" if wood else "props/prop_crate", Vector3.ZERO, 0.0, scale, {} if wood else {"paint_body": paint})
	if snow:
		Build.box(b, Vector3(1.32, 0.12, 1.32) * scale, Glacier.m_snow(), Vector3(0, 1.22 * scale, 0))
	return b

static func barrel(parent: Node3D, pos: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	parent.add_child(b)
	Build.collider_cyl(b, 0.45, 1.1, Vector3(0, 0.55, 0))
	Models.place(b, "props/prop_barrel", Vector3.ZERO, yaw)
	return b

## A lamp post. id: street, pole, lantern, gold, coral or paper. at: where its light sits.
static func lamp(parent: Node3D, id: String, pos: Vector3, color: Color, at: Vector3, energy := 1.2, reach := 8.0, yaw := 0.0) -> Node3D:
	var m := Models.place(parent, "props/lamp_" + id, pos, yaw, 1.0, {"glow_lamp": color})
	if energy > 0.0:
		Build.light(parent, pos + at, color, energy, reach)
	return m

static func bench(parent: Node3D, pos: Vector3, yaw: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = deg_to_rad(yaw)
	parent.add_child(b)
	Build.collider_box(b, Vector3(2.1, 0.55, 0.6), Vector3(0, 0.27, 0))
	Models.place(b, "props/prop_bench")
	return b
