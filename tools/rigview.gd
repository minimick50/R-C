extends Node3D
## Dev-only: a sculpted figure from several sides. Args: who tag [mode] [close]
## mode: rest, bend (elbows and knees), face (close on the head)
const People = preload("res://scripts/people.gd")
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	var args := OS.get_cmdline_user_args()
	var who: String = args[0]
	var mode: String = args[2] if args.size() > 2 else "rest"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.62, 0.78)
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
	sun.rotation_degrees = Vector3(-42, 205, 0)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.directional_shadow_max_distance = 20.0
	add_child(sun)
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -50, 0))
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_.mesh = pm
	floor_.material_override = preload("res://scripts/toon.gd").mat(Color(0.42, 0.58, 0.3), false)
	add_child(floor_)
	var list := who.split(",")
	var rigs: Array = []
	for i in list.size():
		var h := Node3D.new()
		h.position.x = (i - (list.size() - 1) * 0.5) * 1.5
		add_child(h)
		var r = People.make(h, list[i])
		rigs.append(r)
		r.mat.set_shader_parameter("can_fade", false)
		if mode == "bend":
			r.joint("arm_r").rotation = Vector3(0.9, 0, 0.2)
			r.joint("fore_r").rotation.x = 1.1
			r.joint("arm_l").rotation = Vector3(-0.7, 0, -0.2)
			r.joint("fore_l").rotation.x = 0.9
			r.joint("leg_r").rotation.x = -0.6
			r.joint("shin_r").rotation.x = -0.9
			r.joint("leg_l").rotation.x = 0.8
			r.joint("shin_l").rotation.x = -0.4
			if r.has_joint("tail"):
				r.joint("tail").rotation.x = -0.4
		else:
			r.joint("arm_r").rotation.z = 0.15
			r.joint("arm_l").rotation.z = -0.15
	var cam := Camera3D.new()
	cam.fov = 32.0
	add_child(cam)
	cam.make_current()
	var views := [[PI, 0.12], [PI - 0.75, 0.12], [PI * 0.5, 0.1], [0.35, 0.2]]
	var focus := Vector3(0, 1.08, 0)
	var dist := 4.4
	if mode == "face":
		focus = Vector3(0, 1.68, 0)
		dist = 1.75
		views = [[PI, 0.05], [PI - 0.6, 0.05], [PI * 0.5, 0.05], [0.35, 0.2]]
	if list.size() > 1:
		views = [[PI, 0.1], [0.0, 0.1]]
		dist = 3.2 + list.size() * 1.55
	if args.size() > 3:
		dist = float(args[3])
	if args.size() > 4:
		focus.y = float(args[4])
	var out: Image = null
	for i in views.size():
		var yaw: float = views[i][0]
		cam.global_position = focus + Vector3(sin(yaw), views[i][1], cos(yaw)) * dist
		cam.look_at(focus)
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		if out == null:
			out = Image.create(im.get_width() * views.size(), im.get_height(), false, Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * im.get_width(), 0))
	out.save_png(OUT + "rig_" + args[1] + ".png")
	get_tree().quit()
