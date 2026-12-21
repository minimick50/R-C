extends Node3D
## Dev-only: a grid of gear, two angles each. Args: a,b,c tag [size]
const Gear = preload("res://scripts/gear.gd")
func _ready():
	var args := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.62, 0.72)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.7, 0.88)
	e.ambient_light_energy = 0.3
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.06
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 0.78
	sun.rotation_degrees = Vector3(-42, 40, 0)
	add_child(sun)
	var items: PackedStringArray = args[0].split(",")
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.make_current()
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -500, 0))
	var cells: Array = []
	for it in items:
		var n := Node3D.new()
		add_child(n)
		var mi = Gear.make(n, it)
		mi.material_override.set_shader_parameter("can_fade", false)
		var bb: AABB = mi.get_aabb()
		var c := bb.get_center()
		var d := bb.size.length() * 1.75
		for v in [Vector3(1.0, 0.35, -0.55), Vector3(-0.75, 0.55, 0.8)]:
			cam.global_position = c + v.normalized() * d
			cam.look_at(c)
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			cells.append(im)
		n.queue_free()
		await get_tree().process_frame
	var cols := 4
	var w: int = cells[0].get_width()
	var h: int = cells[0].get_height()
	var rows := int(ceil(cells.size() / float(cols)))
	var out := Image.create(w * cols, h * rows, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		out.blit_rect(cells[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	out.save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/gear_" + args[1] + ".png")
	get_tree().quit()
