extends RefCounted
## Compiles every shader of the game, which the headless tests never do: each on a card of its own, drawn once. Any SHADER ERROR in the log is a fault.
func run(L) -> void:
	L.get_window().size = Vector2i(320, 180)
	var root := Node3D.new()
	L.get_tree().root.add_child(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, 0, 12)
	cam.make_current()
	var n := 0
	for f in DirAccess.get_files_at("res://shaders"):
		if not f.ends_with(".gdshader"): continue
		var sh := load("res://shaders/" + f) as Shader
		n += 1
		match sh.get_mode():
			Shader.MODE_SPATIAL:
				var m := MeshInstance3D.new()
				m.mesh = QuadMesh.new()
				var mat := ShaderMaterial.new()
				mat.shader = sh
				m.material_override = mat
				m.position = Vector3(n % 9 - 4, n / 9 - 3, 0)
				root.add_child(m)
			Shader.MODE_CANVAS_ITEM:
				var c := ColorRect.new()
				c.size = Vector2(20, 20)
				c.position = Vector2(n * 5, 0)
				var mat := ShaderMaterial.new()
				mat.shader = sh
				c.material = mat
				L.get_tree().root.add_child(c)
			_:
				var mat := ShaderMaterial.new()
				mat.shader = sh
				var s := Sky.new()
				s.sky_material = mat
				var e := WorldEnvironment.new()
				e.environment = Environment.new()
				e.environment.sky = s
				e.environment.background_mode = Environment.BG_SKY
				root.add_child(e)
	for k in 6:
		await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
	print("SHADERS compiled: ", n)
