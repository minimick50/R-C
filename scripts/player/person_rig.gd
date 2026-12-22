class_name PersonRig
extends HeroRig
## Everyone who isn't one of Jax's people: the shared human body from Blender (tools/blender/person.py ->
## assets/models/person.glb), wearing Jax's animations. A style dictionary picks the hair, hat, outfit and colours;
## face and build vary from person to person but always come out the same for the same style.
## Extra style keys: outfit ("jacket", "vest", "coat", "armor"), build ("stout", "slim", "plain"), curly, tash, and kin for folk
## from other worlds: "horns", "ears" or "frill".

const BODY := preload("res://assets/models/person.glb")
const HAND := Vector3(0.667, 1.06, 0.01)
static var _shared_clips := {}

var _skip := 0
var _owed := 0.0
var _shade_level := 0

func build(style: Dictionary, h: Humanoid) -> void:
	root = BODY.instantiate()
	add_child(root)
	skel = root.find_child("Skeleton3D", true, false)
	_read_bones()
	if _shared_clips.is_empty():
		var src := SCENE.instantiate()
		var ap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
		for n in ap.get_animation_list():
			_shared_clips[String(n)] = ap.get_animation(n)
		src.free()
	for n in _shared_clips:
		_add_clip(n, _shared_clips[n])
		# Only the hips move; every other joint keeps this body's own place
		var pos: PackedInt32Array = clips[n]["pos"]
		for b in pos.size():
			if b != bone["hips"]:
				pos[b] = -1
		clips[n]["pos"] = pos
	head_mesh = root.find_child("P_head", true, false)
	_eyes = root.find_child("P_eyes", true, false)
	_talk_shape = head_mesh.find_blend_shape_by_name("talk") if head_mesh else -1
	_dress(style)
	_hang_points(h, HAND, style)
	_idle_t = randf() * 2.0
	_update_pose(0.0, h)

func _dress(style: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(style.get("skin")) + str(style.get("hair")) + str(style.get("top")) + str(style.get("scale", 1.0)))
	var hair: String = style.get("hair_style", "short")
	var hat: String = style.get("hat", "")
	var soft: bool = hair in ["long", "bun"]
	var armored: bool = style.get("pauldrons", false)
	var outfit: String = style.get("outfit", "armor" if armored else ["jacket", "vest", "coat", "jacket"][rng.randi() % 4])
	var closed := hat == "helmet"
	var kin: String = style.get("kin", "")
	if kin == "frill" and hat == "":
		hair = "none"
	if hair == "short" and not closed and rng.randf() < 0.22:
		hair = "curly"
	var on := {
		"P_head": not closed, "P_lids": not closed, "P_eyes": not closed, "P_brows": not closed, "P_mouth": not closed,
		"H_crop": hair in ["short", "curly"] and not closed and hat in ["ranger", "cap"], "H_short": hair == "short" and not closed and not hat in ["ranger", "cap"], "H_bun": hair == "bun" and not closed,
		"H_long": hair == "long" and not closed, "H_curly": hair == "curly" and hat == "", "H_beard": style.get("beard", false) and not closed,
		"H_tash": style.get("tash", false) and not closed, "T_cap": hat == "cap", "T_ranger": hat == "ranger", "T_goggles": hat == "goggles", "T_helmet": closed,
		"O_jacket": outfit == "jacket", "O_vest": outfit == "vest", "O_coat": outfit == "coat", "O_armor": outfit == "armor", "A_arms": armored, "A_legs": armored,
		"X_horns": kin == "horns" and not closed, "X_ears": kin == "ears" and not closed, "X_frill": kin == "frill" and not closed and hat == "",
	}
	if hair == "curly" and hat == "goggles":
		on["H_short"] = true
	for n in on:
		var m := root.find_child(n, true, false)
		if m == null:
			continue
		if on[n]:
			m.visible = true
			if n in ["P_eyes", "P_brows", "P_lids", "P_mouth", "H_tash"]:
				# Inside the head's own shadow, and a couple of dots at the far end of a street
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.set_meta("no_shade", true)
				m.visibility_range_end = 75.0
		else:
			m.get_parent().remove_child(m)
			m.free()
	var skin: Color = style.get("skin", Color(0.82, 0.62, 0.48))
	var hair_c: Color = style.get("hair", Color(0.18, 0.12, 0.08))
	var top: Color = style.get("top", Color(0.3, 0.5, 0.7))
	var top2: Color = style.get("top2", top.darkened(0.3))
	var plate: Color = style.get("plate", top2)
	var pal := {
		"skin_face": skin, "hair_main": hair_c, "cloth_top": top, "cloth_top2": top2, "cloth_shirt": top2.lerp(Color(0.85, 0.82, 0.76), 0.75),
		"canvas_pants": style.get("pants", Color(0.22, 0.24, 0.3)), "leather_boots": style.get("boots", Color(0.25, 0.2, 0.16)), "leather_belt": Color(0.26, 0.18, 0.11),
		"brass_buckle": Color(0.8, 0.65, 0.3), "cloth_hat": top2 if hat == "cap" else Color(0.42, 0.34, 0.21), "paint_plate": plate, "rubber_suit": top.darkened(0.45),
		"glow_visor": style.get("visor", Color(1.0, 0.5, 0.15)), "skin_hand": style.get("gloves", skin),
		"bone_horn": Color(0.78, 0.7, 0.55), "enamel_teeth": Color(0.95, 0.93, 0.88), "enamel_mouth": Color(0.32, 0.07, 0.07),
	}
	if style.get("stubble", false):
		pal["skin_face2"] = Color(skin.darkened(0.45), 0.55)
	var iris: Color = style.get("iris", [Color(0.42, 0.24, 0.1), Color(0.2, 0.48, 0.68), Color(0.3, 0.52, 0.2), Color(0.26, 0.16, 0.1)][rng.randi() % 4])
	Models.dress(root, pal)
	var eye_mesh := root.find_child("P_eyes", true, false) as MeshInstance3D
	if eye_mesh:
		eye_mesh.material_override = eye_material(iris, 0.58, 0.30)
	if style.has("gloves"):
		_recolour("B_hands", Surf.make("leather", style["gloves"], 0.6, 0.0, {"model": true}))
	if closed and style.has("helmet_color"):
		var hm := root.find_child("T_helmet", true, false) as MeshInstance3D
		for i in hm.mesh.get_surface_count():
			if hm.mesh.surface_get_material(i).resource_name == "paint_plate":
				hm.set_surface_override_material(i, Surf.make("paint", style["helmet_color"], 0.42, 0.2, {"model": true}))
	# Faces and builds
	var shapes := {"wide": 0.0 if soft else rng.randf() * 0.9, "long": rng.randf() * 0.8, "nose": 0.0 if soft else rng.randf()}
	var kind: String = style.get("build", "slim" if soft and rng.randf() < 0.75 else ["plain", "stout", "slim", "plain"][rng.randi() % 4])
	if armored:
		kind = "plain"
	shapes["stout"] = rng.randf_range(0.6, 1.0) if kind == "stout" else 0.0
	shapes["slim"] = 0.9 if kind == "slim" else 0.0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for sh in shapes:
			var k := m.find_blend_shape_by_name(sh)
			if k >= 0:
				m.set_blend_shape_value(k, shapes[sh])

func _recolour(part: String, mat: Material) -> void:
	var m := root.find_child(part, true, false) as MeshInstance3D
	if m:
		m.material_override = mat

## Close by, every piece casts a shadow. Further off the coat, legs and head are enough, and far away nothing is.
func _shade(level: int) -> void:
	if level == _shade_level:
		return
	_shade_level = level
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.has_meta("no_shade"):
			continue
		var big := String(m.name).begins_with("O_") or String(m.name) in ["B_legs", "P_head", "T_helmet", "T_ranger"]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level == 0 or (level == 1 and big) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Crowds are cheap: people far away or behind the camera move in coarser steps.
func update(delta: float, h: Humanoid) -> void:
	_owed += delta
	var cam := get_viewport().get_camera_3d()
	var every := 1
	if cam:
		var d := cam.global_position.distance_to(global_position)
		_shade(0 if d < 24.0 else (1 if d < 65.0 else 2))
		if cam.is_position_behind(global_position) and d > 4.0:
			every = 10
		elif d > 70.0:
			every = 12
		elif d > 30.0:
			every = 4
		elif d > 14.0:
			every = 2
	_skip += 1
	if _skip < every:
		return
	_skip = 0
	var step := _owed
	_owed = 0.0
	_update_pose(minf(step, 0.25), h)
