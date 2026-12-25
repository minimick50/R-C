class_name Castery
extends Node3D
## The far corner of the Boneyard on Kaldra, under the place where the sky ring comes down: the floor where the Builders cast its blocks. One
## ladle still answers its lever. What it pours sets, shakes itself, and goes home.

const FLAG := "bone_cast"
var _f: Frontier
var _ladle: Node3D
var _metal: MeshInstance3D
var _stream: MeshInstance3D
var _lamp: OmniLight3D
var _busy := false

static func build(f: Frontier, spot: Vector2) -> void:
	var c := Castery.new()
	c._f = f
	c.name = "Castery"
	f.add_child(c)
	var at := f.at(spot.x, spot.y)
	c.global_position = at
	c.rotation_degrees.y = f.look(at, f.at(36, -34))
	c._make()

func _on(x: float, z: float, up := 0.0) -> Vector3:
	var p := to_global(Vector3(x, 0, z))
	return Vector3(p.x, Terrain.height_at(p.x, p.z) + up, p.z)

func _make() -> void:
	var yaw := rotation_degrees.y
	var stone := Foundry.m_stone()
	var dark := Foundry.m_stone_dark()
	var brass := Foundry.m_brass()
	StarFloor.arena(self, global_position + Vector3.UP * 0.05, 11.0, stone, dark, brass, Color(1.0, 0.62, 0.25), {"motif": "gear", "worn": 0.12, "salt": 31})
	_f.solid("outlands/smelter", _on(-1.0, -10.5, -0.2), yaw, 1.0)
	# The yoke, and the ladle that hangs in it
	for s: float in [-1.0, 1.0]:
		_f.prop("ruins/forge_pillar", _on(4.6 * s, -2.6, -0.2), yaw, Vector3(1.0, 1.55, 1.0), Vector3(1.7, 9.0, 1.7), {"glyph_stone": Color(0.46, 0.38, 0.36)})
	Build.box(self, Vector3(12.4, 1.0, 1.3), dark, Vector3(0, 10.6, -2.6))
	Build.box(self, Vector3(12.8, 0.24, 1.5), brass, Vector3(0, 11.2, -2.6))
	_ladle = Build.pivot(self, Vector3(0, 6.3, -2.6))
	Models.place(_ladle, "outlands/slag_bucket", Vector3.ZERO, 0.0, 0.86)
	# The mould for a ring block, sunk in the floor
	for q in [[Vector3(6.4, 0.55, 0.7), Vector3(0, 0.26, -0.7)], [Vector3(6.4, 0.55, 0.7), Vector3(0, 0.26, 5.7)],
		[Vector3(0.7, 0.55, 7.1), Vector3(-2.9, 0.26, 2.5)],
			[Vector3(0.7, 0.55, 7.1), Vector3(2.9, 0.26, 2.5)]]:
		Build.solid_box(self, q[0], dark, q[1])
	for x: float in [-2.9, 2.9]:
		for z: float in [-0.7, 5.7]:
			Build.cyl(self, 0.42, 0.7, brass, Vector3(x, 0.36, z), Vector3.ZERO, 0.42, 16)
	Build.box(self, Vector3(5.2, 0.1, 5.8), Build.mat(Color(0.16, 0.12, 0.12), 0.95, 0.0, 0.0, "slate"), Vector3(0, 0.1, 2.5))
	_metal = Build.box(self, Vector3(5.2, 0.1, 5.8), Ashlands.m_lava(), Vector3(0, 0.0, 2.5))
	_metal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metal.visible = false
	_stream = Build.cyl(self, 0.34, 1.0, Build.glow(Color(1.0, 0.62, 0.2), 4.0), Vector3(0, 0, 0.6), Vector3.ZERO, 0.26, 14)
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stream.visible = false
	_lamp = Build.light(self, Vector3(0, 2.2, 2.4), Color(1.0, 0.55, 0.2), 0.0, 15.0)
	# Those that never left
	var tone := {"glyph_stone": Color(0.5, 0.42, 0.38), "glow_cool": Color(0.3, 0.26, 0.4), "glow_cool:energy": 0.4}
	for q in [[-7.6, 3.2, 24.0, 0.9, 0.0], [8.2, 4.8, -52.0, 0.9, 0.0], [7.4, -5.6, 100.0, 0.3, 14.0]]:
		var b := _f.prop("outlands/ring_block", _on(q[0], q[1], q[3]), yaw + float(q[2]), 0.72, Vector3.ZERO, tone)
		b.rotation_degrees.z = q[4]
		var s := StaticBody3D.new()
		_f.add_child(s)
		s.global_transform = b.global_transform.orthonormalized()
		Build.collider_box(s, Vector3(3.4, 2.5, 4.3), Vector3.ZERO)
	# The lever
	var post := Build.pivot(self, Vector3(4.6, 0, 1.6))
	Build.cyl(post, 0.36, 0.9, dark, Vector3(0, 0.45, 0), Vector3.ZERO, 0.28, 12)
	Build.torus(post, 0.24, 0.34, brass, Vector3(0, 0.92, 0))
	var arm := Build.pivot(post, Vector3(0, 0.9, 0), Vector3(0, 0, -32))
	arm.name = "Arm"
	Build.cyl(arm, 0.06, 1.0, brass, Vector3(0, 0.5, 0), Vector3.ZERO, 0.05, 10)
	Build.sphere(arm, 0.15, Build.mat(Color(0.8, 0.2, 0.16), 0.35), Vector3(0, 1.05, 0), Vector3.ONE, 14)
	Interactable.create(post, Vector3(0, 1.1, 0), "Pull the lever", _pour.bind(arm), 2.8, func(): return not _busy)
	var slab := _on(-5.0, 8.4, -0.15)
	Structures.stand(_f, "ruins/road_post", slab, Vector3(0.9, 1.9, 0.9), 0.62, {"glyph_stone": Color(0.42, 0.36, 0.36)}, yaw + 20.0)
	Interactable.create(_f, slab + Vector3.UP * 1.1, "Read the stone", func():
		_f.say([["Old stone", "THREE HUNDRED AND SIXTY TO THE RING. COUNT THEM IN. COUNT THEM OUT."],
			["Old stone", "IF ONE IS MISSING, POUR ANOTHER. IT KNOWS THE WAY."],
			["Pip", "'It knows the way.' That's what it says on MY box."]]), 2.4)

func _pour(arm: Node3D) -> void:
	_busy = true
	var first := not Game.flags.has(FLAG)
	Sfx.play_at("mach_door_hydraulic", global_position, 2.0, 0.6)
	var t := create_tween()
	t.tween_property(arm, "rotation_degrees:z", 38.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_ladle, "rotation_degrees:x", 47.0, 1.7).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		_stream.visible = true
		_metal.visible = true
		Sfx.play_at("lava_loop", global_position, 2.0, 1.2))
	t.tween_method(_flow, 0.0, 1.0, 4.2)
	t.tween_callback(func(): _stream.visible = false)
	t.tween_property(_ladle, "rotation_degrees:x", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(arm, "rotation_degrees:z", -32.0, 0.8)
	await t.finished
	if not is_inside_tree():
		return
	# It sets, and shakes itself
	for k in 5:
		FX.dust(to_global(Vector3(randf_range(-2.0, 2.0), 0.6, randf_range(0.5, 4.5))), 4, 1.2, Color(0.95, 0.93, 0.9, 0.5), 2.0)
	Sfx.play_at("imp_stone", global_position, 2.0, 0.6)
	var block := Models.place(self, "outlands/ring_block", Vector3(0, -1.0, 2.5), 0.0, 0.8,
		{"glyph_stone": Color(0.62, 0.5, 0.42), "glow_cool": Color(0.8, 0.62, 1.0)})
	var up := create_tween()
	up.tween_property(block, "position:y", 3.4, 2.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	up.parallel().tween_method(_cool, 1.0, 0.0, 2.4)
	up.parallel().tween_property(block, "rotation:y", 0.9, 2.4)
	up.tween_callback(func(): _metal.visible = false)
	up.tween_property(block, "rotation:y", 2.2, 1.6)
	up.parallel().tween_property(block, "position:y", 3.0, 1.6).set_trans(Tween.TRANS_SINE)
	await up.finished
	if not is_inside_tree():
		return
	if first:
		Game.flags[FLAG] = true
		Game.add_credits(160)
		Game.add_xp(100)
		Sfx.sting("item")
		Game.notify.emit("One more for the ring  +160 credits", Color(0.85, 0.7, 1.0))
		Game.say("Pip", "It's still making them. All this time. Nobody ever told it to stop, so it didn't.")
	# Home
	Sfx.play_at("ship_launch", block.global_position, 0.0, 0.7)
	FX.ring(to_global(Vector3(0, 0.4, 2.5)), Color(0.75, 0.55, 1.0), 9.0, 0.7)
	var home := create_tween()
	home.tween_property(block, "position", Vector3(-40.0, 320.0, -120.0), 6.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	home.parallel().tween_property(block, "rotation", Vector3(1.4, 8.0, 0.6), 6.0)
	await home.finished
	block.queue_free()
	_busy = false

## How far the pouring has got: the stream from the lip to the metal, and the metal rising in the mould.
func _flow(u: float) -> void:
	var level := lerpf(0.02, 0.42, u)
	_metal.position.y = level
	var lip := 5.1
	var foot := maxf(level, lip - smoothstep(0.0, 0.08, u) * lip)
	var top := lerpf(lip, foot, smoothstep(0.93, 1.0, u))
	_stream.position.y = (top + foot) * 0.5
	_stream.scale = Vector3(1.0, maxf(top - foot, 0.01), 1.0)
	_lamp.light_energy = 4.0 * smoothstep(0.02, 0.2, u) * (0.9 + 0.1 * sin(u * 90.0))
	if u > 0.08 and u < 0.94 and randf() < 0.3:
		FX.sparks(to_global(Vector3(0, level + 0.1, 0.6)), Color(1.0, 0.7, 0.25), 5, 5.0)

func _cool(u: float) -> void:
	_lamp.light_energy = 4.0 * u
	_metal.position.y = lerpf(-0.05, 0.42, u)
