class_name BossReveal
extends Node3D
## The first sight of a boss: from its feet up to its full height, with its name, and then from behind Jax, who has to deal with it. Any key cuts
## it short, and nobody sees it twice in one game.

static var wanted := true         # the tests go without
const LINES := {
	"KRELL EXCAVATOR": "It was told to dig. Nobody told it when to stop.", "COMMANDER SILAS KORR": "Krell Consolidated, head of security",
	"THE WARDEN": "Ten thousand years on the same shift", "DIRECTOR VANCE  -  JUGGERNAUT": "Rhys Vance would like a word about your route",
	"MAGMAW  -  BOUND BY A KRELL COLLAR": "It was happy down there until somebody put a collar on it",
	"DIRECTOR VANCE  -  THE ASCENDANT": "He found the crown. It fits.",
	"THE FORGE TITAN": "The Builders' foundry-keeper. It doesn't want this.", "THE EXECUTOR": "Odessa Crane, in person",
	"THE LIQUIDATOR": "Everything must go", "THE RECEIVER": "A bank vault that makes house calls",
	"THE THUNDERHEAD": "There is a storm in there, and it wants to be let out",
	"THE GRAND SORTER": "It files everything. It has a drawer for you.", "THE WHEEL OF FORTUNE": "The house always wins. So far.",
}
var w: EpisodeWorld
var foe: Node3D
var cam: Camera3D
var _skip := false
var _hidden: Array[CanvasItem] = []
var _card: Control
var _wards: Array[MeshInstance3D] = []      # shields, which would hide what there is to see
var _was := false

static func play(world: EpisodeWorld, who: Node3D) -> void:
	var r := BossReveal.new()
	r.w = world
	r.foe = who
	world.add_child(r)
	await r._run()

## Everything waits, and there is a camera of its own.
func _take_over() -> void:
	_was = w._launching
	NPC.tags = false
	w._launching = true
	DialogueUI.open = true
	w.player.controls_enabled = false
	w.player.velocity = Vector3(0, w.player.velocity.y, 0)
	for c in w.hud.get_children():
		if c is CanvasItem and c != w.hud.fade and c.visible:
			c.visible = false
			_hidden.append(c)
	cam = Camera3D.new()
	cam.far = 2500.0
	add_child(cam)

func _give_back() -> void:
	NPC.tags = true
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_card.queue_free()
	w.player.camera.make_current()
	w._launching = _was
	DialogueUI.open = false
	queue_free()

func _run() -> void:
	var him := w.player
	_take_over()
	_name_it()
	var box := _size()
	var tall := clampf(box.size.y, 2.4, 24.0)
	var wide := clampf(maxf(box.size.x, box.size.z) * 0.5, 1.0, 14.0)
	var mid := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var under := PhysicsRayQueryParameters3D.create(mid + Vector3.UP * tall, mid - Vector3.UP, 1)
	if foe is CollisionObject3D:
		under.exclude = [(foe as CollisionObject3D).get_rid()]
	var ground := w.get_world_3d().direct_space_state.intersect_ray(under)
	if not ground.is_empty() and ground["position"].y < mid.y + tall * 0.5:
		mid.y = maxf(mid.y, ground["position"].y)
	var jax := him.global_position
	var to_him := (jax - mid) * Vector3(1, 0, 1)
	var dir := to_him.normalized() if to_him.length() > 0.5 else Vector3.BACK
	him._facing = atan2(-dir.x, -dir.z)
	him.yaw = atan2(dir.x, dir.z)
	him.pitch = 0.06
	var sight := Sight.new(w, mid, maxf(wide + tall + 6.0, 14.0), [foe, him, w.pip])
	var far := wide + clampf(tall * 0.95, 4.0, 18.0)
	var turn := NAN
	for a: float in [0.45, -0.45, 0.9, -0.9, 0.1, 1.5, -1.5]:
		var at := mid + dir.rotated(Vector3.UP, a) * far + Vector3.UP * 1.2
		if sight.roomy(at, 0.7) and sight.clear(at, mid + Vector3.UP * tall * 0.75) and sight.clear(at, mid + Vector3.UP * tall * 0.3):
			turn = a
			break
	Sfx.play("alarm", -7.0, 0.6)
	if not is_nan(turn):
		await _over(2.7, func(k: float):
			var e := smoothstep(0.0, 1.0, k)
			var at := mid + dir.rotated(Vector3.UP, turn * (1.0 - 0.22 * e)) * (far * lerpf(0.86, 1.08, e)) + Vector3.UP * lerpf(0.8, 1.0 + tall * 0.12, e)
			var shake := Vector3(sin(k * 131.0), sin(k * 167.0), 0) * 0.02 * (1.0 - e)
			cam.fov = 52.0
			cam.look_at_from_position(at, mid + Vector3.UP * tall * lerpf(0.10, 0.66, e) + shake))
	# From behind Jax, near enough to where the picture will go on
	var face := him.model.face_at()
	var side := dir.cross(Vector3.UP)
	var back := face + dir * 3.6 + side * 2.1 + Vector3.UP * 0.35
	if not sight.clear(back, face) or not sight.roomy(back, 0.3):
		back = him.camera.global_position
	await _over(1.5, func(k: float):
		cam.fov = lerpf(58.0, 62.0, k)
		cam.look_at_from_position(back + dir * 0.25 * k, mid + Vector3.UP * tall * 0.5))
	for m in _wards:
		if is_instance_valid(m):
			m.visible = true
	_give_back()

func _exit_tree() -> void:
	DialogueUI.open = false
	NPC.tags = true

func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		_skip = true
		get_viewport().set_input_as_handled()

func _over(seconds: float, each: Callable) -> void:
	var t := 0.0
	while t < seconds and not _skip:
		t += minf(get_process_delta_time(), 0.1)
		each.call(minf(t / seconds, 1.0))
		cam.current = true
		await get_tree().process_frame

## How large it is, without its lights, shields and smoke.
func _size() -> AABB:
	var out := AABB()
	for v: Node in foe.find_children("*", "MeshInstance3D", true, false):
		var m := v as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader == preload("res://shaders/shield.gdshader"):
			_wards.append(m)
			m.visible = false
			continue
		var box := m.global_transform * m.get_aabb()
		if box.size.length() < 60.0:
			out = box if out.size == Vector3.ZERO else out.merge(box)
	return out if out.size != Vector3.ZERO else AABB(foe.global_position - Vector3(1, 0, 1), Vector3(2, 3, 2))

func _name_it() -> void:
	var whole: String = foe.get("display_name")
	var parts := whole.split("  -  ")
	_title(parts[parts.size() - 1] if parts[0].begins_with("DIRECTOR") else parts[0], LINES.get(whole, ""), UI.ORANGE)

## A name along the bottom, underlined, and a line about it.
func _title(called: String, about: String, tint: Color, above := "") -> void:
	_card = Control.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.hud.add_child(_card)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.position += Vector2(84, -190)
	box.add_theme_constant_override("separation", 2)
	_card.add_child(box)
	if above != "":
		var over := UI.label(above, 24, tint.lerp(UI.CREAM, 0.25), UI.title_font)
		over.add_theme_constant_override("outline_size", 8)
		over.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.12, 0.9))
		box.add_child(over)
		box.position.y -= 34
	var name_ := UI.label(called, 66, UI.CREAM, UI.title_font)
	name_.add_theme_constant_override("outline_size", 14)
	name_.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.12, 0.9))
	box.add_child(name_)
	var bar := ColorRect.new()
	bar.color = tint
	bar.custom_minimum_size = Vector2(0, 5)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(bar)
	var line := UI.label(about, 25, UI.CREAM)
	line.add_theme_constant_override("outline_size", 8)
	line.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.12, 0.9))
	box.add_child(line)
	box.modulate.a = 0.0
	var t := create_tween()
	t.tween_interval(0.35)
	t.tween_property(box, "modulate:a", 1.0, 0.25)
	t.parallel().tween_property(box, "position:x", box.position.x, 0.5).from(box.position.x - 90.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(bar, "custom_minimum_size:x", 520.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
