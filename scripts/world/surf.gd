class_name Surf
extends RefCounted
## The material library. Every solid surface is a kind (planks, hull, rock, leather and so on) plus a colour.
## Surf.make("planks", Color(0.5, 0.35, 0.2)) returns a shared material; Surf.fx() plays hit flashes, frost and dissolves.

const SHADER := preload("res://shaders/surf.gdshader")
const GLOW := preload("res://shaders/glow.gdshader")
const DIR := "res://assets/textures/"

## kind: tex = texture name, tile = repeats per metre, bump = relief, vary = brightness variation, grit = roughness variation,
## wear = worn edges (steel shows through, or "light" for a paler version of the same colour), rough and metal = used when
## the caller gives none, sheen = soft cloth-like edge light.
const KINDS := {
	"grain": {"tex": "grain", "tile": 0.55, "bump": 0.8, "vary": 0.45, "grit": 0.5, "wear": 0.35, "edge": "light", "rough": 0.8},
	"plaster": {"tex": "plaster", "tile": 0.4, "bump": 1.0, "vary": 0.5, "grit": 0.4, "wear": 0.4, "edge": "light", "rough": 0.9},
	"masonry": {"tex": "paving", "tile": 0.3, "bump": 1.1, "vary": 0.5, "grit": 0.3, "wear": 0.25, "edge": "light", "rough": 0.9},
	"concrete": {"tex": "concrete", "tile": 0.35, "bump": 1.0, "vary": 0.6, "grit": 0.5, "wear": 0.5, "edge": "light", "rough": 0.9},
	"slabs": {"tex": "slabs", "tile": 0.25, "bump": 1.2, "vary": 0.6, "grit": 0.5, "wear": 0.4, "edge": "light", "rough": 0.85},
	"metal": {"tex": "metal", "tile": 0.8, "bump": 0.8, "vary": 0.45, "grit": 0.9, "wear": 0.55, "edge": "steel", "rough": 0.38, "metal": 0.85},
	"steel": {"tex": "steel", "tile": 0.5, "bump": 0.7, "vary": 0.5, "grit": 1.0, "wear": 0.6, "edge": "steel", "rough": 0.35, "metal": 0.85},
	"brass": {"tex": "steel", "tile": 0.7, "bump": 0.6, "vary": 0.4, "grit": 0.9, "wear": 0.5, "edge": "light", "rough": 0.3, "metal": 0.9},
	"copper": {"tex": "copper", "tile": 0.5, "bump": 0.8, "vary": 0.7, "grit": 1.0, "wear": 0.5, "edge": "light", "rough": 0.4, "metal": 0.8},
	"paint": {"tex": "paint", "tile": 0.45, "bump": 0.9, "vary": 0.4, "grit": 0.8, "wear": 0.85, "edge": "steel", "rough": 0.42, "metal": 0.15},
	"hull": {"tex": "hull", "tile": 0.28, "bump": 1.2, "vary": 0.5, "grit": 0.8, "wear": 0.7, "edge": "steel", "rough": 0.42, "metal": 0.2},
	"plates": {"tex": "plates", "tile": 0.4, "bump": 1.2, "vary": 0.45, "grit": 0.8, "wear": 0.75, "edge": "steel", "rough": 0.42, "metal": 0.3},
	"deck": {"tex": "deck", "tile": 0.7, "bump": 1.0, "vary": 0.5, "grit": 0.8, "wear": 0.5, "edge": "steel", "rough": 0.5, "metal": 0.6},
	"grate": {"tex": "grate", "tile": 0.7, "bump": 1.1, "vary": 0.7, "grit": 0.7, "wear": 0.4, "edge": "steel", "rough": 0.5, "metal": 0.6},
	"hexmesh": {"tex": "hexmesh", "tile": 0.8, "bump": 1.0, "vary": 0.6, "grit": 0.7, "wear": 0.4, "edge": "steel", "rough": 0.45, "metal": 0.5},
	"corrugated": {"tex": "corrugated", "tile": 0.4, "bump": 1.1, "vary": 0.5, "grit": 0.7, "wear": 0.6, "edge": "steel", "rough": 0.5, "metal": 0.3},
	"rust": {"tex": "rust", "tile": 0.4, "bump": 1.2, "vary": 0.9, "grit": 0.9, "wear": 0.3, "edge": "steel", "rough": 0.85, "metal": 0.2},
	"planks": {"tex": "planks", "tile": 0.45, "bump": 1.2, "vary": 0.7, "grit": 0.5, "wear": 0.45, "edge": "light", "rough": 0.85},
	"planks_dark": {"tex": "planks_dark", "tile": 0.45, "bump": 1.2, "vary": 0.7, "grit": 0.5, "wear": 0.45, "edge": "light", "rough": 0.85},
	"wood": {"tex": "planks_pale", "tile": 0.5, "bump": 1.0, "vary": 0.6, "grit": 0.5, "wear": 0.5, "edge": "light", "rough": 0.75},
	"bark": {"tex": "bark", "tile": 0.4, "bump": 1.4, "vary": 0.9, "grit": 0.4, "wear": 0.0, "edge": "light", "rough": 0.92},
	"bark_pale": {"tex": "bark_pale", "tile": 0.4, "bump": 1.4, "vary": 0.8, "grit": 0.4, "wear": 0.0, "edge": "light", "rough": 0.9},
	"rock": {"tex": "rock", "tile": 0.18, "bump": 1.5, "vary": 0.75, "grit": 0.15, "wear": 0.35, "edge": "light", "rough": 0.92},
	"rock_blue": {"tex": "rock_blue", "tile": 0.18, "bump": 1.5, "vary": 0.75, "grit": 0.15, "wear": 0.35, "edge": "light", "rough": 0.9},
	"rock_dark": {"tex": "rock_dark", "tile": 0.18, "bump": 1.5, "vary": 0.75, "grit": 0.15, "wear": 0.35, "edge": "light", "rough": 0.9},
	"cliff": {"tex": "cliff", "tile": 0.14, "bump": 1.5, "vary": 0.8, "grit": 0.15, "wear": 0.35, "edge": "light", "rough": 0.92},
	"sandstone": {"tex": "sandstone", "tile": 0.16, "bump": 1.5, "vary": 0.75, "grit": 0.15, "wear": 0.4, "edge": "light", "rough": 0.92},
	"basalt": {"tex": "basalt", "tile": 0.16, "bump": 1.6, "vary": 0.7, "grit": 0.2, "wear": 0.3, "edge": "light", "rough": 0.85},
	"sand": {"tex": "sand", "tile": 0.25, "bump": 1.0, "vary": 0.5, "grit": 0.1, "wear": 0.0, "edge": "light", "rough": 0.95},
	"snow": {"tex": "snow", "tile": 0.2, "bump": 1.0, "vary": 0.4, "grit": 0.1, "wear": 0.0, "edge": "light", "rough": 0.85},
	"ice": {"tex": "ice", "tile": 0.2, "bump": 0.8, "vary": 0.8, "grit": 0.1, "wear": 0.3, "edge": "light", "rough": 0.12},
	"moss": {"tex": "moss", "tile": 0.4, "bump": 1.3, "vary": 0.8, "grit": 0.1, "wear": 0.0, "edge": "light", "rough": 0.95, "sheen": 0.5},
	"grass": {"tex": "grass", "tile": 0.6, "bump": 1.1, "vary": 0.8, "grit": 0.1, "wear": 0.0, "edge": "light", "rough": 0.95, "sheen": 0.4},
	"dirt": {"tex": "dirt", "tile": 0.35, "bump": 1.2, "vary": 0.7, "grit": 0.1, "wear": 0.0, "edge": "light", "rough": 0.95},
	"paving": {"tex": "paving", "tile": 0.35, "bump": 1.2, "vary": 0.7, "grit": 0.1, "wear": 0.4, "edge": "light", "rough": 0.85},
	"cobble": {"tex": "cobble", "tile": 0.45, "bump": 1.2, "vary": 0.7, "grit": 0.1, "wear": 0.3, "edge": "light", "rough": 0.85},
	"bricks": {"tex": "bricks", "tile": 0.45, "bump": 1.2, "vary": 0.7, "grit": 0.1, "wear": 0.4, "edge": "light", "rough": 0.85},
	"tiles": {"tex": "tiles", "tile": 0.5, "bump": 1.2, "vary": 0.6, "grit": 0.5, "wear": 0.3, "edge": "light", "rough": 0.6},
	"slate": {"tex": "slate", "tile": 0.5, "bump": 1.2, "vary": 0.7, "grit": 0.5, "wear": 0.3, "edge": "light", "rough": 0.7},
	"thatch": {"tex": "thatch", "tile": 0.5, "bump": 1.4, "vary": 0.9, "grit": 0.3, "wear": 0.0, "edge": "light", "rough": 0.95, "sheen": 0.3},
	"solar": {"tex": "solar", "tile": 0.5, "bump": 0.8, "vary": 1.0, "grit": 0.4, "wear": 0.2, "edge": "steel", "rough": 0.2, "metal": 0.3},
	"glyph": {"tex": "glyph", "tile": 0.25, "bump": 1.3, "vary": 0.8, "grit": 0.0, "wear": 0.45, "edge": "light", "rough": 0.55},
	"canvas": {"tex": "canvas", "tile": 1.1, "bump": 1.0, "vary": 0.5, "grit": 0.3, "wear": 0.25, "edge": "light", "rough": 0.95, "sheen": 0.6},
	"cloth": {"tex": "weave", "tile": 1.6, "bump": 0.8, "vary": 0.45, "grit": 0.3, "wear": 0.2, "edge": "light", "rough": 0.92, "sheen": 0.7},
	"quilt": {"tex": "quilt", "tile": 1.3, "bump": 1.0, "vary": 0.5, "grit": 0.3, "wear": 0.2, "edge": "light", "rough": 0.9, "sheen": 0.6},
	"leather": {"tex": "leather", "tile": 1.6, "bump": 1.2, "vary": 0.6, "grit": 0.8, "wear": 0.55, "edge": "light", "rough": 0.55, "sheen": 0.15},
	"rubber": {"tex": "rubber", "tile": 1.5, "bump": 1.0, "vary": 0.4, "grit": 0.5, "wear": 0.3, "edge": "light", "rough": 0.8},
	"plastic": {"tex": "plastic", "tile": 0.8, "bump": 0.7, "vary": 0.3, "grit": 0.8, "wear": 0.35, "edge": "light", "rough": 0.4},
	"enamel": {"tex": "plastic", "tile": 0.5, "bump": 0.5, "vary": 0.25, "grit": 0.7, "wear": 0.5, "edge": "steel", "rough": 0.22, "metal": 0.05},
	"skin": {"tex": "skin", "tile": 2.2, "bump": 0.7, "vary": 0.35, "grit": 0.6, "wear": 0.0, "edge": "light", "rough": 0.5, "sheen": 0.35},
	"fur": {"tex": "fur", "tile": 1.4, "bump": 1.6, "vary": 0.9, "grit": 0.3, "wear": 0.3, "edge": "light", "rough": 0.9, "sheen": 0.9},
	"hair": {"tex": "fur", "tile": 2.6, "bump": 1.4, "vary": 0.8, "grit": 0.5, "wear": 0.2, "edge": "light", "rough": 0.6, "sheen": 0.5},
	"chitin": {"tex": "chitin", "tile": 1.0, "bump": 1.1, "vary": 0.6, "grit": 0.7, "wear": 0.4, "edge": "light", "rough": 0.35, "sheen": 0.1},
	"scales": {"tex": "scales", "tile": 1.4, "bump": 1.1, "vary": 0.6, "grit": 0.6, "wear": 0.2, "edge": "light", "rough": 0.42, "sheen": 0.2},
	"bone": {"tex": "plaster", "tile": 0.9, "bump": 0.9, "vary": 0.5, "grit": 0.5, "wear": 0.4, "edge": "light", "rough": 0.6},
	"leaf": {"tex": "skin", "tile": 1.6, "bump": 0.8, "vary": 0.5, "grit": 0.5, "wear": 0.0, "edge": "light", "rough": 0.65, "sheen": 0.5},
	"plain": {"tex": "grain", "tile": 0.5, "bump": 0.0, "vary": 0.0, "grit": 0.0, "wear": 0.0, "edge": "light", "rough": 0.7},
}

static var _cache := {}
static var _shared := {}
static var _tex := {}

static func texture(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(DIR + name + ".png")
	return _tex[name]

## A shared material. rough or metal below zero means "whatever suits this kind". opts can override any shader value and
## also takes: model (true for Blender meshes), dress (0 to 1, how much of the world's snow, sand or moss settles on it),
## tint2 (colour of the masked areas), glow (Color) and glow_energy.
static func make(kind: String, color: Color, rough := -1.0, metal := -1.0, opts := {}) -> ShaderMaterial:
	var key := "%s|%s|%.2f|%.2f|%s" % [kind, color.to_html(), rough, metal, "" if opts.is_empty() else str(opts)]
	if _cache.has(key):
		return _cache[key]
	var k: Dictionary = KINDS.get(kind, KINDS["grain"])
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var model: bool = opts.get("model", false)
	var r: float = rough if rough >= 0.0 else float(k.get("rough", 0.7))
	var me: float = metal if metal >= 0.0 else float(k.get("metal", 0.0))
	m.set_shader_parameter("surface", texture(k["tex"]))
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("tint2", opts.get("tint2", Color(color, 0.0)))
	m.set_shader_parameter("rough", r)
	m.set_shader_parameter("metal", me)
	m.set_shader_parameter("mode", 1 if model else 0)
	for p in ["tile", "bump", "vary", "grit", "wear", "sheen"]:
		m.set_shader_parameter(p, float(k.get(p, 0.0)))
	if k["edge"] == "steel":
		m.set_shader_parameter("wear_tint", Color(0.6, 0.62, 0.66))
		m.set_shader_parameter("wear_metal", 0.75)
		m.set_shader_parameter("wear_rough", 0.36)
	else:
		m.set_shader_parameter("wear_tint", color.lerp(Color(1, 1, 1), 0.28))
		m.set_shader_parameter("wear_metal", me)
		m.set_shader_parameter("wear_rough", clampf(r * 0.85, 0.1, 1.0))
	m.set_shader_parameter("dressing", float(opts.get("dress", 0.0 if model else 1.0)))
	m.set_shader_parameter("soak", float(opts.get("soak", 0.6 if model else 1.0)))
	m.set_shader_parameter("rim", 0.25 if model else 0.1)
	if opts.has("glow"):
		m.set_shader_parameter("glow_tint", opts["glow"])
		m.set_shader_parameter("glow_energy", float(opts.get("glow_energy", 1.0)))
	for o in opts:
		if o not in ["model", "dress", "tint2", "glow", "glow_energy", "soak"]:
			m.set_shader_parameter(o, opts[o])
	_cache[key] = m
	_shared[m] = true
	return m

## Whether a material is one of those that everybody shares, rather than one that somebody has made to change.
static func shared(m: Material) -> bool:
	return _shared.has(m)

static var _settled := {}

## The same material with more or less of the world's snow, sand or moss lying on it. Only for materials that everybody shares:
## one that somebody has made for themselves may be about to change colour, and is left alone.
static func settle(m: Material, amount: float) -> Material:
	var s := m as ShaderMaterial
	if s == null or s.shader != SHADER or not _shared.has(s) or absf(float(s.get_shader_parameter("dressing")) - amount) < 0.05:
		return m
	var key := [s, amount]
	if not _settled.has(key):
		var d := s.duplicate() as ShaderMaterial
		d.set_shader_parameter("dressing", amount)
		_settled[key] = d
		_shared[d] = true
	return _settled[key]

const PANE := preload("res://shaders/pane.gdshader")
const CRYSTAL := preload("res://shaders/crystal.gdshader")

## A window with a lit room behind it.
static func pane(color: Color, energy := 1.0) -> ShaderMaterial:
	var key := "pane|%s|%.2f" % [color.to_html(), energy]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = PANE
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("energy", energy)
		_cache[key] = m
	return _cache[key]

## Starglass and anything like it.
static func crystal(color: Color, energy := 1.0) -> ShaderMaterial:
	var key := "crystal|%s|%.2f" % [color.to_html(false), energy]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = CRYSTAL
		m.set_shader_parameter("tint", Color(color, 1.0))
		m.set_shader_parameter("energy", energy)
		_cache[key] = m
		_shared[m] = true
	return _cache[key]

## A shared lamp or energy material (opaque). For see-through glows use Build.glow with an alpha below 1.
static func glow(color: Color, energy := 2.5) -> ShaderMaterial:
	var key := "glow|%s|%.2f" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("energy", energy)
	_cache[key] = m
	_shared[m] = true
	return m

## Picks a kind from the old colour, roughness and metal numbers when nobody named one.
static func guess(roughness: float, metallic: float) -> String:
	if metallic >= 0.6:
		return "metal"
	if metallic >= 0.2:
		return "paint"
	if roughness <= 0.4:
		return "plastic"
	return "grain"

## Sets a live effect on every mesh under a node: "flash", "frost", "dissolve" or "highlight", from 0 to 1.
static func fx(root: Node, effect: String, amount: float, color := Color(1, 1, 1)) -> void:
	var slot := ["flash", "frost", "dissolve", "highlight"].find(effect)
	if slot < 0 or root == null:
		return
	for mi in meshes(root):
		var v: Variant = mi.get_instance_shader_parameter("fx")
		var cur: Vector4 = v if v is Vector4 else Vector4.ZERO
		cur[slot] = amount
		mi.set_instance_shader_parameter("fx", cur)
		if amount > 0.0:
			mi.set_instance_shader_parameter("fx_tint", Color(color, 1.0))

## Every mesh under a node (cached on the node, refreshed when its children change).
static func meshes(root: Node) -> Array:
	var n := root.get_child_count()
	if root.has_meta("_surf_meshes") and root.get_meta("_surf_n", -1) == n:
		var kept: Array = root.get_meta("_surf_meshes")
		for m in kept:
			if not is_instance_valid(m):
				kept = []
				break
		if not kept.is_empty():
			return kept
	var found := root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		found.append(root)
	root.set_meta("_surf_meshes", found)
	root.set_meta("_surf_n", n)
	return found

## What the land is made of in each world (see shaders/ground.gdshader). Colours still come from each level's own painting.
const GROUNDS := {
	"verdance": {"flat_tex": "grass", "path_tex": "dirt", "steep_tex": "cliff", "path_pick": Vector4(1.0, -1.0, 0.0, 0.02), "flat_tile": 0.5, "path_tile": 0.3,
		"steep_tint": Color(0.5, 0.47, 0.42), "steep_mix": 0.55, "vary": 0.8, "saturation": 1.15, "brightness": 0.62},
	"haven": {"flat_tex": "grass", "path_tex": "dirt", "steep_tex": "cliff", "path_pick": Vector4(1.0, -1.0, 0.0, 0.02), "flat_tile": 0.5, "path_tile": 0.3,
		"steep_tint": Color(0.52, 0.49, 0.45), "steep_mix": 0.55, "vary": 0.8, "saturation": 1.15, "brightness": 0.62},
	"tessaly": {"flat_tex": "snow", "path_tex": "snow_rock", "steep_tex": "rock_blue", "flat_tile": 0.16, "path_tile": 0.2,
	"steep_tint": Color(0.42, 0.5, 0.66), "steep_mix": 0.45,
		"glint": 3.0, "vary": 0.55, "rough_flat": 0.8, "flat_bump": 1.3, "saturation": 1.1, "brightness": 0.86, "snowy": 1.0},
	"solenne": {"flat_tex": "sand", "path_tex": "sand_fine", "steep_tex": "cliff", "flat_tile": 0.22, "path_tile": 0.35,
	"steep_tint": Color(0.8, 0.52, 0.34), "steep_mix": 0.5,
		"glint": 1.2, "vary": 0.65, "saturation": 1.25, "brightness": 0.62},
	"embrys": {"flat_tex": "basalt", "path_tex": "dirt", "steep_tex": "basalt", "flat_tile": 0.14, "path_tile": 0.3,
	"steep_tint": Color(0.2, 0.14, 0.16), "steep_mix": 0.45,
		"vary": 0.8, "flat_bump": 1.5, "saturation": 0.95, "brightness": 0.56, "crack_glow": Color(1.0, 0.3, 0.05), "crack_energy": 1.9},
	"oriel": {"flat_tex": "beach", "path_tex": "pebbles", "steep_tex": "cliff", "flat_tile": 0.3, "path_tile": 0.4,
	"steep_tint": Color(0.75, 0.74, 0.8), "steep_mix": 0.4,
		"glint": 0.8, "vary": 0.6, "saturation": 1.7, "brightness": 0.52},
	"kaldra": {"flat_tex": "red_ground", "path_tex": "dirt", "steep_tex": "sandstone", "flat_tile": 0.22, "path_tile": 0.3,
	"steep_tint": Color(0.72, 0.4, 0.26), "steep_mix": 0.45, "vary": 0.75, "saturation": 1.15, "brightness": 0.75},
	"meridian": {"flat_tex": "mud", "path_tex": "paving", "steep_tex": "rock_dark", "flat_tile": 0.2, "path_tile": 0.35,
	"steep_tint": Color(0.45, 0.36, 0.42), "steep_mix": 0.4, "vary": 0.75, "saturation": 1.15, "brightness": 0.85},
	"seren": {"flat_tex": "clover", "path_tex": "paving", "steep_tex": "cliff", "flat_tile": 0.45, "path_tile": 0.35,
	"steep_tint": Color(0.86, 0.84, 0.9), "steep_mix": 0.55, "vary": 0.75, "saturation": 2.3, "brightness": 0.34},
	"farthing": {"flat_tex": "grass", "path_tex": "cobble", "steep_tex": "cliff", "path_pick": Vector4(0.0, 0.0, 1.0, -0.38),
	"flat_tile": 0.5, "path_tile": 0.4,
		"steep_tint": Color(0.7, 0.55, 0.4), "steep_mix": 0.55, "vary": 0.8, "saturation": 1.15, "brightness": 0.68},
	"jubilee": {"flat_tex": "clover", "path_tex": "paving", "steep_tex": "cliff", "flat_tile": 0.5, "path_tile": 0.35,
	"steep_tint": Color(0.55, 0.5, 0.64), "steep_mix": 0.5, "vary": 0.5, "saturation": 1.15, "brightness": 0.8},
	"vesper": {"flat_tex": "rubble", "path_tex": "mud", "steep_tex": "cliff", "flat_tile": 0.3, "path_tile": 0.25,
	"steep_tint": Color(0.5, 0.36, 0.34), "steep_mix": 0.45, "vary": 0.75, "saturation": 1.1, "brightness": 0.85},
}

## Dresses a ground material for a world. extra overrides or adds shader values.
static func ground(m: ShaderMaterial, world: String, extra := {}) -> void:
	var g: Dictionary = GROUNDS[world].duplicate()
	g.merge(extra, true)
	for k in g:
		m.set_shader_parameter(k, texture(g[k]) if String(k).ends_with("_tex") else g[k])
	if Cliffs.ROCK.has(world):
		var paint: Array = Cliffs.PAINT[world]
		m.set_shader_parameter("rocky", 1.0)
		m.set_shader_parameter("rock_tint", Cliffs.ROCK[world][1])
		m.set_shader_parameter("rock_pale", paint[0])
		m.set_shader_parameter("rock_deep", paint[1])
		m.set_shader_parameter("rock_strata", paint[2])
		m.set_shader_parameter("rock_bed", paint[3])
		m.set_shader_parameter("rock_streaks", paint[4])
