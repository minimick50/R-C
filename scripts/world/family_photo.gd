class_name FamilyPhoto
extends BossReveal
## Rina said she would take a picture, and she does: everybody Jax has met on the way stands in front of the horses. What the camera sees at the flash is
## kept, for the end of the game and for the wall of the Tuppence.

const KEPT := "user://family_photo.jpg"
## Who comes, by rows from the front, left to right as the camera sees them. "" is Jax, "pip" is Pip, and those of the fair wear what they have on.
const ROWS := [
	["Mags", "Zara Okafor", "jubilee/wren", "pip", "", "jubilee/rina", "Tove Lindqvist", "Neeko"],
	["Kito", "Nana Vega", "Marisol", "jubilee/korr", "Hollis Brand", "Tilly", "Dex Marrow"],
	["Haldis Brekke", "Rook Adeyemi", "Dr. Ilsa Varn", "Rook Hallam", "keeper", "Clementine Postle", "Neve Oduya", "Aunt Bettany"],
]
const STEP := [0.0, 0.55, 1.2]
const APART := 1.08

var _folk: Array[Humanoid] = []
var _put_by: Array = []
var _eye: Node3D
var _white: ColorRect

static func take(world: EpisodeWorld, before: Node3D, towards: Vector3) -> ImageTexture:
	var f := FamilyPhoto.new()
	f.w = world
	world.add_child(f)
	return await f._pose(before, towards)

## The picture from the last time, or null.
static func kept() -> Texture2D:
	if not FileAccess.file_exists(KEPT):
		return null
	var im := Image.load_from_file(KEPT)
	return ImageTexture.create_from_image(im) if im else null

func _pose(before: Node3D, towards: Vector3) -> ImageTexture:
	var him := w.player
	await w.hud.fade_to(1.0, 0.7).finished
	_take_over()
	_card = Control.new()
	add_child(_card)
	var way := towards - before.global_position
	way.y = 0.0
	way = _best_side(before.global_position, way.normalized())
	var side := way.cross(Vector3.UP)
	var mid := before.global_position + way * 11.6
	mid.y = Terrain.height_at(mid.x, mid.z)
	var turn := atan2(way.x, way.z)
	_eye = Node3D.new()
	add_child(_eye)
	_eye.global_position = mid + way * 10.0 + Vector3.UP * 2.0
	_clear_the_way(mid, way)
	_steps(mid, way, turn)
	for r in ROWS.size():
		var row: Array = ROWS[r]
		for i in row.size():
			var x: float = (i - (row.size() - 1) * 0.5) * APART
			var at: Vector3 = mid - way * (r * 1.15 + absf(x) * -0.05) - side * x + Vector3.UP * STEP[r]
			_stand(row[i], at, turn - x * 0.05)
	him.set_physics_process(false)
	w.hud.fade_to(0.0, 1.0)
	var look := mid + Vector3.UP * 1.95
	var slow := func(from: float, to: float) -> Callable:
		return func(k: float):
			cam.fov = 40.0
			cam.look_at_from_position(mid + way * lerpf(from, to, k) + side * lerpf(1.0, 0.0,
				smoothstep(0.0, 1.0, (from - lerpf(from, to, k)) / 2.4 + (12.6 - from) / 2.4)) + Vector3.UP * 2.7, look)
	await _over(1.2, slow.call(12.6, 12.2))
	for line in [["Rina", "Everybody in? Squeeze up. Korr, you can smile. Nobody's going to report you.", 3.6], ["Silas Korr", "This is the smile.", 2.0],
			["Rina", "Timer's on! Look at the little light. Three... two...", 2.8]]:
		w.hud.show_subtitle(line[0], line[1])
		var d: float = _far()
		await _over(line[2], slow.call(d, d - 0.13 * line[2]))
	w.hud.show_subtitle("Pip", "Everybody say PARCEL!")
	for h in _folk:
		h.talking = true
		if h.look.get("mood", "") != "stern":
			h.cheer()
	him.model.pose = "show"
	him.model.talking = true
	_skip = false
	await _over(1.15, slow.call(_far(), _far() - 0.1))
	w.hud.subtitle_panel.visible = false
	him.model.talking = false
	await get_tree().process_frame
	var shot: Image = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		shot = get_viewport().get_texture().get_image()
	_flash()
	Sfx.play("ui_confirm", -2.0, 1.7)
	Sfx.play("ui_tick", 0.0, 0.7)
	await get_tree().create_timer(0.9).timeout
	await w.hud.fade_to(1.0, 0.5).finished
	_undo()
	return _keep(shot)

## The side of it from where nothing stands between the camera and them, a lamp post for instance.
func _best_side(centre: Vector3, wish: Vector3) -> Vector3:
	var but: Array[Node] = [w.player, w.pip]
	but.append_array(get_tree().get_nodes_in_group("npc"))
	var best := wish
	var least := 1e9
	for a: float in [0.0, 0.12, -0.12, 0.25, -0.25, 0.4, -0.4, 0.55, -0.55, 0.75, -0.75, 0.95, -0.95, 1.2, -1.2, 1.5, -1.5]:
		var way := wish.rotated(Vector3.UP, a)
		var mid := centre + way * 11.6
		mid.y = Terrain.height_at(mid.x, mid.z)
		var side := way.cross(Vector3.UP)
		var sight := Sight.new(w, mid + way * 5.0, 9.0, but)
		var bad := absf(a) * 2.0
		for far: float in [12.6, 9.4]:
			for i in 35:
				if not sight.clear(mid + way * far + Vector3.UP * 2.7, mid + side * (i - 17) * 0.28 + Vector3.UP * 1.3):
					bad += 2.0
		for x: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
			var here := mid + side * x
			if absf(Terrain.height_at(here.x, here.z) - mid.y) > 0.25 or not sight.roomy(here + Vector3.UP * 0.9,
					0.5) or not sight.roomy(here - way * 2.0 + Vector3.UP * 1.4, 0.5):
				bad += 4.0
		if bad < least:
			least = bad
			best = way
	print_verbose("the photo is taken from ", rad_to_deg(wish.signed_angle_to(best, Vector3.UP)), " degrees, ", least)
	return best

func _far() -> float:
	var d := cam.global_position - _eye.global_position
	d.y = 0.0
	return 10.0 + d.length() * (1.0 if d.dot(cam.global_basis.z) > 0.0 else -1.0)

## Whoever is about here already would be in the way.
func _clear_the_way(mid: Vector3, way: Vector3) -> void:
	if Townsfolk.here and Townsfolk.here.visible:
		Townsfolk.here.visible = false
		_put_by.append(Townsfolk.here)
	for n in get_tree().get_nodes_in_group("npc"):
		var q := (n as Node3D).global_position - mid
		if n.visible and Vector2(q.x, q.z).length() < 16.0 and q.dot(way) > -6.0:
			n.visible = false
			_put_by.append(n)
	if w.pip and w.pip.visible:
		w.pip.visible = false
		_put_by.append(w.pip)

## Planks to stand on, so that nobody is only a pair of ears.
func _steps(mid: Vector3, way: Vector3, turn: float) -> void:
	for r in [1, 2]:
		var b := Build.box(self, Vector3(9.2, STEP[r], 1.2), Surf.make("wood", Color(0.62, 0.42, 0.26)), Vector3.ZERO)
		b.global_position = mid - way * r * 1.15 + Vector3.UP * STEP[r] * 0.5
		b.rotation.y = turn
		var edge := Build.box(self, Vector3(9.3, 0.09, 0.1), Surf.make("wood", Color(0.86, 0.24, 0.2)), Vector3.ZERO)
		edge.global_position = mid - way * (r * 1.15 - 0.6) + Vector3.UP * (STEP[r] - 0.03)
		edge.rotation.y = turn

func _stand(who: String, at: Vector3, turn: float) -> void:
	if who == "":
		var him := w.player
		him.global_position = at
		him.velocity = Vector3.ZERO
		him._facing = turn
		him.model.rotation.y = turn
		him.model.speed = 0.0
		him.put_weapon_away(true)
		him.model.watching = _eye
		return
	if who == "pip":
		var p := Pip.new()
		add_child(p)
		p.set_physics_process(false)
		p.perch = at
		p.position = at
		p.rotation.y = turn
		p.feel(Pip.Mood.HAPPY, 60.0)
		return
	var h := Humanoid.new()
	add_child(h)
	if who.begins_with("jubilee/"):
		h.build((w.get("npcs")[who.trim_prefix("jubilee/")] as NPC).model.look.duplicate())
	elif who == "keeper":
		h.build(Cast.style("Lull", {"keeper": true, "glow": Color(0.4, 0.95, 0.85), "scale": 0.95}))
	else:
		h.build(Cast.style(who, {}))
	h.global_position = at
	h.rotation.y = turn
	h.watching = _eye
	h.plants = false
	_folk.append(h)
	if who == "jubilee/korr":
		_balloon(h)

## It is evidence.
func _balloon(h: Humanoid) -> void:
	var b := Build.pivot(h, Vector3(0.62, 3.05, -0.1))
	Build.sphere(b, 0.36, Build.mat(Color(0.92, 0.2, 0.22), 0.25, 0.0, 0.0, "enamel"), Vector3.ZERO, Vector3(1.0, 1.2, 1.0), 24)
	Build.cyl(b, 0.05, 0.08, Build.mat(Color(0.8, 0.14, 0.16), 0.4), Vector3(0, -0.45, 0), Vector3.ZERO, 0.02, 10)
	Build.cyl(b, 0.008, 2.0, Build.plain(Color(0.95, 0.94, 0.9), 0.8), Vector3(0.0, -1.45, 0), Vector3.ZERO, 0.008, 5)

func _flash() -> void:
	var on := CanvasLayer.new()
	on.layer = 40
	add_child(on)
	_white = ColorRect.new()
	_white.color = Color.WHITE
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	on.add_child(_white)
	_white.create_tween().tween_property(_white, "color:a", 0.0, 0.8).set_ease(Tween.EASE_IN)

func _undo() -> void:
	for n in _put_by:
		if is_instance_valid(n):
			n.visible = true
	w.player.model.pose = ""
	w.player.model.watching = null
	w.player.put_weapon_away(false)
	w.player.set_physics_process(true)
	w.player.snap_camera_behind()
	_give_back()

func _keep(shot: Image) -> ImageTexture:
	if shot == null or shot.is_empty():
		return null
	# As wide as a postcard, whatever the screen, and without all that ground in front of them
	var wide := mini(shot.get_width(), int(shot.get_height() * 16.0 / 9.0)) * 0.8
	var high := wide * 9.0 / 16.0
	var out := shot.get_region(Rect2i(int((shot.get_width() - wide) * 0.5), int((shot.get_height() - high) * 0.28), int(wide), int(high)))
	out.convert(Image.FORMAT_RGB8)
	if out.get_width() > 1600:
		out.resize(1600, 900, Image.INTERPOLATE_LANCZOS)
	out.save_jpg(KEPT, 0.92)
	return ImageTexture.create_from_image(out)
