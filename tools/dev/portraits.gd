extends RefCounted
## Takes the pictures for the rogues' gallery: every robot, beast and boss on its own, on nothing, for tools/dev/portraits.py to
## trim.  Run through _look.gd; CC_WHO picks a few by name.

const FOES := ["scrapper", "hornet", "trooper", "bruiser", "rimeback", "duneborer", "aegis", "magmite", "golem", "bulwark", "duskhound", "boxer", "stamper", "paperwing", "goose", "skittle", "jack"]
const BOSSES := ["excavator", "warden", "korr", "juggernaut", "magmaw", "ascendant", "titan", "executor", "liquidator", "receiver", "thunderhead", "sorter", "wheel"]

func _boss(id: String) -> Node3D:
	match id:
		"excavator": return Boss.new()
		"warden": return Warden.new()
		"korr": return Korr.new()
		"juggernaut": return Juggernaut.new()
		"magmaw": return Magmaw.new()
		"ascendant": return Ascendant.new()
		"titan": return ForgeTitan.new()
		"executor": return Executor.new()
		"liquidator": return Liquidator.new()
		"receiver": return Receiver.new()
		"thunderhead": return Thunderhead.new()
		"sorter": return GrandSorter.new()
	return FortuneWheel.new()

## Barriers are left out: on a card they are only a murky ball in front of the face.
func _shield(n: GeometryInstance3D) -> bool:
	var m = n.material_override if n.material_override else (n.mesh.surface_get_material(0) if n is MeshInstance3D and n.mesh and n.mesh.get_surface_count() > 0 else null)
	return m is ShaderMaterial and m.shader and m.shader.resource_path.get_file() == "shield.gdshader"

func run(L) -> void:
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	L.get_window().size = Vector2i(900, 900)
	var who: PackedStringArray = OS.get_environment("CC_WHO").split(",", false)
	for id in (Array(who) if who.size() > 0 else FOES + BOSSES):
		var s = await L.arena(Vector3(0, 0, 7) if id in FOES else Vector3(0, 0, 18))
		var before := {}
		for n in s.find_children("*", "", true, false): before[n.get_instance_id()] = true
		var b: Node3D
		if id in FOES:
			b = Enemy.create(id, Vector3(0, 3.0 if id in ["hornet", "paperwing"] else 0.1, 0))
			s.add_child(b)
			b.active = true
			b._attack_cd = 60.0
			await L.wait(0.7 if id != "boxer" else 1.4)
			b.set_physics_process(false)
			b.velocity = Vector3.ZERO
			if id == "duneborer":
				b.burrowed = false
				b._fin.visible = false
				b._model.visible = true
				b._model.position = Vector3.ZERO
		else:
			b = _boss(id)
			b.arena_center = Vector3.ZERO
			if "floor_y" in b: b.floor_y = 0.0
			if id != "wheel" and "arena_radius" in b: b.arena_radius = 24.0
			if "lake_radius" in b: b.lake_radius = 6.0
			s.add_child(b)
			if id == "warden":
				b._core.global_position = Vector3(0, 2.2, 0)
				b.spawn_hands()
			await L.wait(1.4)
			b.set_physics_process(false)
			b.set_process(false)
		var box := AABB()
		for n in s.find_children("*", "", true, false):
			if before.has(n.get_instance_id()):
				if n is GeometryInstance3D or n is CanvasLayer: n.visible = false
			elif n is GeometryInstance3D and (_shield(n) or n.global_position.y > 60.0 or not (n is MeshInstance3D or b.is_ancestor_of(n)) or (id in FOES and not b.is_ancestor_of(n))):
				n.visible = false
			elif n is Humanoid and id in ["korr"] + FOES:
				box = box.expand(n.global_transform * Vector3(0, n.tall, 0))      # a head is measured where it was made, not where it is worn
			elif n is MeshInstance3D and n.is_visible_in_tree() and n.mesh:
				var a: AABB = n.global_transform * n.get_aabb()
				if a.size.length() < 60.0:
					box = a if box.size == Vector3.ZERO else box.merge(a)
		for n in s.find_children("*", "WorldEnvironment", true, false):
			n.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
			n.environment.background_mode = Environment.BG_CLEAR_COLOR
			n.environment.glow_enabled = false
			n.environment.ambient_light_energy = 1.25
			n.environment.fog_enabled = false
		L.get_viewport().transparent_bg = true
		var c := box.get_center()
		var r := box.size.length() * 0.5
		var face: float = b._model.rotation.y if id in FOES else 0.0
		var from := c + (Vector3(-0.52, 0.2, 0.84) if id != "wheel" else Vector3(-0.3, 0.05, 0.95)).rotated(Vector3.UP, face).normalized() * r / tan(deg_to_rad(15.0)) * 1.02
		await L.cam("", from, c, 30.0, false)
		await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = L.get_viewport().get_texture().get_image()
		img.save_png(OS.get_environment("CC_SHOTS") + "/rogue_%s.png" % id)
		print("PORTRAIT ", id, " box ", box.size, " alpha ", img.detect_alpha())
