class_name PersonRig
extends HeroRig
## Everyone who isn't one of Jax's people: the shared human body from Blender (tools/blender/person.py ->
## assets/models/person.glb), wearing Jax's animations. A style dictionary picks the hair, hat, outfit and colours;
## face and build vary from person to person but always come out the same for the same style.
## Extra style keys: outfit ("jacket", "vest", "coat", "robe", "jumper", "bib", "apron", "dress", "armor"), build ("stout", "slim", "plain"),
## lady (a woman's face and figure whatever the hair), stern, tash, goatee, and kin for folk from other worlds: "horns", "ears" or "frill".

const BODY := preload("res://assets/models/person.glb")
const HAND := Vector3(0.667, 1.06, 0.01)
static var _shared_clips := {}

var _skip := 0
var _owed := 0.0
var _shadow: MeshInstance3D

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
	_dress(style)
	head_mesh = root.find_child("P_head*", true, false)
	_eyes = root.find_child("P_eyes", true, false)
	_talk_shape = head_mesh.find_blend_shape_by_name("talk") if head_mesh else -1
	_hang_points(h, HAND, style)
	_idle_t = randf() * 2.0
	_update_pose(0.0, h)

## What a woman's hair is called; anything else is a man's unless the style says "lady".
const LADIES := ["long", "bun", "bob", "pony", "braid"]
const HAIR := {"short": "H_short", "messy": "H_messy", "slick": "H_slick", "thin": "H_thin", "curly": "H_curly", "crop": "H_crop", "bun": "H_bun",
	"long": "H_long", "bob": "H_bob", "pony": "H_pony", "braid": "H_braid", "tuck": "H_tuck"}
const FACE_PARTS := ["P_lids", "P_eyes", "P_mouth"]
const TINY := ["P_eyes", "P_brows", "P_browsf", "P_lids", "P_lash", "P_lashf", "P_mouth", "H_tash", "H_goatee"]

func _dress(style: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(style.get("skin")) + str(style.get("hair")) + str(style.get("top")) + str(style.get("scale", 1.0)))
	var hair: String = style.get("hair_style", "short")
	var hat: String = style.get("hat", "")
	var lady: bool = style.get("lady", hair in LADIES)
	var child := float(style.get("scale", 1.0)) < 0.93
	var armored: bool = style.get("pauldrons", false)
	var hair_c: Color = style.get("hair", Color(0.18, 0.12, 0.08))
	var grey := hair_c.s < 0.16 and hair_c.v > 0.5
	var outfit: String = style.get("outfit", "armor" if armored else (["jacket", "vest", "coat", "jumper", "dress", "robe", "bib", "dress"] if lady
		else ["jacket", "vest", "coat", "jumper", "bib", "jacket", "vest", "jumper"])[rng.randi() % 8])
	var closed := hat == "helmet"
	var kin: String = style.get("kin", "")
	# The same two or three words from the scripts turn into a dozen heads of hair
	if hair == "short":
		hair = (["bob", "messy", "curly", "pony"] if lady else ["thin", "slick", "short", "thin"] if grey and not child
			else ["short", "messy", "slick", "curly", "short", "messy"])[rng.randi() % (4 if lady or grey and not child else 6)]
	elif hair == "long":
		hair = ["long", "bob", "pony", "braid", "long"][rng.randi() % 5]
	if kin == "frill" and hat == "":
		hair = "none"
	if hat in ["ranger", "cap"]:
		hair = "tuck" if lady else "crop"
	elif hat == "goggles" and hair in ["curly", "messy"]:
		hair = "bob" if lady else "short"
	var on := {"P_head": not lady, "P_headf": lady, "P_brows": not lady, "P_browsf": lady, "P_lash": not lady, "P_lashf": lady,
		"H_beard": style.get("beard", false), "H_tash": style.get("tash", false) and not style.get("beard", false), "H_goatee": style.get("goatee", false),
		"T_cap": hat == "cap", "T_ranger": hat == "ranger", "T_goggles": hat == "goggles", "T_helmet": true,
		"X_horns": kin == "horns", "X_ears": kin == "ears", "X_frill": kin == "frill" and hat == "",
		"A_arms": armored, "A_legs": armored}
	for n in FACE_PARTS:
		on[n] = true
	for h in HAIR:
		on[HAIR[h]] = h == hair
	for o in ["jacket", "vest", "coat", "robe", "jumper", "bib", "apron", "dress", "armor"]:
		on["O_" + o] = o == outfit
	for n: String in on:
		var m := root.find_child(n, true, false)
		if m == null:
			continue
		# Nothing of the head shows inside a helmet
		if on[n] and (closed == (n == "T_helmet") or n[0] in ["O", "A"]):
			m.visible = true
			if n in TINY:
				# Inside the head's own shadow, and a couple of dots at the far end of a street
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.set_meta("no_shade", true)
				m.visibility_range_end = 40.0
		else:
			m.get_parent().remove_child(m)
			m.free()
	var skin: Color = style.get("skin", Color(0.82, 0.62, 0.48))
	var top: Color = style.get("top", Color(0.3, 0.5, 0.7))
	var top2: Color = style.get("top2", top.darkened(0.3))
	var plate: Color = style.get("plate", top2)
	var warm := Color(0.74, 0.20, 0.17) if kin == "" else Color.from_hsv(skin.h, minf(skin.s + 0.25, 1.0), skin.v * 0.62)
	var pal := {
		"skin_face": skin, "hair_main": hair_c, "hair_brow": hair_c.darkened(0.12 if grey else 0.3), "lash": Color(0.05, 0.035, 0.03),
		"skin_face:blush": Color(skin.lerp(warm, 0.46 if lady else 0.30).darkened(0.12), 0.95 if lady else 0.8),
		"cloth_top": top, "cloth_top2": top2, "cloth_shirt": top2.lerp(Color(0.85, 0.82, 0.76), 0.75),
		"canvas_pants": style.get("pants", Color(0.22, 0.24, 0.3)), "leather_boots": style.get("boots", Color(0.25, 0.2, 0.16)),
		"leather_belt": Color(0.26, 0.18, 0.11),
		"brass_buckle": Color(0.8, 0.65, 0.3), "cloth_hat": top2 if hat == "cap" else Color(0.42, 0.34, 0.21), "paint_plate": plate,
		"rubber_suit": top.darkened(0.45),
		"glow_visor": style.get("visor", Color(1.0, 0.5, 0.15)), "skin_hand": style.get("gloves", skin),
		"bone_horn": Color(0.78, 0.7, 0.55), "enamel_teeth": Color(0.95, 0.93, 0.88), "enamel_mouth": Color(0.32, 0.07, 0.07),
	}
	if style.get("stubble", false):
		pal["skin_face2"] = Color(skin.darkened(0.45), 0.55)
	var iris: Color = style.get("iris", [Color(0.42, 0.24, 0.1), Color(0.2, 0.48, 0.68), Color(0.3, 0.52, 0.2), Color(0.26, 0.16, 0.1),
		Color(0.42, 0.5, 0.52)][rng.randi() % 5])
	Models.dress(root, pal)
	var eye_mesh := root.find_child("P_eyes", true, false) as MeshInstance3D
	if eye_mesh:
		eye_mesh.material_override = eye_material(iris, 0.60, 0.28)
	if style.has("gloves"):
		_recolour("B_hands", Surf.make("leather", style["gloves"], 0.6, 0.0, {"model": true}))
	if closed:
		# A rubber collar between the helmet and whatever is worn under it
		var neck := BoneAttachment3D.new()
		neck.bone_name = "neck"
		skel.add_child(neck)
		for k in 3:
			var ring := Build.cyl(neck, 0.088 - k * 0.004, 0.062, Surf.make("rubber", Color(0.1, 0.1, 0.12), 0.8, 0.0),
				Vector3(0, k * 0.042 - 0.01, 0.0), Vector3.ZERO, 0.078 - k * 0.004, 16)
			ring.visibility_range_end = 40.0
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.set_meta("no_shade", true)
		# and the helmet well down on the shoulders
		_rest_pos[bone["head"]].y -= 0.062
	if closed and style.has("helmet_color"):
		var hm := root.find_child("T_helmet", true, false) as MeshInstance3D
		for i in hm.mesh.get_surface_count():
			if hm.mesh.surface_get_material(i).resource_name == "paint_plate":
				hm.set_surface_override_material(i, Surf.make("paint", style["helmet_color"], 0.42, 0.2, {"model": true}))
	# No two faces alike: every measure can go either way from the middle
	var stern: bool = style.get("stern", armored)
	var shapes := {"wide": rng.randf_range(-0.5, 0.9), "long": rng.randf_range(-0.6, 1.0),
		"nose": rng.randf_range(-0.7, 0.4) if lady or child else rng.randf_range(-0.4, 0.9),
		"jaw": rng.randf_range(-0.6, 0.3) if lady or child else rng.randf_range(-0.4, 1.2), "soft": rng.randf_range(-0.3, 1.0),
		"smile": 0.0 if stern else rng.randf_range(0.2, 1.0),
		"cross": 0.8 if stern else 0.0, "raise": 0.0 if stern else rng.randf_range(0.0, 0.9)}
	if child:
		shapes.merge({"long": -0.6, "soft": 0.9, "wide": 0.3}, true)
	var kind: String = style.get("build", (["slim", "plain", "slim", "stout"] if lady else ["plain", "stout", "slim", "plain"])[rng.randi() % 4])
	if armored or child:
		kind = "plain"
	shapes["stout"] = rng.randf_range(0.6, 1.0) * (0.75 if lady else 1.0) if kind == "stout" else 0.0
	shapes["slim"] = 0.9 if kind == "slim" else 0.0
	shapes["femme"] = 0.0 if not lady else 0.35 if child else 1.0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for sh in shapes:
			var k := m.find_blend_shape_by_name(sh)
			if k >= 0:
				m.set_blend_shape_value(k, shapes[sh])
	_figure(rng, lady, child, armored or style.has("scale"), shapes["stout"])
	var parts: Array[MeshInstance3D] = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.visible and not mi.has_meta("no_shade"):
			parts.append(mi)
	_shadow = OneShadow.of_figure(parts, {"stout": shapes["stout"], "slim": shapes["slim"], "femme": shapes["femme"]})
	OneShadow.far_figure(parts)

## Height, shoulders, head and hands. The bones carry it, so every garment fits everybody.
func _figure(rng: RandomNumberGenerator, lady: bool, child: bool, tall_set: bool, stout: float) -> void:
	var tall := 1.0 if tall_set else rng.randf_range(0.95, 1.05) * (0.97 if lady else 1.0)
	skel.scale = Vector3.ONE * tall
	var wide := -0.026 if lady else rng.randf_range(-0.010, 0.012) + stout * 0.010
	if child:
		wide = -0.020
	for s in ["r", "l"]:
		_rest_pos[bone["upper_arm_" + s]].x += wide * (1.0 if s == "r" else -1.0)
		skel.set_bone_pose_scale(bone["hand_" + s], Vector3.ONE * (0.90 if lady else 0.94 if child else rng.randf_range(0.97, 1.05)))
	skel.set_bone_pose_scale(bone["head"], Vector3.ONE * (1.16 if child else 0.97 if lady else rng.randf_range(0.96, 1.02)))

func _recolour(part: String, mat: Material) -> void:
	var m := root.find_child(part, true, false) as MeshInstance3D
	if m:
		m.material_override = mat

## Crowds are cheap: people far away or behind the camera move in coarser steps.
func update(delta: float, h: Humanoid) -> void:
	_owed += delta
	var cam := get_viewport().get_camera_3d()
	var every := 1
	if cam:
		var d := cam.global_position.distance_to(global_position)
		if _shadow:
			_shadow.visible = d < 65.0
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
