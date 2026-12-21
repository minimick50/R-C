extends "res://scripts/sloop.gd"
## A wanted Redsail captain's brig: bigger than a sloop, a second mast, a tougher
## hull, and double volleys. Sinking it pays the bounty on the captain's head.

var wanted_id := ""
var captain_name := ""
var ship_name := ""
var sail_color := Color(0.2, 0.2, 0.22)
var hp_max := 15
var volley := 2
var tag: Label3D
var shown_bar := false


func _ready() -> void:
	super._ready()
	add_to_group("wanted_ships")
	health = hp_max
	size = 3.6
	visual.scale = Vector3(1.4, 1.4, 1.4)
	var main_sail: MeshInstance3D = sail.get_child(0)
	main_sail.material_override.set_shader_parameter("albedo", sail_color)
	# Aft mast and sail, a figurehead, and gunports along both sides.
	_part(Toon.cyl(0.09, 0.12, 4.0, 8), Color(0.3, 0.22, 0.14), Vector3(0, 2.8, 1.6), Vector3.ZERO)
	var aft := Node3D.new()
	aft.position = Vector3(0, 3.0, 1.65)
	visual.add_child(aft)
	var am := MeshInstance3D.new()
	am.mesh = Toon.sail_mesh()
	am.scale = Vector3(2.2, 1.9, 1.6)
	var amat: ShaderMaterial = Toon.mat_double(sail_color)
	am.material_override = amat
	aft.add_child(am)
	mats.append(amat)
	Toon.add(aft, Toon.box(Vector3(0.5, 0.5, 0.07)), Color(0.92, 0.88, 0.78), Vector3(0, 0.1, -0.24), Vector3(0, 0, 45), Vector3.ONE, false)
	Toon.add(visual, Toon.sphere(0.28, 10, 5), Color(0.75, 0.6, 0.25), Vector3(0, 0.75, -3.6))
	for side in [-1.0, 1.0]:
		for k in 3:
			Toon.add(visual, Toon.box(Vector3(0.06, 0.22, 0.3)), Color(0.12, 0.1, 0.1), Vector3(1.12 * side, 0.6, -1.4 + k * 1.2), Vector3.ZERO, Vector3.ONE, false)
	tag = Label3D.new()
	tag.text = ship_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 48
	tag.pixel_size = 0.012
	tag.outline_size = 12
	tag.modulate = Color(1.0, 0.85, 0.6)
	tag.no_depth_test = true
	tag.position = Vector3(0, 6.6, 0)
	visual.add_child(tag)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if dead:
		return
	var d: float = global_position.distance_to(main.boat.global_position)
	var near_bar: bool = main.player.in_boat and d < 70.0 and not leaving
	if near_bar:
		main.hud.set_boss("%s  -  %s" % [ship_name, captain_name], float(health) / hp_max)
		shown_bar = true
	elif shown_bar:
		shown_bar = false
		main.hud.set_boss("", 0.0)
	tag.visible = d < 120.0


func _fire(tgt: Node3D) -> void:
	super._fire(tgt)
	for k in volley - 1:
		await get_tree().create_timer(1.1).timeout
		if dead or not is_inside_tree():
			return
		super._fire(tgt)


func _sink() -> void:
	if shown_bar:
		main.hud.set_boss("", 0.0)
	super._sink()
	main.on_wanted_sunk(wanted_id, global_position)
