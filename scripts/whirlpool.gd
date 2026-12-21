extends Node3D
## Whirlpool: drags boats toward its heart and spins them. Getting sucked in hurts.
## Sail hard with the wind behind you to break free.

const SHADER = preload("res://shaders/whirlpool.gdshader")

var main: Node
var radius := 18.0
var strength := 6.5
var mat: ShaderMaterial
var spin := 0.0
var bite_cd := 0.0
var particles: CPUParticles3D


func _ready() -> void:
	add_to_group("whirlpools")
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.12
	add_child(mi)
	particles = CPUParticles3D.new()
	particles.amount = 40
	particles.lifetime = 1.4
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particles.emission_ring_axis = Vector3.UP
	particles.emission_ring_radius = radius * 0.6
	particles.emission_ring_inner_radius = radius * 0.2
	particles.emission_ring_height = 0.1
	particles.direction = Vector3.UP
	particles.spread = 20.0
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 2.5
	particles.gravity = Vector3(0, -3, 0)
	particles.orbit_velocity_min = 0.25
	particles.orbit_velocity_max = 0.4
	var qm := QuadMesh.new()
	qm.size = Vector2(0.35, 0.35)
	particles.mesh = qm
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.albedo_color = Color(0.95, 0.98, 1.0)
	particles.material_override = pmat
	add_child(particles)


func _process(delta: float) -> void:
	spin += delta * 2.2
	mat.set_shader_parameter("spin", spin)
	global_position.y = main.wave_height(global_position.x, global_position.z)
	bite_cd = maxf(bite_cd - delta, 0.0)


## Called by the boat each physics frame: returns the drift this whirlpool adds.
func pull_on(pos: Vector3) -> Vector3:
	var d := global_position - pos
	d.y = 0.0
	var dist := d.length()
	if dist > radius or dist < 0.01:
		return Vector3.ZERO
	var inward := d / dist
	var tangent := Vector3(-inward.z, 0, inward.x)
	var k := 1.0 - dist / radius
	return inward * strength * (0.15 + 0.7 * k) + tangent * strength * 1.1 * (0.4 + k)


func check_bite(boat: Node3D) -> void:
	var d := boat.global_position - global_position
	d.y = 0.0
	if d.length() < 3.0 and bite_cd <= 0.0:
		bite_cd = 2.0
		var out := d.normalized() if d.length() > 0.1 else Vector3.RIGHT
		main.sea_bite(out)
		main.play_sfx("splash")
		boat.global_position += out * 9.0
		main.hud.show_message("Caught in the whirlpool!\nSail WITH the wind (R) to break free.", 2.5)
