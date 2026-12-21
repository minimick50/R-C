extends Node3D
## A pod of dolphins that now and then races alongside the boat, leaping over the waves.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var cooldown := 40.0
var active := 0.0
var pod: Array = []


func _ready() -> void:
	for i in 3:
		var d := Node3D.new()
		var body := Toon.add(d, Toon.sphere(0.5, 14, 7), Color(0.45, 0.58, 0.72), Vector3.ZERO, Vector3.ZERO, Vector3(0.7, 0.6, 2.2))
		body.name = "Body"
		Toon.add(d, Toon.sphere(0.38, 12, 6), Color(0.92, 0.94, 0.96), Vector3(0, -0.12, -0.1), Vector3.ZERO, Vector3(0.6, 0.4, 1.8), false)
		Toon.add(d, Toon.sphere(0.18, 10, 5), Color(0.45, 0.58, 0.72), Vector3(0, -0.05, -1.25), Vector3.ZERO, Vector3(0.7, 0.6, 1.6))
		var fin := PrismMesh.new()
		fin.size = Vector3(0.5, 0.5, 0.08)
		Toon.add(d, fin, Color(0.4, 0.52, 0.66), Vector3(0, 0.45, 0.15), Vector3(0, 90, 0))
		var tail := PrismMesh.new()
		tail.size = Vector3(0.8, 0.3, 0.08)
		Toon.add(d, tail, Color(0.4, 0.52, 0.66), Vector3(0, 0, 1.25), Vector3(90, 0, 180))
		for side in [-1.0, 1.0]:
			Toon.add(d, Toon.sphere(0.05, 6, 3), Color(0.05, 0.05, 0.08), Vector3(0.22 * side, 0.08, -0.85), Vector3.ZERO, Vector3.ONE, false)
		d.visible = false
		add_child(d)
		pod.append({"node": d, "side": [-1.0, 1.0, 1.0][i] * [4.5, 5.0, 7.5][i], "lead": [2.0, 4.0, -1.0][i],
			"phase": i * 1.3, "was_up": false})


func _process(delta: float) -> void:
	var boat: Node3D = main.boat
	var sailing: bool = main.player.in_boat and absf(boat.speed) > 10.0 and main.state == "play"
	if active <= 0.0:
		for p in pod:
			p.node.visible = false
		cooldown -= delta * (1.0 if sailing else 0.3)
		if cooldown <= 0.0 and sailing:
			active = 16.0
			cooldown = randf_range(70.0, 120.0)
			main.hud.show_message("Dolphins!", 1.5)
		return
	active -= delta
	var f: Vector3 = boat.forward()
	var r := f.cross(Vector3.UP)
	for p in pod:
		var n: Node3D = p.node
		n.visible = true
		p.phase += delta * 2.6
		var cyc := fmod(p.phase, TAU)
		var up := cyc < PI * 0.9
		var h := sin(cyc / 0.9) * 1.6 if up else -2.5
		var base: Vector3 = boat.global_position + r * float(p.side) + f * float(p.lead)
		var sea: float = main.wave_height(base.x, base.z)
		if active < 2.0:
			h -= (2.0 - active) * 2.0
		n.global_position = Vector3(base.x, sea + h - 0.3, base.z)
		n.rotation.y = boat.rotation.y
		n.rotation.x = cos(cyc / 0.9) * 0.7 if up else 0.0
		if up != p.was_up and active > 1.0:
			main.spawn_burst(Vector3(base.x, sea, base.z), Color(0.9, 0.97, 1.0), 10, 0.15)
		p.was_up = up
