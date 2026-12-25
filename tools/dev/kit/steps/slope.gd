extends RefCounted
## Jax and Bo walking and running up and down slopes, and standing across one, seen from the side. CC_OFF=1: without feet that follow the ground.
func run(L) -> void:
	L.get_window().size = Vector2i(1900, 420)
	var s = await L.arena(Vector3(0, 0, 60))
	L.hide_ui()
	var all := []
	var i := 0
	for q in [["hero", 30.0, 0.0], ["hero", -30.0, 0.0], ["Bo", 25.0, 0.0], ["Bo", -25.0, 0.0], ["hero", 25.0, PI * 0.5], ["Bo", 25.0, PI * 0.5], ["hero", 99.0, PI]]:
		var b := StaticBody3D.new()
		s.add_child(b)
		b.position = Vector3(0, 1.0, (i - 3) * 2.5)
		var m := Vector3(2.0, 0.3, 2.3)
		var grey := Build.mat(Color(0.6, 0.6, 0.65), 0.8)
		if q[1] == 99.0:
			for k in [[-0.6, -0.15], [0.6, -0.45]]:
				Build.collider_box(b, Vector3(2, 0.3, 1.2), Vector3(0, k[1], k[0]))
				Build.box(b, Vector3(2, 0.3, 1.2), grey, Vector3(0, k[1], k[0]))
		else:
			b.rotation.x = deg_to_rad(q[1])
			Build.collider_box(b, m, Vector3(0, -0.15, 0))
			Build.box(b, m, grey, Vector3(0, -0.15, 0))
		var h := Humanoid.new()
		s.add_child(h)
		h.build({"hero": true} if q[0] == "hero" else Cast.style(q[0], {}))
		h.position = b.position
		h.rotation.y = q[2]
		h.plants = OS.get_environment("CC_OFF") == ""
		all.append([h, q])
		i += 1
	for speed: float in [1.4, 7.0]:
		for q in all: q[0].speed = 0.0 if q[1][2] != 0.0 else speed
		for k in 2:
			await L.wait(1.0 + 0.13 * k)
			await L.cam("s2_%d_%d" % [int(speed), k], Vector3(14, 2.6, 0), Vector3(0, 2.0, 0), 24.0)
