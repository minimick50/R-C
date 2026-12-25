extends RefCounted
# the danger marks side by side at different moments, from Jax's height
func run(L) -> void:
	L.get_window().size = Vector2i(1280, 560)
	var s = await L.arena(Vector3(0, 0, 14))
	for i in 4:
		var c := Danger.circle(s, Vector3(-9.0 + i * 6.0, 0.06, 2.0), 2.4, [Color(1.0, 0.3, 0.2), Color(1.0, 0.82, 0.3), Color(0.5, 0.9, 1.0), Color(1.0, 0.45, 0.2)][i])
		c.set_instance_shader_parameter("fill", [0.1, 0.45, 0.7, 0.95][i])
	var w := Danger.wave(s, Vector3(-9.0, 0.1, -9.0), Color(1.0, 0.55, 0.2))
	w.scale = Vector3(6.0, 1.4, 6.0)
	var l := Danger.lane(s, Vector3(0, 0.08, -4.0), Vector3(12.0, 0.08, -12.0), 5.0, Color(1.0, 0.3, 0.2))
	l.set_instance_shader_parameter("fill", 0.4)
	var b := Danger.beam(s, 16.0, 0.6, Color(1.0, 0.42, 0.16))
	b.position = Vector3(12.0, 0.6, 0.0)
	b.rotation.y = 1.2
	var d := Danger.beam(s, 16.0, 0.6, Color(1.0, 0.42, 0.16))
	d.position = Vector3(12.0, 0.6, 3.0)
	d.rotation.y = 1.2
	Danger.live(d, false)
	await L.wait(0.6)
	var im = await L.cam("", Vector3(1, 3.6, 13.5), Vector3(1, 0.4, -3), 62.0, false)
	im.save_png("%s/m_0.png" % OS.get_environment("CC_SHOTS"))
