extends Node3D
## Dev-only: shows Blender models from three sides. Args: name model:color[,model:color...] [dist]
const Toon = preload("res://scripts/toon.gd")
func _ready():
	var args := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.7, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.7)
	e.ambient_light_energy = 0.5
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var holder := Node3D.new()
	add_child(holder)
	for part in args[1].split(","):
		var bits := part.split(":")
		var c := Color.html(bits[1]) if bits.size() > 1 else Color(0.8, 0.8, 0.8)
		Toon.add(holder, Toon.model(bits[0]), c, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false).visibility_range_end = 0.0
	var aabb := AABB()
	var first := true
	for ch in holder.get_children():
		var bb: AABB = ch.get_aabb()
		aabb = bb if first else aabb.merge(bb)
		first = false
	var centre := aabb.get_center()
	var dist := float(args[2]) if args.size() > 2 else aabb.size.length() * 1.3
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var imgs: Array = []
	for yaw in [0.6, 2.2, -1.57]:
		cam.global_position = centre + Vector3(sin(yaw), 0.35, cos(yaw)) * dist
		cam.look_at(centre)
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		imgs.append(get_viewport().get_texture().get_image())
	var out := Image.create(1920, 360, false, Image.FORMAT_RGBA8)
	for i in 3:
		var im: Image = imgs[i]
		im.convert(Image.FORMAT_RGBA8)
		im.resize(640, 360)
		out.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(i * 640, 0))
	out.save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/mv_" + args[0] + ".png")
	get_tree().quit()
