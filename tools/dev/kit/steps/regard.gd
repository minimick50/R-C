extends RefCounted
## Six people in a row looking at one thing, which goes from place to place: CC_WHO names them. First straight ahead, then as soon as it has moved
## (eyes only), then when the heads have followed; and last, all of them walking, from the side.
func run(L) -> void:
	L.get_window().size = Vector2i(1500, 560)
	var s = await L.arena(Vector3(0, 0, 60))
	L.hide_ui()
	var all := []
	var who := (OS.get_environment("CC_WHO") if OS.get_environment("CC_WHO") else "hero,Nettie,Bo,Dez,Clementine Postle,Rook Adeyemi").split(",")
	for i in who.size():
		var h := Humanoid.new()
		s.add_child(h)
		h.build({"hero": true} if who[i] == "hero" else Cast.style(who[i], {}))
		h.position = Vector3((i - (who.size() - 1) * 0.5) * 1.35, 0, 0)
		all.append(h)
	var at := Node3D.new()
	s.add_child(at)
	for h in all: h.watching = at
	var from := Vector3(0, 1.6, 7.0)
	for spot in [["ahead", Vector3(0, 1.0, 30)], ["left", Vector3(-9, 1.0, 5)], ["right", Vector3(9, 1.0, 5)], ["up", Vector3(0, 9, 9)]]:
		at.position = spot[1]
		if spot[0] in ["left"]:
			await L.wait(0.12)
			await L.cam("%s_eyes" % spot[0], from, Vector3(0, 1.25, 0), 30.0)
		await L.wait(1.4)
		await L.cam(spot[0], from, Vector3(0, 1.25, 0), 30.0)
		await L.wait(0.1)
	for h in all:
		h.watching = null
		h.rotation.y = PI * 0.5
		h.speed = h.stroll()
	await L.wait(1.2)
	for k in 3:
		await L.cam("walk_%d" % k, from, Vector3(0, 1.1, 0), 30.0)
		await L.wait(0.22)
