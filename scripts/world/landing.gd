class_name Landing
extends Node3D
## Where the Tuppence comes down on each world: a landing pad with the port's three letters on it, an office in the local style,
## beacons, a windsock, fuel and somebody's luggage. There is a port hand to talk to, and a notice board that says exactly what
## is still to be done on this world.
##
## The pad is laid at once. Everything round it finds itself a place that is clear once the level's collision is ready.

## [three letters, name, middle of the pad, its size, the road out, office style, colours: slab, band, bright, accent, lamp]
const PORTS := {
	"verdance": ["MSG", "MOSSGATE FIELD", Vector2(-8, 140), 10.5, Vector2(-7, 124), "tiles", Color(0.62, 0.6, 0.52), Color(0.2, 0.27, 0.24),
	Color(0.95, 0.72, 0.3), Color(0.32, 0.5, 0.34), Color(1.0, 0.85, 0.5)],
	"tessaly": ["FRS", "FROSTLINE LANDING", Vector2(0, 145), 10.5, Vector2(-3, 126), "module", Color(0.72, 0.78, 0.84),
	Color(0.16, 0.24, 0.34), Color(0.95, 0.5, 0.16), Color(0.85, 0.36, 0.2), Color(0.5, 0.9, 1.0)],
	"solenne": ["SLT", "SALTREACH PORT", Vector2(10, 145), 10.5, Vector2(3, 128), "adobe", Color(0.86, 0.74, 0.56), Color(0.18, 0.36, 0.42),
	Color(0.96, 0.9, 0.76), Color(0.2, 0.55, 0.6), Color(1.0, 0.75, 0.4)],
	"embrys": ["CDR", "CINDER REST PAD", Vector2(-110, 149), 10.5, Vector2(-109, 134), "module", Color(0.4, 0.33, 0.32),
	Color(0.11, 0.1, 0.12), Color(1.0, 0.55, 0.16), Color(0.8, 0.36, 0.14), Color(1.0, 0.5, 0.2)],
	"oriel": ["LMN", "LUMEN REACH STRAND", Vector2(-118, 149), 11.0, Vector2(-110, 134), "dome", Color(0.9, 0.88, 0.84),
	Color(0.14, 0.42, 0.5), Color(0.96, 0.62, 0.6), Color(0.3, 0.66, 0.72), Color(0.5, 1.0, 0.9)],
	"kaldra": ["ANV", "ANVILHOME YARD", Vector2(-130, 141), 11.0, Vector2(-120, 128), "slate", Color(0.55, 0.42, 0.34),
	Color(0.18, 0.16, 0.17), Color(0.95, 0.68, 0.24), Color(0.6, 0.3, 0.2), Color(1.0, 0.7, 0.35)],
	"meridian": ["WFR", "WAYFARERS' LANDING", Vector2(-130, 141), 11.0, Vector2(-120, 128), "thatch", Color(0.6, 0.52, 0.58),
	Color(0.2, 0.16, 0.3), Color(0.95, 0.72, 0.4), Color(0.5, 0.28, 0.44), Color(1.0, 0.8, 0.5)],
	"haven": ["HVN", "HAVEN FALLS MEADOW", Vector2(-130, 151), 11.0, Vector2(-120, 137), "tiles", Color(0.7, 0.66, 0.56),
	Color(0.24, 0.3, 0.3), Color(0.95, 0.52, 0.2), Color(0.86, 0.5, 0.2), Color(1.0, 0.85, 0.5)],
	"vesper": ["STW", "STORMWATCH DECK", Vector2(-134, 130), 9.0, Vector2(-112, 126), "", Color(0.46, 0.48, 0.52), Color(0.14, 0.16, 0.2),
	Color(0.95, 0.75, 0.2), Color(0.85, 0.65, 0.2), Color(0.5, 0.9, 1.0)],
	"farthing": ["FTH", "FARTHING ARRIVALS", Vector2(-134, 135), 11.0, Vector2(-120, 121), "tiles", Color(0.74, 0.66, 0.54),
	Color(0.62, 0.18, 0.16), Color(0.96, 0.9, 0.76), Color(0.72, 0.2, 0.17), Color(1.0, 0.86, 0.6)],
	"jubilee": ["JUB", "JUBILEE ARRIVALS", Vector2(-134, 135), 11.0, Vector2(-120, 121), "tiles", Color(0.86, 0.8, 0.76),
	Color(0.24, 0.16, 0.4), Color(1.0, 0.4, 0.56), Color(0.9, 0.36, 0.5), Color(1.0, 0.8, 0.95)],
	# These two have a landing place of their own already, and only want the notice board
	"halcyon": ["HAL", "PAD SEVEN", Vector2(0, 112), 9.0, Vector2(0, 97), "", Color.WHITE, Color(0.13, 0.2, 0.36), Color(0.95, 0.7, 0.34),
	Color(0.84, 0.46, 0.24), Color(0.6, 0.95, 1.0), true],
	"seren": ["SRN", "THE TERRACE", Vector2.ZERO, 7.0, Vector2.ZERO, "", Color.WHITE, Color(0.16, 0.34, 0.36), Color(0.95, 0.78, 0.5),
	Color(0.5, 0.72, 0.6), Color(0.6, 1.0, 0.85), true],
}

## Side jobs: the first two are asked for in or near the town, the others beyond the pass.
const JOBS := {
	"verdance": ["glowfruit", "bounty", "datapads", "canopy", "old_letters"], "halcyon": ["gauntlet", "lost_mail", "last_whale", "fallen_stars"],
	"tessaly": ["weather_eyes", "frostjaw", "iron_whale", "frozen_post"], "solenne": ["dry_spell", "express", "drowned_city", "city_tablets"],
	"embrys": ["glass_act", "slagjaw", "glassworks", "small_birds"], "oriel": ["pearl_diver", "hesk", "shoals", "sea_glass"],
	"kaldra": ["spare_parts", "grinder", "boneyard", "lost_gears"], "meridian": ["wayfinding", "collector", "hollow", "lamp_flies"],
	"seren": ["seedkeeping", "underwriter", "first_song", "loose_notes"], "haven": ["lost_parcels", "bailiff", "harvest", "woollies"],
	"vesper": ["stray_sondes", "quartermaster", "long_glide", "snapped_strings"],
	"farthing": ["wish_you_were_here", "stamp_collector", "night_mail", "left_luggage"],
	"jubilee": ["runaway_prizes", "the_juggler", "crazy_green", "lost_ducks"],
}

## Who looks after the place: [name, hat, hair, skin, what they say]
const HANDS := {
	"verdance": ["Posy", ["Welcome to Mossgate Field. It's a field. We're very proud of it.",
	"Forty years without a crash! Well. Till you. But you were very neat about it."]],
	"tessaly": ["Ingmar", ["Landing's free. Taking off is free. De-icing is extra, and you WILL want de-icing.",
	"I sweep the pad every hour. The sky puts it back every hour. We respect each other."]],
	"solenne": ["Basim", ["You're the first ship I've ever parked. I practised with a camel.",
	"I painted the letters myself. It took nine days, and a sandstorm, and nine more days."]],
	"embrys": ["Cole", ["Don't leave her standing too long. The tyres go soft. So do the boots.",
	"The pad's rated for forty tonnes and nine hundred degrees. We only ever get one of those."]],
	"oriel": ["Nerys", ["Tide comes up to there. Not usually past there. If it does, I'll shout.",
	"A crab lives in your left engine now. I did ask it to leave."]],
	"kaldra": ["Grit", ["Sound landing. Seven out of ten. The Smith would've given it a four.",
	"I've tightened something on your ship. I'm not going to tell you which. It'll be fine."]],
	"meridian": ["Old Wen", ["Everybody arrives here at sunset. It isn't you. It's always sunset.",
	"I had the last ship in here when I was nine. It was smaller. Or I was."]],
	"haven": ["Nell", ["I kept your spot, Jax. Nobody else wanted it, but I KEPT it.",
	"Mind the daisies on your way out. They've been through enough."]],
	"vesper": ["Squib", ["She's tied down! Four ropes! Don't ask what happened to the one with three!",
	"Wind's from the west! Now it's from the east! Now it's from UNDERNEATH!"]],
	"farthing": ["Mr Docket", ["Arrivals is this desk. Departures is a theory.",
	"Your ship has been weighed, stamped and filed under T. You may have her back whenever you like. Form's in the post."]],
	"jubilee": ["Topsy", ["Parking's free! That's how you can tell it's a trick!",
	"I guess people's ages for a living. You're... an amphibian."]],
}

var world := ""
var at := Vector2.ZERO
var w: Node3D
var _t := 0.0
var _lamps: Array[Node3D] = []
var _spots := []                 # [middle, how much room it takes], so that things keep off each other

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or not PORTS.has(Game.location) or scene.has_node("Landing") or not scene.has_method("_talk"):
		return
	var p := Landing.new()
	p.name = "Landing"
	p.world = Game.location
	p.w = scene
	scene.add_child(p)

func _ready() -> void:
	var d: Array = PORTS[world]
	at = d[2]
	if world == "seren":
		at = Garden.isle_centre("landing")
	if d.size() > 11:
		for k in 3:
			await get_tree().physics_frame
		if is_inside_tree():
			var way: Vector2 = (d[4] as Vector2) - at if world != "seren" else Garden.isle_centre("terrace") - at
			for far in [d[3], d[3] - 2.0, d[3] + 2.5]:
				var spot := _place(way.normalized(), -40.0, far, 1.7, true)
				if spot.y < 1e5:
					_notice_board(spot, d)
					break
		return
	var c := Vector3(at.x, Terrain.height_at(at.x, at.y), at.y)
	StarFloor.pad(self, c, d[3], Build.mat(d[6], 0.85, 0.0, 0.0, "stone"), Build.mat(d[7], 0.7, 0.05, 0.0, "stone"),
		Build.mat(d[8], 0.55, 0.05, 0.05, "paint"), d[10])
	var out: Vector2 = ((d[4] as Vector2) - at).normalized()
	var code := Build.label(self, d[0], Vector3.ZERO, d[7], 400, false)
	var spot := at + out * (float(d[3]) - 4.7)
	code.position = Vector3(spot.x, Terrain.height_at(spot.x, spot.y) + 0.1, spot.y)
	code.rotation = Vector3(-PI * 0.5, atan2(-out.x, -out.y) + PI, 0)
	code.outline_size = 0
	code.name = "Letters"
	for k in 2:
		await get_tree().physics_frame
	if is_inside_tree():
		_furnish(d, out)

func _process(delta: float) -> void:
	_t += delta
	for i in _lamps.size():
		_lamps[i].visible = fmod(_t + i * 0.3, 1.8) < 0.95

# ------------------------------------------------------------------ finding room
func _clear(p: Vector2, r: float) -> bool:
	for s in _spots:
		if p.distance_to(s[0]) < r + float(s[1]):
			return false
	var h := Terrain.height_at(p.x, p.y)
	for k in 6:
		var a := k * TAU / 6.0
		if absf(Terrain.height_at(p.x + sin(a) * r, p.y + cos(a) * r) - h) > 0.45:
			return false
	var hatch: Vector3 = w.markers["ship_hatch"].global_position if "markers" in w and w.markers.has("ship_hatch") else Vector3(at.x, 0, at.y)
	if p.distance_to(Vector2(hatch.x, hatch.z)) < r + 4.5:
		return false
	var road: Array = PORTS[world]
	var way := Geometry2D.get_closest_point_to_segment(p, at, road[4])
	if p.distance_to(way) < r + 1.7:
		return false
	var carts := w.get_node_or_null("Traffic")
	if carts:
		for cart in carts.get_children():
			if (cart.road as Curve3D).get_closest_point(Vector3(p.x, 0, p.y)).distance_to(Vector3(p.x, 0, p.y)) < r + 2.4:
				return false
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := CylinderShape3D.new()
	ball.radius = r
	ball.height = 2.4
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, h + 1.75, p.y))
	for o in get_world_3d().direct_space_state.intersect_shape(q, 6):
		if not o.collider is CharacterBody3D:
			return false
	return true

## The nearest clear place to `deg` round from the road out, `far` from the middle of the pad. Its y is 1e6 if there is none.
func _place(out: Vector2, deg: float, far: float, r: float, seen := false) -> Vector3:
	for ring in 4:
		for k in 15:
			var turn := deg + (float(k + 1) / 2.0 if k % 2 else -float(k) / 2.0) * 9.0
			var p := at + out.rotated(deg_to_rad(turn)) * (far + ring * 1.6)
			if _clear(p, r) and (not seen or _in_view(p)):
				_spots.append([p, r])
				StarFloor.keep_clear(self, p, r * 0.9)
				return Vector3(p.x, Terrain.height_at(p.x, p.y), p.y)
	return Vector3(0, 1e6, 0)

## Whether somebody stepping down from the ship can see something that stands there, or has the ship in the way.
func _in_view(p: Vector2) -> bool:
	var hatch: Vector3 = w.markers["ship_hatch"].global_position if "markers" in w and w.markers.has("ship_hatch") else Vector3(at.x, 0, at.y)
	var from := Vector3(hatch.x, Terrain.height_at(hatch.x, hatch.z) + 1.7, hatch.z)
	# Not in front of another board either, nor behind it, from the hatch or from where that one is read
	for o: Node3D in get_tree().get_nodes_in_group("notice"):
		var there := Vector2(o.global_position.x, o.global_position.z)
		var face := there + Vector2(o.global_basis.z.x, o.global_basis.z.z) * 7.0
		if p.distance_to(there) < 4.6 or p.distance_to(Geometry2D.get_closest_point_to_segment(p, face, there)) < 2.4 \
				or p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(from.x, from.z), there)) < 2.2:
			return false
	for high: float in [1.4, 2.9]:
		var ray := PhysicsRayQueryParameters3D.create(from, Vector3(p.x, Terrain.height_at(p.x, p.y) + high, p.y), 1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	return true

func _toward_pad(p: Vector3) -> float:
	return rad_to_deg(atan2(at.x - p.x, at.y - p.z))

# ------------------------------------------------------------------ what stands round it
func _furnish(d: Array, out: Vector2) -> void:
	var r: float = d[3]
	var board := _place(out, -26.0, r + 2.0, 1.7, true)
	if board.y > 1e5:
		board = _place(out, -26.0, r + 2.0, 1.7)
	if board.y < 1e5:
		_notice_board(board, d)
		var by := board + Vector3(at.x - board.x, 0, at.y - board.z).normalized().rotated(Vector3.UP, 1.35) * 2.3
		_port_hand(Vector3(by.x, Terrain.height_at(by.x, by.z), by.z), d)
		_spots.append([Vector2(by.x, by.z), 0.9])
	if d[5] != "":
		var hut := _place(out, 64.0, r + 4.6, 3.3)
		if hut.y < 1e5:
			_office(hut, d)
	for k in 4:
		var p := _place(out, 45.0 + k * 90.0, r + 1.0, 0.5)
		if p.y < 1e5:
			_beacon(p, d)
	var sock := _place(out, 104.0, r + 2.6, 0.7)
	if sock.y < 1e5:
		_windsock(sock, d)
	var fuel := _place(out, -78.0, r + 2.4, 2.0)
	if fuel.y < 1e5:
		_fuel(fuel, d)
	for g in [["dress/parcel_heap", 28.0, 2.6, 1.5, 0.75, Vector3(2.3, 1.4, 2.3)],
			["dress/cart", 40.0, 3.4, 1.5, 1.0, Vector3(1.6, 1.2, 2.6)], ["props/prop_bench", -52.0, 2.0, 1.1, 1.0, Vector3(1.9, 0.9, 0.8)],
			["dress/planter", 18.0, 2.0, 1.0, 1.0, Vector3(1.6, 1.0, 1.0)], ["parcel_stack", -100.0, 3.0, 1.2, 0.66,
			Vector3(1.8, 1.9, 1.2)]]:
		var p := _place(out, g[1], r + float(g[2]), g[3])
		if p.y < 1e5:
			Structures.stand(self, g[0], p - Vector3(0, 0.04, 0), g[5], g[4], {"paint_body": d[9]}, _toward_pad(p))
	# Nobody can see a drawing pin from the other end of the field
	for n in find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh and m.name != "StarFloor" and m.visibility_range_end == 0.0:
			var big := m.mesh.get_aabb().size.length() * m.global_basis.get_scale().x
			if big < 1.6:
				m.visibility_range_end = 26.0 if big < 0.75 else 48.0
				if big < 0.75:
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _office(p: Vector3, d: Array) -> void:
	var b := StaticBody3D.new()
	b.add_to_group("house")
	add_child(b)
	b.position = p
	b.rotation_degrees.y = _toward_pad(p)
	var size := Vector3(4.6, 2.9, 3.6)
	var accent: Color = d[9]
	Build.collider_box(b, Vector3(size.x, 3.4, size.z), Vector3(0, 1.7, 0))
	Build.box(b, Vector3(size.x + 0.7, 0.34, size.z + 0.9), Build.mat((d[6] as Color).darkened(0.2), 0.9, 0.0, 0.0, "stone"), Vector3(0, 0.1, 0.05))
	var mid := Vector3(0, 0.25 + size.y * 0.5, 0)
	match String(d[5]):
		"module":
			Build.box(b, size, Build.mat(Color(0.6, 0.63, 0.68), 0.5, 0.35, 0.0, "plates"), mid)
			Cottage.module(b, size, 0.25, accent)
			_door(b, size, accent)
		"adobe":
			Build.box(b, size, Build.mat(Color(0.86, 0.72, 0.54), 0.95, 0.0, 0.0, "plaster"), mid)
			Cottage.adobe(b, size, accent)
			_door(b, size, accent)
		"dome":
			Build.cyl(b, 2.35, 1.7, Build.mat(Color(0.95, 0.94, 0.92), 0.5, 0.0, 0.0, "plaster"), Vector3(0, 1.1, 0), Vector3.ZERO, 2.3, 32)
			Build.sphere(b, 2.32, Build.mat(Color(0.95, 0.94, 0.92), 0.4, 0.0, 0.0, "plaster"), Vector3(0, 1.95, 0), Vector3(1, 0.62, 1), 28)
			Build.torus(b, 2.24, 2.44, Build.mat(accent, 0.4, 0.1), Vector3(0, 1.95, 0))
			for k in 6:
				var a := k * TAU / 6.0 + 0.52
				var rib := Build.torus(b, 2.3, 2.42, Build.mat(accent, 0.4, 0.1), Vector3(0, 1.95, 0), Vector3(90, rad_to_deg(a), 0))
				rib.scale = Vector3(1, 1, 0.64)
			Build.sphere(b, 0.22, Postlands.m_brass(), Vector3(0, 3.5, 0))
			_door(b, Vector3(size.x, 2.4, 4.5), accent)
		_:
			Build.box(b, size, Build.mat(Color(0.93, 0.88, 0.76) if world != "kaldra" else Color(0.62, 0.52, 0.44), 0.85, 0.0, 0.0, "plaster"), mid)
			Cottage.dress(b, size, accent, 0.25, {"roof": d[5]})
	Cottage.board(b, d[1], Vector3(0, 3.05 if d[5] != "dome" else 2.95,
		size.z * 0.5 + (0.72 if d[5] in ["tiles", "slate", "thatch"] else (0.5 if d[5] == "dome" else 0.22))), (d[7] as Color), "metal",
		(d[8] as Color).lerp(Color.WHITE, 0.3), size.x + 1.2)
	# An aerial, because somebody has to talk the ships down
	var mast := Vector3(-size.x * 0.32, 3.2, -size.z * 0.28)
	var steel := Build.mat(Color(0.55, 0.58, 0.62), 0.4, 0.7)
	Build.cyl(b, 0.05, 4.0, steel, mast + Vector3(0, 1.6, 0), Vector3.ZERO, 0.03, 8)
	for k in 3:
		Build.box(b, Vector3(1.1 - k * 0.3, 0.04, 0.04), steel, mast + Vector3(0, 2.3 + k * 0.5, 0))
	var tip := Build.sphere(b, 0.1, Build.glow(Color(1.0, 0.3, 0.2), 3.0), mast + Vector3(0, 3.66, 0), Vector3.ONE, 10)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamps.append(tip)
	Build.light(b, Vector3(0, 2.5, size.z * 0.5 + 1.3), d[10], 1.5, 7.0)
	OneShadow.of(b)

func _door(b: Node3D, size: Vector3, accent: Color) -> void:
	var z := size.z * 0.5
	Build.box(b, Vector3(1.25, 2.2, 0.16), Build.mat(accent.darkened(0.45), 0.5, 0.2, 0.0, "paint"), Vector3(0.9, 1.3, z + 0.02))
	Build.box(b, Vector3(1.0, 1.95, 0.2), Build.mat(accent, 0.5, 0.1, 0.0, "paint"), Vector3(0.9, 1.22, z + 0.03))
	Build.sphere(b, 0.06, Postlands.m_brass(), Vector3(0.52, 1.2, z + 0.16), Vector3.ONE, 10)
	Build.box(b, Vector3(1.7, 1.15, 0.16), Build.mat(accent.darkened(0.45), 0.5, 0.2, 0.0, "paint"), Vector3(-1.0, 1.65, z + 0.02))
	Build.box(b, Vector3(1.46, 0.92, 0.2), Surf.pane(Color(1.0, 0.84, 0.55), 0.9),
		Vector3(-1.0, 1.65, z + 0.02)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.box(b, Vector3(0.06, 0.92, 0.24), Build.mat(accent.darkened(0.45), 0.5, 0.2), Vector3(-1.0, 1.65, z + 0.02))
	Build.box(b, Vector3(1.9, 0.08, 0.5), Build.mat(accent, 0.6, 0.0, 0.0, "paint"), Vector3(-1.0, 1.02, z + 0.2))

func _beacon(p: Vector3, d: Array) -> void:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = p
	Build.collider_cyl(b, 0.3, 2.6, Vector3(0, 1.3, 0))
	var steel := Build.mat(Color(0.3, 0.32, 0.36), 0.5, 0.6)
	Build.cyl(b, 0.34, 0.3, Build.mat(d[7], 0.7, 0.0, 0.0, "stone"), Vector3(0, 0.12, 0), Vector3.ZERO, 0.28, 16)
	for k in 5:
		Build.cyl(b, 0.1, 0.44, Build.mat(d[8], 0.5) if k % 2 == 0 else steel, Vector3(0, 0.48 + k * 0.44, 0), Vector3.ZERO, -1.0, 12)
	Build.cyl(b, 0.2, 0.1, steel, Vector3(0, 2.5, 0), Vector3.ZERO, -1.0, 14)
	Build.cyl(b, 0.2, 0.08, steel, Vector3(0, 2.98, 0), Vector3.ZERO, 0.06, 14)
	for k in 4:
		var a := k * TAU / 4.0
		Build.cyl(b, 0.015, 0.42, steel, Vector3(sin(a) * 0.17, 2.74, cos(a) * 0.17), Vector3.ZERO, -1.0, 6)
	var lit := Node3D.new()
	b.add_child(lit)
	Build.sphere(lit, 0.14, Build.glow(d[10], 4.0), Vector3(0, 2.74, 0), Vector3(1, 1.2, 1), 12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(lit, Vector3(0, 2.8, 0), d[10], 1.6, 8.0)
	_lamps.append(lit)

func _windsock(p: Vector3, d: Array) -> void:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = p
	Build.collider_cyl(b, 0.2, 4.0, Vector3(0, 2.0, 0))
	var steel := Build.mat(Color(0.75, 0.76, 0.78), 0.4, 0.5)
	Build.cyl(b, 0.07, 5.4, steel, Vector3(0, 2.7, 0), Vector3.ZERO, 0.05, 10)
	Build.cyl(b, 0.3, 0.2, Build.mat(d[7], 0.7, 0.0, 0.0, "stone"), Vector3(0, 0.1, 0), Vector3.ZERO, -1.0, 14)
	var arm := Build.pivot(b, Vector3(0, 5.25, 0), Vector3(0, 40, 0))
	Build.torus(arm, 0.36, 0.41, steel, Vector3(0, 0, 0.45), Vector3(90, 0, 0))
	var sock := Build.pivot(arm, Vector3(0, 0, 0.45))
	var orange := Build.mat((d[9] as Color).lerp(Color(1.0, 0.5, 0.15), 0.5), 0.85, 0.0, 0.0, "cloth")
	var white := Build.mat(Color(0.95, 0.93, 0.88), 0.85, 0.0, 0.0, "cloth")
	var droop := 0.0
	var from := Vector3.ZERO
	for k in 5:
		droop += 7.0
		var dir := Vector3(0, -sin(deg_to_rad(droop)), cos(deg_to_rad(droop)))
		var piece := Build.cyl(sock, 0.38 - k * 0.045, 0.5, orange if k % 2 == 0 else white, from + dir * 0.25, Vector3(90 + droop, 0, 0),
			0.38 - (k + 1) * 0.045, 16)
		piece.name = "Sock%d" % k
		from += dir * 0.5
	Swaying.on(sock, 0.16, 1.9)

func _fuel(p: Vector3, d: Array) -> void:
	var yaw := _toward_pad(p)
	Structures.stand(self, "dress/generator", p, Vector3(2.0, 1.4, 1.2), 1.15, {"paint_body": d[9]}, yaw + 90.0)
	var side := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(yaw + 90.0))
	for k in 3:
		Structures.stand(self, "props/prop_barrel", p + side * (1.75 + (k % 2) * 0.9) + side.cross(Vector3.UP) * (0.3 if k < 2 else 1.1),
			Vector3(0.8, 1.1, 0.8), 0.9, {"wood_plank": (d[9] as Color).lerp(Color(0.56, 0.38, 0.22), 0.45)}, k * 50.0)
	# The hose, run out across the edge of the pad to wherever she parks
	var rubber := Build.mat(Color(0.12, 0.12, 0.14), 0.8, 0.0, 0.0, "rubber")
	var to := Vector3(at.x, 0, at.y)
	var last := p + Vector3(0, 0.3, 0)
	for k in range(1, 10):
		var q := p.lerp(to, k * 0.07) + side * sin(k * 1.1) * 0.45
		q.y = Terrain.height_at(q.x, q.z) + 0.11
		var go := q - last
		Build.cyl(self, 0.06, go.length() + 0.06, rubber, (q + last) * 0.5, Vector3.ZERO, -1.0, 8).basis = Basis(Quaternion(Vector3.UP, go.normalized()))
		last = q
	Build.cyl(self, 0.1, 0.4, Postlands.m_brass(), last, Vector3(80, yaw, 0), 0.05, 10)

# ------------------------------------------------------------------ who is here and what there is to do
func _port_hand(p: Vector3, d: Array) -> void:
	var h: Array = HANDS[world]
	var told := [0]
	NPC.create(self, "port_hand", h[0], "Port hand", p, _toward_pad(p), {"top": d[9], "top2": d[8], "pants": Color(0.24, 0.26, 0.32)}, func():
		var says: Array = [h[1][told[0] % 2]]
		var next := _next_thing()
		if told[0] > 0 or Game.is_quest_done(Contracts.FINALE[world]):
			says.append(next)
		else:
			says.append("It's all on the board there, if you're ever short of something to do.")
		told[0] += 1
		w._talk(says.map(func(s): return [h[0], s])))

static func _state(q: String) -> int:
	return 2 if Game.is_quest_done(q) else (1 if Game.quests.has(q) else 0)

## What there is to do on a world just for the fun of it: [what the board says, how far he has got (0, 1 or 2), what people say of it].
static func pastime(id: String) -> Array:
	var how := func(game: String) -> int: return 2 if Pastime.won(game) else (1 if Pastime.best(game) > 0.0 else 0)
	match id:
		"verdance": return ["Ride the log run", how.call("logs"),
			"Otis is sending the timber down again. By the river, just outside the palisade. He says you can ride it. I say you can fall in."]
		"tessaly": return ["Beat Gudrun at stones", 2 if Stones.wins() > 0 else (1 if Game.flags.has("stones_lost") else 0),
			"Gudrun's out on the lake looking for somebody to beat at stones. Eleven winters, she's won. Eleven!"]
		"solenne": return ["Finds in the Dune Sea, %d of %d" % [DuneDig.found(), DuneDig.RELICS.size()],
			2 if DuneDig.found() >= DuneDig.RELICS.size() else (1 if DuneDig.found() > 0 else 0),
			"Zeb's out in the Dune Sea, east of the oasis, digging up a giant. Take the robot. Zeb likes the robot."]
		"embrys": return ["Light the Cinder Organ", 2 if Game.flags.has("organ_lit") else 0,
			"Have you climbed the Cinder Organ? Out in the fields. Every step's a note. Nobody's ever lit it."]
		"oriel": return ["Giant clams, %d of %d pearls" % [Shallows.got(), Shallows.CLAMS.size()],
			2 if Shallows.got() >= Shallows.CLAMS.size() else (1 if Shallows.got() > 0 else 0),
			"Have you met the clams? Down at the Pearl shallows. Bring a towel."]
		"kaldra": return ["Sort Hedda's scrap with the magnet", how.call("magnet"),
			"Hedda wants somebody to drive the big magnet, over in the scrapfields. It's a crane. You get to drive a CRANE."]
		"halcyon": return ["Keep Juno's ball in the air", how.call("ball"),
			"There's a girl on the new Court with a whistle and a ball the size of a cow. Off the Promenade, west side. Mind your head. Actually, no, use it."]
		"farthing": return ["Take Mrs Abernathy her parcels", how.call("tall"),
			"Dobbs wants a hand getting some parcels over the field to Mrs Abernathy. Only a few, he says. He always says that."]
		"seren": return ["Sing with the flowers", how.call("song"),
			"The flowers past the terrace have been singing again. There are stones across. Go and join in, if you've an ear for it."]
		"jubilee": return ["Whack the Board", how.call("whack"),
			"Barnaby Bo's on the lawn, past the practice rail, with seven barrels and a lot of glue. Take your hammer. Try not to hit the one with wings."]
		"meridian": return ["Catch the falling stars", how.call("starfall"),
			"Old Ephraim's out with his telescope again. Bits of the sky keep landing near him. He'd like somebody to catch them."]
		"haven": return ["Skim a stone further than Bram", how.call("skim"),
			"Mind Bram, down on the little pier. He'll tell you he's skimmed eleven. He tells everybody."]
		"vesper": return ["Bottle some lightning", how.call("jars"),
			"Tilda Ampere's buying lightning. By the jar. East along the flats. It's the place that keeps getting struck."]
	return []

## Everything there is to do on a world: [what kind of thing, what it is called, 0 not begun, 1 under way, 2 done]
static func todo(id: String) -> Array:
	var out := []
	var over := Game.is_quest_done(Contracts.FINALE[id])
	var story := ""
	for q in Game.quests:
		if not Game.quests[q]["done"] and Game.quest_def(q).get("main", false):
			story = Game.quest_def(q)["title"]
	out.append(["story", "The trouble here" if over or story == "" else story, 2 if over else 1])
	var jobs: Array = JOBS[id]
	for i in jobs.size():
		out.append(["town" if i < jobs.size() - 2 else "away", Game.quest_def(jobs[i]).get("title", jobs[i]), _state(jobs[i])])
	out.append(["letter", "The letter in the Undermail", _state("um_" + id)])
	var n := Dressing.cache_count(id) if Dressing.WORLDS.has(id) else Dressing.CACHES
	out.append(["caches", "Courier caches, %d of %d found" % [n, Dressing.CACHES], 2 if n >= Dressing.CACHES else (1 if n > 0 else 0)])
	var past := pastime(id)
	if not past.is_empty():
		out.append(["pastime", past[0], past[1]])
	if QuarterPlans.PLANS.has(id):
		var key := PostRound.key(id)
		out.append(["round", "The post round, %s" % QuarterPlans.PLANS[id]["name"], 2 if Pastime.won(key) else 0])
	var f := Fish.count(id)
	out.append(["fish", "Fish, %d of %d kinds" % [f, Fish.KINDS[id].size()], 2 if f >= Fish.KINDS[id].size() else (1 if f > 0 else 0)])
	var gold := 0
	var all := Contracts.jobs_for(id)
	for j in all:
		if Contracts.rank_of(id, j) == 3:
			gold += 1
	out.append(["contracts", "Contracts, %d of %d at gold" % [gold, all.size()], 2 if gold >= all.size() else (1 if gold > 0 else 0)])
	return out

func _next_thing() -> String:
	for t in todo(world):
		if t[2] == 2:
			continue
		match t[0]:
			"story": return "And you've trouble to see to first. '%s', isn't it?" % t[1]
			"town": return "Somebody in town was asking for a courier. '%s', it said on the slip." % t[1] if t[2] == 0 else "How's '%s' coming along?" % t[1]
			"away": return "There's work through the pass, if you've not been. '%s', they call it." % t[1] if t[2] == 0 else "How's '%s' coming along?" % t[1]
			"letter": return "They say there's a letter still down in the old sorting station. After all this time!"
			"pastime": return pastime(world)[2]
			"caches": return "Couriers used to leave little boxes about for each other. %s, last I counted." % String(t[1]).get_slice(", ", 1).capitalize()
			"fish": return "If you want some peace, there's good fishing near the town. %s, so far." % String(t[1]).get_slice(", ", 1).capitalize()
			"contracts": return "If you want to show off, there's always the contracts. %s so far." % String(t[1]).get_slice(", ", 1).capitalize()
	return "There's nothing left to do! I checked twice. You could just... sit on the bench. It's a good bench."

func _notice_board(p: Vector3, d: Array) -> void:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = p
	b.rotation_degrees.y = _toward_pad(p)
	Build.collider_box(b, Vector3(3.5, 2.6, 0.4), Vector3(0, 1.3, 0))
	var wood := Build.mat(Color(0.42, 0.28, 0.18), 0.8, 0.0, 0.0, "planks")
	var trim := Build.mat(d[9], 0.5, 0.1, 0.0, "paint")
	for x in [-1.62, 1.62]:
		Build.box(b, Vector3(0.16, 3.5, 0.16), wood, Vector3(x, 1.7, 0))
		Build.sphere(b, 0.13, Postlands.m_brass(), Vector3(x, 3.68, 0), Vector3.ONE, 12)
	Build.box(b, Vector3(3.3, 1.75, 0.1), Build.mat(Color(0.7, 0.5, 0.32), 0.95, 0.0, 0.0, "canvas"), Vector3(0, 1.6, 0))
	for g in [[Vector3(3.4, 0.12, 0.16), Vector3(0, 2.5, 0)], [Vector3(3.4, 0.12, 0.16), Vector3(0, 0.7, 0)]]:
		Build.box(b, g[0], trim, g[1])
	for s in [-1, 1]:
		Build.box(b, Vector3(3.9, 0.08, 0.62), trim, Vector3(0, 3.6, 0.24 * s), Vector3(26.0 * s, 0, 0))
	Cottage.board(b, "THINGS TO DO", Vector3(0, 2.96, 0.12), d[7], "metal", (d[8] as Color).lerp(Color.WHITE, 0.35), 2.9)
	var items := todo(world)
	var paper := [Color(0.97, 0.94, 0.86), Color(0.92, 0.95, 0.98), Color(1.0, 0.92, 0.72), Color(0.98, 0.86, 0.82)]
	for i in items.size():
		var row := i / 6
		var x := -1.32 + (i % 6) * 0.53 + (0.0 if row == 0 else 0.06)
		var n := Build.pivot(b, Vector3(x, 1.98 - row * 0.82, 0.07), Vector3(0, 0, [3.0, -4.0, 2.0, -2.0, 5.0][(i * 3) % 5]))
		n.scale = Vector3.ONE * 0.9
		Build.box(n, Vector3(0.5, 0.64, 0.015), Build.mat(paper[(i * 7) % 4], 0.9), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink := Build.mat(Color(0.22, 0.2, 0.26), 0.8)
		for k in 3:
			Build.box(n, Vector3([0.36, 0.3, 0.33][k], 0.035, 0.01), ink,
				Vector3(-0.02, 0.18 - k * 0.1, 0.012)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.sphere(n, 0.035, Postlands.m_red(), Vector3(0, 0.27, 0.02), Vector3.ONE, 8)
		if items[i][2] == 2:
			var tick := Build.glow(Color(0.25, 0.8, 0.4), 0.7)
			Build.box(n, Vector3(0.06, 0.16, 0.02), tick, Vector3(-0.09, -0.17, 0.02),
				Vector3(0, 0, 42)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Build.box(n, Vector3(0.06, 0.34, 0.02), tick, Vector3(0.06, -0.11, 0.02),
				Vector3(0, 0, -34)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(b, Vector3(0, 2.7, 1.1), d[10], 1.1, 4.5)
	Interactable.create(self, p + Vector3(0, 1.2, 0) + Vector3(0, 0, 1.0).rotated(Vector3.UP, deg_to_rad(_toward_pad(p))), "Read the notice board", _read, 2.6)

func _read() -> void:
	var lines := []
	var names := {"story": "THE TROUBLE", "town": "WANTED IN TOWN", "away": "WANTED THROUGH THE PASS"}
	var says := {}
	for t in todo(world):
		var kind: String = t[0]
		if not says.has(kind):
			says[kind] = []
		says[kind].append("%s%s" % [t[1], ["", " (under way)", " (done)"][t[2]]])
	for k in ["story", "town", "away"]:
		if says.has(k):
			lines.append("%s: %s." % [names[k], ", ".join(says[k])])
	lines.append("ALSO: %s." % ". ".join(says["letter"] + says["caches"] + says.get("pastime", []) + says.get("round", []) + says["fish"] + says["contracts"]))
	if todo(world).all(func(t): return t[2] == 2):
		lines = ["Every notice on the board has a tick on it. Across the bottom, in pencil, somebody has written: THANK YOU, COURIER."]
	w._talk(lines.map(func(s): return ["Notice board", s]))
