class_name PersonRig
extends HeroRig
## Everyone who isn't one of Jax's people: a creature's head on one of four bodies, dressed from that body's wardrobe, wearing Jax's
## animations. All of it comes from Blender (tools/blender/folk.py -> assets/models/folk_*.glb). Cast (scripts/npc/cast.gd) says who looks
## like what; anything a style leaves out is chosen here, and comes out the same for the same style every time.
## Style keys: kind (walrus, axolotl, heron, frog, otter, tortoise, owl, badger, lizard, octopus, moth, ram, keeper, helmet),
## frame (big, small, tall, mid), outfit (see folk_body.py), extras (what else grows on the head), hat, back (fin, long, brush, shell),
## skin, belly, spots, fin, hair, iris, top, top2, shirt, pants, boots, gloves, mood ("wide", "stern", "sleepy"), stance.

const BODIES := {
	"big": preload("res://assets/models/folk_big.glb"), "small": preload("res://assets/models/folk_small.glb"),
	"tall": preload("res://assets/models/folk_tall.glb"), "mid": preload("res://assets/models/folk_mid.glb"),
}
const HEADS := preload("res://assets/models/folk_heads.glb")

## For each body: how much bigger a head it carries, how far its arms are held out, the size of its hands, and its waist (height, half
## width, front, back) and chest (height, front) for hands to rest on.
const FRAMES := {
	"big": {"head": 1.14, "splay": 0.30, "hand": 1.34, "waist": Vector4(0.86, 0.49, 0.43, 0.44), "chest": Vector2(1.22, 0.42)},
	"small": {"head": 0.96, "splay": 0.12, "hand": 1.08, "waist": Vector4(0.62, 0.27, 0.24, 0.25), "chest": Vector2(0.86, 0.23)},
	"tall": {"head": 0.96, "splay": 0.03, "hand": 1.04, "waist": Vector4(1.08, 0.19, 0.17, 0.17), "chest": Vector2(1.38, 0.19)},
	"mid": {"head": 1.0, "splay": 0.05, "hand": 1.16, "waist": Vector4(1.02, 0.21, 0.17, 0.17), "chest": Vector2(1.32, 0.21)},
}
## For each creature: eye (from the middle of the skull), size, how high the skull sits above the neck, where a hat goes (place, size, tilt
## in degrees), and the hats it cannot wear.
const KINDS := {
	"walrus": {"eye": Vector3(0.152, 0.150, 0.250), "size": 0.88, "seat": 0.25, "hat": [Vector3(0, 0.325, -0.035), 1.06, -3.0]},
	"axolotl": {"eye": Vector3(0.182, 0.110, 0.170), "size": 1.04, "seat": 0.285, "hat": [Vector3(0, 0.195, -0.030), 0.92, -4.0]},
	"heron": {"eye": Vector3(0.142, 0.105, 0.150), "size": 1.04, "seat": 0.46, "hat": [Vector3(0, 0.200, -0.030), 0.76, -4.0]},
	"frog": {"eye": Vector3(0.172, 0.190, 0.115), "size": 1.0, "seat": 0.275, "hat": [Vector3(0, 0.262, -0.110), 0.72, -17.0]},
	"otter": {"eye": Vector3(0.128, 0.090, 0.190), "size": 1.04, "seat": 0.29, "hat": [Vector3(0, 0.215, -0.035), 0.84, -5.0]},
	"tortoise": {"eye": Vector3(0.138, 0.080, 0.165), "size": 1.04, "seat": 0.40, "hat": [Vector3(0, 0.190, -0.030), 0.80, -4.0]},
	"owl": {"eye": Vector3(0.142, 0.060, 0.185), "size": 1.0, "seat": 0.30, "hat": [Vector3(0, 0.235, -0.030), 0.88, 0.0]},
	"badger": {"eye": Vector3(0.132, 0.088, 0.165), "size": 1.0, "seat": 0.285, "hat": [Vector3(0, 0.205, -0.040), 0.88, -4.0]},
	"lizard": {"eye": Vector3(0.168, 0.110, 0.115), "size": 1.04, "seat": 0.285, "hat": [Vector3(0, 0.200, -0.050), 0.82, -6.0]},
	"octopus": {"eye": Vector3(0.152, 0.020, 0.190), "size": 0.98, "seat": 0.30, "hat": [Vector3(0, 0.340, -0.110), 0.86, -14.0]},
	"moth": {"eye": Vector3(0.148, 0.070, 0.150), "size": 1.02, "seat": 0.31, "hat": [Vector3(0, 0.225, -0.060), 0.80, -8.0]},
	"ram": {"eye": Vector3(0.135, 0.080, 0.165), "size": 1.02, "seat": 0.30, "hat": [Vector3(0, 0.255, -0.050), 0.86, -4.0]},
	"keeper": {"eye": Vector3(0.110, 0.015, 0.205), "size": 0.98, "seat": 0.31, "hat": [Vector3(0, 0.250, 0.0), 0.8, 0.0]},
	"helmet": {"eye": Vector3(0.120, 0.050, 0.200), "size": 0.94, "seat": 0.245, "hat": [Vector3(0, 0.300, 0.0), 1.0, 0.0]},
}
const MOODS := {"wide": -0.34, "": -0.10, "stern": 0.06, "sleepy": 0.20}
const SKIN_PARTS := ["skin_head", "skin_lid", "skin_arm", "skin_shin", "skin_body", "skin_chin", "skin_fin", "skin_tail"]

static var _shared_clips := {}
static var _kit := {}
static var _skins := {}

var frame := "mid"
var kind := "frog"
var _skip := 0
var _owed := 0.0
var _shadow: MeshInstance3D
var _mouths: Array[MeshInstance3D] = []
var _mood := 0.0
var _stance := ""
var _stance_w := 0.0
var _splay := 0.0

func hero_like() -> bool:
	return false

## They have a way of standing already, and their hands are busy with that.
func habits(h: Humanoid) -> Array:
	if h.watching:
		return []
	return ["look"]

func build(style: Dictionary, h: Humanoid) -> void:
	kind = style.get("kind", "frog")
	frame = style.get("frame", "mid")
	root = (BODIES[frame] as PackedScene).instantiate()
	add_child(root)
	skel = root.find_child("Skeleton3D", true, false)
	_seat_eyes()
	_read_bones()
	if not _shared_clips.has(frame):
		_shared_clips[frame] = _fit_clips()
	for n in _shared_clips[frame]:
		_add_clip(n, _shared_clips[frame][n])
	_dress(style)
	_splay = FRAMES[frame]["splay"]
	_mood = MOODS.get(style.get("mood", ""), 0.0)
	_stance = style.get("stance", "")
	var hand := skel.get_bone_global_rest(bone["hand_r"]).origin
	_hang_points(h, hand + (Vector3(0.70711, -0.70711, 0) * 0.10 + Vector3(-0.70711, -0.70711, 0) * 0.035) * float(FRAMES[frame]["hand"]), style)
	var eye: Vector3 = KINDS[kind]["eye"]
	h.face = _head_place() * Vector3(0, eye.y - 0.21, eye.z)
	h.tall = (_head_place() * Vector3(0, 0.36 if style.get("hat", "") == "" else 0.52, 0)).y
	_idle_t = randf() * 2.0
	_update_pose(0.0, h)

## Jax's clips, with the up and down of the hips cut to the length of these legs.
func _fit_clips() -> Dictionary:
	var out := {}
	var src := SCENE.instantiate()
	var his: Skeleton3D = src.find_child("Skeleton3D", true, false)
	var from := his.get_bone_rest(his.find_bone("hips")).origin
	var to := _rest_pos[bone["hips"]]
	var ap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
	for n in ap.get_animation_list():
		var a: Animation = ap.get_animation(n).duplicate()
		for t in range(a.get_track_count() - 1, -1, -1):
			if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
				continue
			if String(a.track_get_path(t)).get_slice(":", 1) != "hips":
				a.remove_track(t)      # every other joint keeps this body's own place
				continue
			for k in a.track_get_key_count(t):
				a.track_set_key_value(t, k, to + ((a.track_get_key_value(t, k) as Vector3) - from) * (to.y / from.y))
		out[String(n)] = a
	src.free()
	return out

## Where the middle of the skull goes on this body, and how big a head it is.
func _head_place() -> Transform3D:
	var k: float = float(KINDS[kind]["size"]) * float(FRAMES[frame]["head"])
	var at := skel.get_bone_global_rest(skel.find_bone("head")).origin
	return Transform3D(Basis.from_scale(Vector3.ONE * k), at + Vector3(0, float(KINDS[kind]["seat"]) * k, 0))

## Moves the joints of the eyelids to where this creature's eyes are.
func _seat_eyes() -> void:
	var place := _head_place()
	var inv := skel.get_bone_global_rest(skel.find_bone("head")).affine_inverse()
	var eye: Vector3 = KINDS[kind]["eye"]
	for s in ["r", "l"]:
		var b := skel.find_bone("lid_" + s)
		skel.set_bone_rest(b, Transform3D(skel.get_bone_rest(b).basis, inv * (place * (eye * Vector3(1 if s == "r" else -1, 1, 1)))))

## Hangs a piece from folk_heads.glb on this body: made round the point `at`, moving with the bone `with`.
func _wear(piece: String, at: Transform3D, with := "") -> MeshInstance3D:
	if _kit.is_empty():
		var src := HEADS.instantiate()
		for m: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
			_kit[String(m.name)] = [m.mesh, m.skin]
		src.free()
	if not _kit.has(piece):
		push_error("folk_heads.glb has no piece called " + piece)
		return null
	var key := "%s|%s|%s|%s|%s" % [frame, kind, at, with, _kit[piece][1].get_instance_id()]
	if not _skins.has(key):
		var from: Skin = _kit[piece][1]
		var s := Skin.new()
		for i in from.get_bind_count():
			var b := with if with != "" else String(from.get_bind_name(i))
			s.add_named_bind(b, skel.get_bone_global_rest(skel.find_bone(b)).affine_inverse() * at)
		_skins[key] = s
	var m := MeshInstance3D.new()
	m.name = piece
	m.mesh = _kit[piece][0]
	m.skin = _skins[key]
	skel.add_child(m)
	m.skeleton = NodePath("..")
	if m.find_blend_shape_by_name("talk") >= 0:
		_mouths.append(m)
	return m

func _dress(style: Dictionary) -> void:
	var outfit: String = style.get("outfit", "jacket")
	var wanted := ["arms", "legs", "boots", outfit]
	if outfit in ["robe", "bell"]:
		wanted.erase("legs")
	if outfit == "bell":
		wanted.erase("boots")
	if outfit in ["dungarees", "apron", "armor"]:
		wanted.erase("legs")                     # they have trouser legs of their own
	if frame == "tall" and outfit in ["tailcoat", "waistcoat", "poncho"] and kind == "heron":
		wanted.erase("legs")
		wanted.append("shins")
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if String(m.name) in wanted:
			wanted.erase(String(m.name))
		else:
			m.get_parent().remove_child(m)
			m.free()
	if not wanted.is_empty():
		push_error("The %s body has no %s" % [frame, wanted])
	var place := _head_place()
	head_mesh = _wear(kind, place)
	_eyes = head_mesh
	for x in style.get("extras", []):
		_wear("%s_%s" % [kind, x], place)
	var hat: String = style.get("hat", "")
	if hat != "":
		var spot: Array = KINDS[kind]["hat"]
		_wear("hat_" + hat, place * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(spot[2])).scaled(Vector3.ONE * float(spot[1])), spot[0]))
	var back: String = style.get("back", "")
	var w: Vector4 = FRAMES[frame]["waist"]
	if back == "shell":
		var c: Vector2 = FRAMES[frame]["chest"]
		var k := (c.x - w.x) * 2.4 / 0.72
		_wear("back_shell", Transform3D(Basis(Vector3.RIGHT, -0.06).scaled(Vector3.ONE * k), Vector3(0, (c.x + w.x) * 0.5 + 0.05, -w.w * 0.84)), "chest")
	elif back != "":
		var hips := skel.get_bone_global_rest(bone["hips"]).origin
		_wear("back_" + back, Transform3D(Basis.from_scale(Vector3.ONE * (hips.y / 0.72) ** 0.6), Vector3(0, hips.y - 0.02, -w.w * 0.75)), "tail")
	_paint(style)
	var parts: Array[MeshInstance3D] = []
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).ends_with("_lash"):
			m.visibility_range_end = 30.0        # a few dots at the far end of a street
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		parts.append(m)
	_shadow = OneShadow.of_figure(parts)
	OneShadow.far_figure(parts)

func _paint(style: Dictionary) -> void:
	var skin: Color = style.get("skin", Color(0.36, 0.68, 0.20))
	var top: Color = style.get("top", Color(0.3, 0.5, 0.7))
	var top2: Color = style.get("top2", top.darkened(0.3))
	var hide: Color = style.get("boots", Color(0.30, 0.19, 0.12))
	var hat: Color = style.get("hat_color", top2)
	var hair: Color = style.get("hair", Color(0.90, 0.84, 0.72))
	var plate: Color = style.get("plate", top2)
	var brass := Color(0.86, 0.62, 0.26)
	var shirt: Color = style.get("shirt", Color(0.90, 0.85, 0.74))
	var glow: Color = style.get("glow", Color(0.3, 0.92, 1.0))
	var pal := {
		"cloth_top": top, "cloth_top2": top2, "cloth_shirt": shirt, "cloth_sash": style.get("sash", top2), "cloth_scarf": style.get("scarf", top2),
		"cloth_shawl": style.get("sash", top2), "fur_trim": style.get("trim", Color(0.88, 0.80, 0.66)),
		"canvas_pants": style.get("pants", Color(0.24, 0.24, 0.30)),
		"leather_boots": hide, "leather_belt": hide.lightened(0.06), "leather_apron": style.get("apron", Color(0.44, 0.25, 0.14)),
		"rubber_suit": style.get("suit", Color(0.10, 0.11, 0.13)),
		"rubber_sole": Color(0.09, 0.09, 0.10), "metal_boot": hide.darkened(0.35), "metal_trim": Color(0.20, 0.21, 0.24), "brass": brass, "paint_plate": plate,
		"glow_sole": glow, "glow_badge": glow, "glow_core": glow, "glow_eyes": glow,
		"glow_visor": style.get("visor", Color(1.0, 0.45, 0.12)), "glow_lamp": Color(1.0, 0.86, 0.55),
		"cloth_hat": hat, "cloth_hat2": style.get("hat_color2", top), "cloth_knit": hat, "cloth_knit2": style.get("hat_color2", Color(0.94, 0.90, 0.80)),
		"leather_hat": hat, "leather_band": hat.darkened(0.45), "leather_peak": Color(0.07, 0.07, 0.09), "leather_rim": skin.darkened(0.45), "paint_hat": hat,
		"lens_goggle": style.get("lens", Color(0.30, 0.88, 0.95)), "hair": hair, "hair_lash": Color(0.05, 0.04, 0.05),
		"hair_whisker": Color(0.95, 0.92, 0.86), "fur": hair,
		"bone_tusk": Color(0.96, 0.92, 0.82), "bone_horn": style.get("horn", Color(0.70, 0.56, 0.38)),
		"bone_shell": style.get("shell", Color(0.52, 0.36, 0.18)), "enamel_teeth": Color(0.97, 0.95, 0.89),
		"plastic_beak": style.get("beak", Color(1.0, 0.60, 0.10)), "plastic_beak2": (style.get("beak",
		Color(1.0, 0.60, 0.10)) as Color).lerp(Color(0.85, 0.15, 0.08), 0.4),
		"enamel_body": skin, "glass_mask": Color(0.04, 0.06, 0.09),
	}
	var plain := kind in ["keeper", "helmet"]
	var o := {"model": true}
	var hides := {
		"skin": hide_material(skin, style.get("belly", skin.lerp(Color(0.98, 0.95, 0.88), 0.72)), style.get("spots", skin.darkened(0.42)),
		style.get("fin", skin.darkened(0.55))),
		"skin_nose": hide_material(Color(0.09, 0.065, 0.075), Color.BLACK, Color.BLACK, Color.BLACK, 0.3),
		"skin_tongue": hide_material(Color(0.90, 0.38, 0.42), Color.BLACK, Color.BLACK, Color.BLACK, 0.32),
		"skin_scar": hide_material(Color(0.86, 0.52, 0.50), Color.BLACK, Color.BLACK, Color.BLACK, 0.4),
		"skin_wet": hide_material(Color(0.30, 0.05, 0.08), Color.BLACK, Color.BLACK, Color.BLACK, 0.4),
		"skin_feather": hide_material(style.get("feather", Color(0.90, 0.25, 0.15)), Color.BLACK, Color.BLACK, Color(0.98, 0.9, 0.7), 0.6),
		"eye": eye_material(style.get("iris", Color(1.0, 0.62, 0.12))),
	}
	var bare: bool = not style.has("gloves") and not plain
	for m: MeshInstance3D in Surf.meshes(root):
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			var n := src.resource_name
			var mat: Material
			if n == "skin_arm" and not bare:
				mat = Surf.make("enamel" if kind == "keeper" else "leather", style.get("gloves", skin), -1.0, -1.0, o)
			elif plain and n == "skin_head":
				mat = Surf.make("enamel" if kind == "keeper" else "paint", skin if kind == "keeper" else plate, -1.0, -1.0, o)
			elif n == "metal_boot" and kind != "helmet":
				mat = Surf.make("leather", pal[n], 0.45, 0.0, o)
			elif n == "glow_sole" and kind != "helmet":      # only Jax's boots light up
				mat = Surf.make("rubber", Color(0.62, 0.55, 0.44), -1.0, -1.0, o)
			elif hides.has(n):
				mat = hides[n]
			elif n in SKIN_PARTS:
				mat = hides["skin"]
			elif n == "glass_mask":
				mat = Surf.make("enamel", pal[n], 0.1, 0.1, {"model": true, "wear": 0.0})
			else:
				mat = Models.material_for(src, pal, {})
			m.set_surface_override_material(i, mat)

static var _hides := {}

## Skin, fur or feathers: the same living surface that Jax has, in other colours.
static func hide_material(c: Color, belly: Color, spots: Color, fin: Color, rough := 0.52) -> ShaderMaterial:
	var key := c.to_html() + belly.to_html() + spots.to_html() + fin.to_html() + str(rough)
	if not _hides.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		var look := {"albedo": c, "belly_color": belly, "spot_color": spots, "fin_color": fin, "skin_mode": 1.0, "roughness_v": rough,
			"specular_v": 0.4, "rim_amount": 0.35,
			"pores": Surf.texture("skin")}
		for p in look:
			m.set_shader_parameter(p, look[p])
		_hides[key] = m
	return _hides[key]

## Nodes that follow the bones, for weapons and packs, placed for this body rather than Jax's.
func _hang_points(h: Humanoid, palm: Vector3, _style: Dictionary) -> void:
	var at := func(b: String) -> Vector3: return skel.get_bone_global_rest(bone[b]).origin
	h.hips = _attach("hips", Transform3D(Basis(), at.call("hips")))
	h.torso = _attach("spine", Transform3D(Basis(), at.call("hips")))
	h.head = _attach("head", Transform3D(Basis(), at.call("head")))
	for s in [1.0, -1.0]:
		var side := "_r" if s > 0 else "_l"
		var arm := _attach("upper_arm" + side, Transform3D(Basis(Vector3.BACK, deg_to_rad(45.0 * s)), at.call("upper_arm" + side)))
		var hand := _attach("hand" + side, Transform3D(Basis(Vector3.BACK, deg_to_rad(45.0 * s)), palm * Vector3(s, 1, 1)))
		var leg := _attach("thigh" + side, Transform3D(Basis(), at.call("thigh" + side)))
		if s > 0:
			h.arm_r = arm
			h.hand_r = hand
			h.leg_r = leg
		else:
			h.arm_l = arm
			h.hand_l = hand
			h.leg_l = leg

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
	_close = every <= 2
	_skip += 1
	if _skip < every:
		return
	_skip = 0
	var step := _owed
	_owed = 0.0
	_update_pose(minf(step, 0.25), h)
	var open := absf(sin(h._talk_t * 9.0)) * 0.9 if h.talking else 0.0
	for m in _mouths:
		m.set_blend_shape_value(0, open)

## Wide people hold their arms wide, eyelids sit as the mood has them, and tails sway.
func _shape_pose(delta: float, h: Humanoid) -> void:
	for s in [1.0, -1.0]:
		var side := "_r" if s > 0 else "_l"
		_premul(bone["upper_arm" + side], Quaternion(Vector3.BACK, _splay * s * (1.0 - _aim_w * 0.7)))
		_premul(bone["forearm" + side], Quaternion(Vector3.BACK, -_splay * 0.7 * s * (1.0 - _aim_w)))
		_premul(bone["lid" + side], Quaternion(Vector3.RIGHT, _mood))
	var pace := clampf(h.speed / 4.0, 0.0, 1.0)
	_premul(bone["tail"], Quaternion(Vector3.UP, sin(_idle_t * lerpf(1.3, 7.0, pace)) * lerpf(0.16, 0.30, pace)) * Quaternion(Vector3.RIGHT,
		sin(_idle_t * 0.9) * 0.06 + 0.25 * pace))
	var still := h.speed < 0.3 and h.grounded and not h.aiming and h._attack_t < 0.0 and h.pose == ""
	_stance_w = move_toward(_stance_w, 1.0 if still and _stance != "" else 0.0, delta * 2.4)

## Hands on hips, thumbs in the belt, a chin to stroke: where each hand rests when there is nothing else to do with it.
func _late_pose(_h: Humanoid) -> void:
	if _stance_w < 0.01:
		return
	var w: Vector4 = FRAMES[frame]["waist"]
	var c: Vector2 = FRAMES[frame]["chest"]
	var k := smoothstep(0.0, 1.0, _stance_w)
	var free := k * (1.0 - _talk_w)
	var fist := 0.13 * float(FRAMES[frame]["hand"])
	var r: float = skel.get_bone_global_rest(bone["forearm_r"]).origin.distance_to(skel.get_bone_global_rest(bone["hand_r"]).origin) * 0.30
	match _stance:
		"hips":
			_rest_hand("r", Vector3(w.y + fist, w.x + fist * 0.7, 0.02), Vector3(1, -0.1, -0.5), free)
			_rest_hand("l", Vector3(-w.y - fist, w.x + fist * 0.7, 0.02), Vector3(-1, -0.1, -0.5), k)
		"hip":
			_rest_hand("l", Vector3(-w.y - fist, w.x + fist * 0.7, 0.02), Vector3(-1, -0.1, -0.5), k)
		"belly":
			_rest_hand("r", Vector3(w.y * 0.62, w.x + 0.05, w.z + r * 0.15), Vector3(1, -0.4, -0.2), free)
			_rest_hand("l", Vector3(-w.y * 0.62, w.x + 0.05, w.z + r * 0.15), Vector3(-1, -0.4, -0.2), k)
		"back":
			_rest_hand("r", Vector3(w.y * 0.5, w.x - 0.02, -w.w - r * 0.5), Vector3(1, -0.1, -0.6), free)
			_rest_hand("l", Vector3(-w.y * 0.5, w.x - 0.02, -w.w - r * 0.5), Vector3(-1, -0.1, -0.6), k)
		"chin":
			var j := _head_place() * Vector3(0.05, -0.30, 0.34)
			_rest_hand("r", Vector3(j.x + r * 0.2, minf(j.y, c.x + 0.12), maxf(c.y + r * 0.9, 0.0)), Vector3(0.55, -1, 0.1), free)
			_rest_hand("l", Vector3(w.y * 0.05, lerpf(w.x, c.x, 0.25), c.y + r * 0.55), Vector3(-1, -0.7, 0), free)
		"fold":
			_rest_hand("r", Vector3(-w.y * 0.35, lerpf(w.x, c.x, 0.62), c.y + r * 0.45), Vector3(1, -0.7, 0.1), free)
			_rest_hand("l", Vector3(w.y * 0.35, lerpf(w.x, c.x, 0.40), c.y + r * 0.95), Vector3(-1, -0.7, 0.1), free)

## Bends an arm so that its wrist meets `goal` (in rest pose, breathing with the chest), with the elbow out towards `out`.
func _rest_hand(side: String, goal: Vector3, out: Vector3, w: float) -> void:
	if w < 0.01:
		return
	var ua: int = bone["upper_arm_" + side]
	var fa: int = bone["forearm_" + side]
	var ha: int = bone["hand_" + side]
	var ch: int = bone["chest"]
	var with := skel.get_bone_global_pose(ch) * skel.get_bone_global_rest(ch).affine_inverse()
	var s := skel.get_bone_global_pose(ua).origin
	var to := with * goal - s
	var r0 := skel.get_bone_global_rest(ua).origin
	var r1 := skel.get_bone_global_rest(fa).origin
	var r2 := skel.get_bone_global_rest(ha).origin
	var l1 := r0.distance_to(r1)
	var l2 := r1.distance_to(r2)
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.004)
	to = to.normalized()
	out = with.basis * out
	out = (out - to * out.dot(to)).normalized()
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var elbow := s + (to * cos(a) + out * sin(a)) * l1
	var wrist := s + to * d
	var hand := skel.get_bone_pose_rotation(ha)
	var u1 := (elbow - s).normalized()
	var u2 := (wrist - elbow).normalized()
	var sx := 1.0 if side == "r" else -1.0
	var rest_u := Vector3(0.70711 * sx, -0.70711, 0)
	var bend0 := rest_u.cross(Vector3.BACK)
	var bend := u1.cross(u2)
	if bend.length() < 0.01:
		return
	bend = bend.normalized()
	var turn := _frame(u1, bend) * _frame(rest_u, bend0).inverse()
	_turn(ua, s, turn, w)
	_turn(fa, elbow, _frame(u2, bend) * _frame(rest_u, bend0).inverse(), w)
	skel.set_bone_pose_rotation(ha, hand)
