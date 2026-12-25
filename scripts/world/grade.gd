class_name Grade
extends RefCounted
## The picture itself: one place that sets how light, shade, haze and colour behave in every world, so that they all have
## real darks, clean brights and objects that sit on the ground. Each level still chooses its own colours.

## [exposure, ambient x, sun x, haze x, saturation, contrast]
const LOOKS := {
	"verdance": [1.0, 0.64, 1.75, 0.45, 1.3, 1.16], "halcyon": [1.0, 0.7, 1.6, 0.6, 1.25, 1.14], "tessaly": [0.92, 0.7, 1.6, 0.6, 1.25, 1.16],
	"solenne": [0.95, 0.64, 1.7, 0.45, 1.28, 1.14], "embrys": [1.05, 0.75, 1.7, 0.6, 1.2, 1.14], "oriel": [0.9, 0.7, 1.8, 0.35, 1.4, 1.2],
	"kaldra": [1.0, 0.7, 1.7, 0.5, 1.22, 1.14], "meridian": [1.08, 0.81, 1.7, 0.55, 1.25, 1.14], "seren": [0.8, 0.58, 1.7, 0.18, 1.5, 1.26],
	"haven": [1.0, 0.64, 1.75, 0.5, 1.3, 1.16], "vesper": [1.1, 0.87, 1.6, 0.7, 1.2, 1.14], "farthing": [0.97, 0.64, 1.7, 0.5, 1.28, 1.15],
	"jubilee": [1.1, 0.84, 1.7, 0.6, 1.25, 1.14],
}

## What has settled on roofs, rocks and ruins, how much of it, how soaked everything is, and how dark the clouds' shadows are.
const WEATHER := {
	"verdance": [Color(0.3, 0.44, 0.16), 0.3, 0.0, 0.42], "halcyon": [Color(0.95, 0.86, 0.76), 0.0, 0.0, 0.3],
	"tessaly": [Color(0.9, 0.94, 1.0), 0.86, 0.0, 0.3],
	"solenne": [Color(0.9, 0.72, 0.48), 0.5, 0.0, 0.3], "embrys": [Color(0.34, 0.29, 0.3), 0.55, 0.0, 0.2], "oriel": [Color(0.5, 0.72, 0.5), 0.2, 0.0, 0.4],
	"kaldra": [Color(0.78, 0.44, 0.24), 0.42, 0.0, 0.26], "meridian": [Color(0.6, 0.46, 0.42), 0.36, 0.0, 0.2],
	"seren": [Color(0.5, 0.74, 0.5), 0.22, 0.0, 0.3],
	"haven": [Color(0.34, 0.48, 0.18), 0.3, 0.0, 0.44], "vesper": [Color(0.3, 0.36, 0.2), 0.25, 1.0, 0.14],
	"farthing": [Color(0.74, 0.52, 0.26), 0.28, 0.0, 0.42],
	"jubilee": [Color(0.4, 0.5, 0.46), 0.16, 0.0, 0.22],
}

## What the ground and the sky throw back at the sides that the sun does not reach, on the worlds where those were as good as black, or blue:
## [colour, how strong from the far side, how much of the fill has this colour whichever way a wall faces (0: the level sets that itself)]
const BOUNCE := {
	"vesper": [Color(0.55, 0.62, 0.85), 0.5, 0.42], "embrys": [Color(1.0, 0.52, 0.38), 0.55, 0.0], "meridian": [Color(0.62, 0.52, 0.85), 0.4, 0.0],
	"kaldra": [Color(0.92, 0.78, 0.68), 0.5, 0.5], "jubilee": [Color(0.55, 0.56, 0.95), 0.3, 0.22],
	"oriel": [Color(0.9, 0.86, 0.76), 0.35, 0.3], "haven": [Color(0.86, 0.86, 0.72), 0.28, 0.25], "verdance": [Color(0.86, 0.86, 0.72), 0.28, 0.25],
}

## A faint light with no shadow, from the far side and a little above the ground. It hangs on the sun, so that it goes out with it indoors.
static func _bounce(sun: DirectionalLight3D) -> void:
	if not BOUNCE.has(Game.location) or sun.has_node("Bounce"):
		return
	var b := DirectionalLight3D.new()
	b.name = "Bounce"
	b.light_color = BOUNCE[Game.location][0]
	b.light_energy = BOUNCE[Game.location][1]
	b.light_specular = 0.0
	b.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	b.shadow_enabled = false
	sun.add_child(b)
	var z := sun.global_basis.z
	var from := Vector3(-z.x, 0.0, -z.z).normalized() + Vector3.UP * 0.22
	b.global_basis = Basis.looking_at(-from.normalized())

## Puts a world's weather on everything in it, or takes it off again for a room.
static func weather(world: String, out_of_doors := true) -> void:
	var k: Array = WEATHER.get(world, [Color.WHITE, 0.0, 0.0, 0.0])
	var wet: float = k[2] if not (world == "vesper" and Game.flags.has("stormbreak")) else 0.35
	var on := 1.0 if out_of_doors else 0.0
	RenderingServer.global_shader_parameter_set("biome_top", Color(k[0], float(k[1]) * on))
	RenderingServer.global_shader_parameter_set("biome_wet", wet * on)
	RenderingServer.global_shader_parameter_set("cloud_shade", Vector4(float(k[3]) * on, 0.021, 2.6, 1.0))

## What a level's own number comes to once the look has been put on it. For levels that change their light while they are being played:
## `which` is 1 for the fill, 2 for the sun, 3 for the haze.
static func lit(scene: Node, which: int, value: float) -> float:
	return value * float(LOOKS[Game.location][which]) if scene.has_meta("_graded") else value

static func apply(scene: Node) -> void:
	if scene == null or scene.has_meta("_graded") or not LOOKS.has(Game.location) or not ("player" in scene):
		return
	var envs := scene.find_children("*", "WorldEnvironment", true, false)
	if envs.is_empty():
		return
	scene.set_meta("_graded", true)
	weather(Game.location)
	var k: Array = LOOKS[Game.location]
	var e: Environment = (envs[0] as WorldEnvironment).environment
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = k[0]
	e.tonemap_white = 8.0
	e.ambient_light_energy *= float(k[1])
	if BOUNCE.has(Game.location) and BOUNCE[Game.location][2] > 0.0:
		e.ambient_light_color = BOUNCE[Game.location][0]
		e.ambient_light_sky_contribution = 1.0 - float(BOUNCE[Game.location][2])
	e.fog_density *= float(k[3])
	e.fog_sun_scatter = maxf(e.fog_sun_scatter, 0.12)
	e.adjustment_enabled = true
	e.adjustment_saturation = k[4]
	e.adjustment_contrast = k[5]
	e.ssao_radius = 1.8
	e.ssao_intensity = 3.4
	e.ssao_power = 1.7
	e.ssao_detail = 0.6
	e.ssao_light_affect = 0.18
	e.glow_intensity = minf(e.glow_intensity, 0.7)
	for s in scene.get_children():
		var sun := s as DirectionalLight3D
		if sun:
			sun.light_energy *= float(k[2])
			if sun.shadow_enabled:
				sun.directional_shadow_max_distance = [60.0, 90.0, 120.0][Game.quality]
				# Without this a cliff stops casting its shadow on anything close to the camera
				sun.directional_shadow_pancake_size = 140.0
				sun.directional_shadow_split_1 = 0.07
				sun.directional_shadow_split_2 = 0.18
				sun.directional_shadow_split_3 = 0.45
				sun.directional_shadow_fade_start = 0.85
				# Softness comes from the blur. An angular size would do it by looking for what casts the shadow, and it cannot find a cliff
				# far away: the ground close by was lit as if there were none, in a pattern of dots.
				sun.shadow_blur = 1.3
				sun.light_angular_distance = 0.0
				_bounce(sun)
