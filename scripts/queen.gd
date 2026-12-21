extends "res://scripts/enemy.gd"
## Bogtoad Mother: a huge crowned bogtoad. When beaten she bursts into three small bogtoads.

var max_hp := 14
var active := false


func _ready() -> void:
	super._ready()
	health = max_hp
	var crown := Node3D.new()
	crown.position = Vector3(0, 0.98, 0.05)
	visual.add_child(crown)
	Toon.add(crown, Toon.cyl(0.32, 0.3, 0.14, 10), Color(1.0, 0.8, 0.25), Vector3.ZERO)
	for i in 5:
		var a := i * TAU / 5.0
		var spike := PrismMesh.new()
		spike.size = Vector3(0.14, 0.22, 0.06)
		Toon.add(crown, spike, Color(1.0, 0.8, 0.25), Vector3(cos(a) * 0.28, 0.17, sin(a) * 0.28), Vector3(0, -rad_to_deg(a) + 90, 0))
	Toon.add(crown, Toon.sphere(0.06, 8, 4), Color(0.4, 0.9, 1.0), Vector3(0, 0.05, -0.31))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if dead:
		return
	var p_home := player.global_position - home
	p_home.y = 0.0
	var was := active
	active = p_home.length() < home_radius + 2.0 and absf(player.global_position.y - home.y) < 6.0 and player.health > 0
	if active or was:
		main.hud.set_boss("The Bogtoad Mother" if active else "", float(health) / max_hp)


func die(drop: bool) -> void:
	if dead:
		return
	main.hud.set_boss("", 0.0)
	if drop:
		for i in 3:
			var a := i * TAU / 3.0
			main.spawn_enemy(global_position + Vector3(cos(a) * 2.0, 1.5, sin(a) * 2.0), home, home_radius, color.lightened(0.15), 1.1)
		main.shake_camera(0.5)
		main.hud.show_message("The Queen splits apart!", 2.0)
	super.die(drop)
