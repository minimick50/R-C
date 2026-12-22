class_name Grade
extends RefCounted
## The picture itself: one place that sets how light, shade, haze and colour behave in every world, so that they all have
## real darks, clean brights and objects that sit on the ground. Each level still chooses its own colours.

## [exposure, ambient x, sun x, haze x, saturation, contrast]
const LOOKS := {
	"verdance": [1.0, 0.55, 1.75, 0.45, 1.3, 1.16], "halcyon": [1.0, 0.6, 1.6, 0.6, 1.25, 1.14], "tessaly": [0.92, 0.6, 1.6, 0.6, 1.25, 1.16],
	"solenne": [0.95, 0.55, 1.7, 0.45, 1.28, 1.14], "embrys": [1.05, 0.65, 1.7, 0.6, 1.2, 1.14], "oriel": [0.9, 0.6, 1.8, 0.35, 1.4, 1.2],
	"kaldra": [1.0, 0.6, 1.7, 0.5, 1.22, 1.14], "meridian": [1.08, 0.7, 1.7, 0.55, 1.25, 1.14], "seren": [0.86, 0.55, 1.7, 0.3, 1.45, 1.22],
	"haven": [1.0, 0.55, 1.75, 0.5, 1.3, 1.16], "vesper": [1.1, 0.75, 1.6, 0.7, 1.2, 1.14], "farthing": [0.97, 0.55, 1.7, 0.5, 1.28, 1.15],
	"jubilee": [1.1, 0.72, 1.7, 0.6, 1.25, 1.14],
}

static func apply(scene: Node) -> void:
	if scene == null or scene.has_meta("_graded") or not LOOKS.has(Game.location) or not ("player" in scene):
		return
	var envs := scene.find_children("*", "WorldEnvironment", true, false)
	if envs.is_empty():
		return
	scene.set_meta("_graded", true)
	var k: Array = LOOKS[Game.location]
	var e: Environment = (envs[0] as WorldEnvironment).environment
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = k[0]
	e.tonemap_white = 8.0
	e.ambient_light_energy *= float(k[1])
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
				sun.directional_shadow_split_1 = 0.07
				sun.directional_shadow_split_2 = 0.18
				sun.directional_shadow_split_3 = 0.45
				sun.directional_shadow_fade_start = 0.85
				sun.shadow_blur = 1.0
				sun.light_angular_distance = 0.4 if Game.quality >= 2 else 0.0
