class_name TetherAnchor
extends Node3D
## A Maker tether anchor on Seren: a ring of living light on a pale stone stem. The Lumen Tether latches
## onto it and pulls Jax across. "Hang" anchors float over open air in a cradle of stone petals: they
## hold Jax for a few seconds while he lines up the next one, or he can jump off.

var hang := false
## Optional: returns false while this anchor should not take the tether (a dark anchor on a locked route).
var enabled_check := Callable()
var _face: Node3D
var _ring: MeshInstance3D
var _core: MeshInstance3D
var _t := 0.0
var _lit := false
var _player: Node3D

func _ready() -> void:
	add_to_group("tether_anchor")
	var stone := Build.mat(Color(0.9, 0.88, 0.82), 0.55, 0.1)
	var gold := Build.mat(Color(0.9, 0.72, 0.38), 0.3, 0.85)
	if hang:
		# A crown of stone petals above the ring, so Jax hangs clear underneath it
		for k in 5:
			var a := k * TAU / 5.0
			Build.box(self, Vector3(0.16, 0.9, 0.42), stone, Vector3(cos(a) * 0.5, 1.15, sin(a) * 0.5), Vector3(0, -rad_to_deg(a), -24))
		Build.sphere(self, 0.4, stone, Vector3(0, 0.85, 0), Vector3(1, 0.7, 1), 10)
		Build.torus(self, 0.3, 0.38, gold, Vector3(0, 0.75, 0))
	else:
		Build.cyl(self, 0.34, 3.2, stone, Vector3(0, -1.6, 0), Vector3.ZERO, 0.2, 8)
		Build.cyl(self, 0.7, 0.3, stone, Vector3(0, -3.1, 0), Vector3.ZERO, 0.55, 10)
		Build.torus(self, 0.24, 0.3, gold, Vector3(0, -0.5, 0))
	_face = Build.pivot(self, Vector3.ZERO)
	_ring = Build.torus(_face, 0.52, 0.68, Build.glow(Color(0.4, 1.0, 0.85), 2.2), Vector3.ZERO, Vector3(90, 0, 0))
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core = Build.sphere(_face, 0.16, Build.glow(Color(0.7, 1.0, 0.9), 3.0), Vector3.ZERO, Vector3.ONE, 8)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(self, Vector3.ZERO, Color(0.45, 1.0, 0.85), 1.0, 6.0)

func tether_enabled() -> bool:
	return not enabled_check.is_valid() or enabled_check.call()

func tether_point() -> Vector3:
	return global_position

func _process(delta: float) -> void:
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	var to := _player.global_position - global_position
	to.y = 0.0
	if to.length() > 0.1:
		_face.rotation.y = atan2(to.x, to.z)
	_ring.rotation.z += delta * 1.4
	var lit: bool = _player.get("tether_target") == self
	if lit != _lit:
		_lit = lit
		_ring.material_override = Build.glow(Color(1.0, 0.95, 0.6), 4.0) if lit else null
	_ring.scale = Vector3.ONE * (1.0 + sin(_t * 9.0) * 0.12 if _lit else 1.0)
