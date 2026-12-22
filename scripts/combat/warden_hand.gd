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
	Models.skin(self, "boss_warden", "hand_r" if side > 0 else "hand_l")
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
