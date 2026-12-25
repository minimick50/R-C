extends RefCounted
## Fires where they burn. CC_WORLD; CC_AT "x,z,away,degrees;..." looks at that place on the ground from so far away; CC_FLAGS comma separated
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(960, 540)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.0, "hud": false, "flags": [id + "_intro", "intro_done"] + Array(OS.get_environment("CC_FLAGS").split(",", false))})
	await L.skip()
	L.hide_ui(true)
	var i := 0
	var spots := []
	if OS.get_environment("CC_AT"):
		for t in OS.get_environment("CC_AT").split(";"):
			var q := t.split_floats(",")
			spots.append([Vector3(q[0], Terrain.height_at(q[0], q[1]), q[1]), q[2], q[3]])
	else:
		for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
			if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader == preload("res://shaders/fire.gdshader") and m.get_index() == 0:
				spots.append([m.global_position, 5.0 * maxf(1.0, m.global_basis.y.length()), 20.0 + spots.size() * 40.0])
	print("FIRES ", id, " ", spots.size(), " ", spots.map(func(s): return (s[0] as Vector3).round()))
	L.get_viewport().disable_3d = false
	for s in spots.slice(0, int(OS.get_environment("CC_MANY")) if OS.get_environment("CC_MANY") else 4):
		var a := deg_to_rad(s[2])
		w.player.global_position = s[0] + Vector3(sin(a), 0.1, cos(a)) * float(s[1]) * 0.5 + Vector3(cos(a), 0, -sin(a)) * 2.0
		await L.wait(0.6)
		var im = await L.cam("", s[0] + Vector3(sin(a), 0.42, cos(a)) * float(s[1]), s[0] + Vector3.UP * 0.7, 55.0, false)
		im.save_png("%s/fire_%s_%d.png" % [OS.get_environment("CC_SHOTS"), id, i])
		i += 1
	print("FIRES done")
