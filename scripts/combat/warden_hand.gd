class_name WardenHand
extends StaticBody3D
## One of the Warden's crystal fists. Breakable by any weapon; the wrench hits it extra hard.

var warden: Warden
var side := 1
var max_hp := 260.0
var hp := 260.0
var hit_radius := 1.2
var broken := false
var busy := false

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	add_to_group("damageable")
	var shell := Build.mat(Color(0.82, 0.9, 1.0, 0.8), 0.1, 0.3)
	var glow := Build.glow(Color(0.45, 0.85, 1.0), 2.5)
	Build.box(self, Vector3(1.5, 1.2, 1.3), shell, Vector3(0, 0, 0))
	for i in 4:
		Build.box(self, Vector3(0.3, 0.75, 0.32), shell, Vector3(-0.54 + i * 0.36, -0.75, 0.35), Vector3(20, 0, 0))
	Build.box(self, Vector3(0.35, 0.6, 0.35), shell, Vector3(0.85 * -side, -0.2, 0.45), Vector3(0, 0, 30 * side))
	Build.box(self, Vector3(1.2, 0.12, 1.32), glow, Vector3(0, 0.3, 0))
	Build.sphere(self, 0.25, Build.glow(Color(0.7, 0.95, 1.0), 4.0), Vector3(0, 0.1, -0.7))
	Build.collider_box(self, Vector3(1.7, 1.9, 1.6), Vector3(0, -0.3, 0.1))

func take_damage(amount: float, _from: Vector3, kind := "") -> void:
	if broken or warden == null or not warden.active:
		return
	var dealt := amount * (2.0 if kind.begins_with("wrench") else 1.0)
	hp -= dealt
	get_tree().call_group("hud", "damage_number", global_position + Vector3.UP * 1.4, dealt, dealt > amount)
	Sfx.play_at("clang", global_position, -6.0, 1.3)
	FX.sparks(global_position, Color(0.6, 0.9, 1.0), 6, 4.0)
	var t := create_tween()
	scale = Vector3.ONE * 1.08
	t.tween_property(self, "scale", Vector3.ONE, 0.1)
	if hp <= 0.0:
		hp = 0.0
		broken = true
		remove_from_group("damageable")
		collision_layer = 0
		FX.explosion(global_position, 4.0, Color(0.6, 0.95, 1.0))
		visible = false
	warden._update_shield()
	if broken:
		warden.hand_broken(self)
