class_name Contracts
extends Node3D
## Courier contracts: repeatable jobs on a board beside the Tuppence, open once a world's story is finished.
## Express Round: drop parcels at mailboxes round the world's roads against the clock. Lost Property: find eight stray parcels
## by how strong their signal is. Clear-Out: three waves of the local trouble. Each is ranked bronze, silver or gold; the
## ranks add up to a courier rating, which unlocks jackets.

const FINALE := {"verdance": "liftoff", "halcyon": "the_archive", "tessaly": "cold_heart", "solenne": "hostile_director",
	"embrys": "heart_of_forge", "oriel": "ascendant",
	"kaldra": "great_forge", "meridian": "the_lantern", "seren": "the_heartseed", "haven": "final_notice", "vesper": "eye_of_the_storm",
	"farthing": "the_last_post", "jubilee": "the_big_top"}
const CREW := {
	"verdance": ["scrapper", "scrapper", "hornet", "bruiser"], "halcyon": ["trooper", "hornet", "scrapper", "bruiser"],
	"tessaly": ["rimeback", "scrapper", "trooper", "rimeback"],
	"solenne": ["duneborer", "trooper", "scrapper", "bruiser"], "embrys": ["magmite", "trooper", "hornet", "bruiser"],
	"oriel": ["aegis", "trooper", "hornet", "bruiser"],
	"kaldra": ["golem", "trooper", "scrapper", "golem"], "meridian": ["duskhound", "duskhound", "trooper", "bruiser"],
	"seren": ["bulwark", "hornet", "trooper", "bruiser"],
	"haven": ["bulwark", "scrapper", "hornet", "bruiser"], "vesper": ["trooper", "hornet", "duskhound", "bulwark"],
	"farthing": ["boxer", "paperwing", "stamper", "stamper"], "jubilee": ["skittle", "goose", "jack", "goose"],
}
const JOBS := {
	"express": {"name": "Express Round", "icon": "paper-plane-tilt",
	"about": "Drop a parcel at every mailbox on the round. Sprint, dash and don't stop to chat."},
	"lost": {"name": "Lost Property", "icon": "package", "about": "Eight parcels have gone astray. Follow the signal: the warmer it gets, the closer you are."},
	"clear": {"name": "Clear-Out", "icon": "sword", "about": "Three waves of local trouble, toughened up to match you. Finish them all, fast."},
	"patrol": {"name": "Space Patrol", "icon": "rocket-launch",
	"about": "Take the Tuppence up and clear the sky above this world. Different trouble on every world."},
	"clear2": {"name": "Clear-Out: Overtime", "icon": "fire", "about": "The same again, only more of them, and angrier. For couriers with something to prove."},
}
const RANKS := ["", "BRONZE", "SILVER", "GOLD"]
const RANK_COLORS := [Color(0.5, 0.55, 0.6), Color(0.85, 0.55, 0.32), Color(0.8, 0.86, 0.92), Color(1.0, 0.82, 0.3)]
## [name, rating needed, jacket, trousers]
const JACKETS := [
	["Vega Red", 0, Color(0.66, 0.17, 0.12), Color(0.55, 0.15, 0.12)],
	["Midnight Post", 4, Color(0.12, 0.18, 0.36), Color(0.1, 0.13, 0.24)],
	["Verdance Green", 10, Color(0.16, 0.42, 0.22), Color(0.3, 0.26, 0.16)],
	["Hi-Vis", 18, Color(0.98, 0.5, 0.06), Color(0.16, 0.17, 0.2)], ["Keeper Pearl", 28, Color(0.88, 0.9, 0.9), Color(0.16, 0.5, 0.5)],
	["Storm Violet", 42, Color(0.38, 0.2, 0.56), Color(0.2, 0.16, 0.32)],
	["Gold Class", 60, Color(0.86, 0.62, 0.16), Color(0.14, 0.12, 0.14)],
	["Tube Post Blue", 1000, Color(0.1, 0.24, 0.46), Color(0.72, 0.54, 0.24)], ["Champion Gold", 1001, Color(0.93, 0.66, 0.16), Color(0.9, 0.86, 0.76)],
]

var level: Node
var world := ""
var job := ""
var drops: Array[Vector3] = []
var par: Array = []            # seconds for gold, silver and bronze

var _t := 0.0
var _nodes: Array[Node3D] = []
var _left := 0
var _wave := 0
var _foes: Array = []
var _hurt := 0.0
var _hp := 0.0
var _centre := Vector3.ZERO
var _beep := 0.0
var _marker: Node3D

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or not ("menus" in scene) or not FINALE.has(Game.location) or scene.has_node("Contracts"):
		return
	if not Game.markers.has("ship_hatch"):
		return
	var c := Contracts.new()
	c.name = "Contracts"
	c.level = scene
	c.world = Game.location
	scene.add_child(c)

static func here() -> Contracts:
	var s := (Engine.get_main_loop() as SceneTree).current_scene
	return s.get_node_or_null("Contracts") if s else null

static func roads(w: String) -> Array:
	match w:
		"verdance": return Terrain.PATHS
		"tessaly": return Glacier.PATHS
		"solenne": return Dunes.PATHS
		"embrys": return Ashlands.PATHS
		"oriel": return Tidelands.PATHS
		"kaldra": return Foundry.PATHS
		"meridian": return Twilight.PATHS
		"haven": return Homeland.PATHS
		"farthing": return Postlands.PATHS
		"jubilee": return Fairground.PATHS
	return []

static func jobs_for(w: String) -> Array:
	return ["express", "lost", "clear", "patrol"] if not roads(w).is_empty() else ["clear", "clear2", "patrol"]

static func rank_of(w: String, j: String) -> int:
	return int(Game.flags.get("job_%s_%s" % [w, j], 0))

static func best_of(w: String, j: String) -> float:
	return float(Game.flags.get("jobtime_%s_%s" % [w, j], 0.0))

static func rating() -> int:
	var n := 0
	for w in FINALE:
		for j in jobs_for(w):
			n += rank_of(w, j)
	return n

static func golds() -> int:
	var n := 0
	for w in FINALE:
		for j in jobs_for(w):
			if rank_of(w, j) == 3:
				n += 1
	return n

## Two are not for a rating. The blue one is for delivering every lost letter in the Undermail, the gold one for winning every pastime.
static func owns(j: Array) -> bool:
	match int(j[1]):
		1000: return Game.flags.has("undermail_all")
		1001: return Game.flags.has("pastimes_all")
	return rating() >= int(j[1])

static func jacket() -> int:
	return clampi(int(Game.flags.get("jacket", 0)), 0, JACKETS.size() - 1)

## Dresses Jax in the jacket the player has picked.
static func wear(p: Player) -> void:
	if p and p.model:
		p.model.recolour(JACKETS[jacket()][2], JACKETS[jacket()][3])

func is_open() -> bool:
	return Game.is_quest_done(FINALE[world])

func _ready() -> void:
	var hatch: Vector3 = Game.markers["ship_hatch"].global_position
	var at := hatch + Vector3(-5.2, 0, -1.0)
	at.y = Terrain.height_at(at.x, at.z)
	var board := StaticBody3D.new()
	add_child(board)
	board.global_position = at
	board.rotation.y = PI * 0.85
	board.add_to_group("notice")
	var wood := Build.mat(Color(0.42, 0.28, 0.17), 0.85, 0.0, 0.0, "planks")
	for sx in [-1, 1]:
		Build.box(board, Vector3(0.16, 2.7, 0.16), wood, Vector3(sx * 1.25, 1.2, 0))
	Build.box(board, Vector3(2.7, 1.6, 0.12), wood, Vector3(0, 1.6, 0))
	Build.box(board, Vector3(2.9, 0.18, 0.5), Build.mat(Color(0.7, 0.2, 0.15), 0.6, 0.0, 0.0, "tiles"), Vector3(0, 2.55, 0.05), Vector3(14, 0, 0))
	for k in 6:
		var note := Build.box(board, Vector3(0.52, 0.6, 0.02), Build.mat([Color(0.97, 0.94, 0.85), Color(1.0, 0.88, 0.5),
			Color(0.75, 0.9, 0.95)][k % 3], 0.8), Vector3(-0.85 + (k % 3) * 0.85, 1.95 - (k / 3) * 0.72, 0.075),
			Vector3(0, 0, [4, -3, 2, -5, 3, -2][k]))
		Build.sphere(note, 0.035, Build.mat(Color(0.85, 0.2, 0.18), 0.4), Vector3(0, 0.25, 0.02), Vector3.ONE, 8)
	Build.label(board, "CONTRACTS", Vector3(0, 2.86, 0.1), UI.GOLD, 64, false)
	Build.light(board, Vector3(0, 2.6, 0.9), Color(1.0, 0.85, 0.6), 0.9, 4.0)
	Build.collider_box(board, Vector3(2.7, 2.6, 0.3), Vector3(0, 1.3, 0))
	Interactable.create(self, at + Vector3(0, 1.0, 0) + board.basis * Vector3(0, 0, 1.0), "Courier contracts", _use, 2.8, func(): return job == "")
	_marker = Node3D.new()
	add_child(_marker)
	level.player.died.connect(func(): stop("Contract failed. The board will take you back whenever you're ready."))
	wear.call_deferred(level.player)

func _use() -> void:
	if is_open():
		level.menus.open("contracts")
	else:
		Game.notify.emit("Finish this world's story first, and the board will have work for you.", UI.GOLD)

# ------------------------------------------------------------------ starting and stopping
func start(id: String) -> void:
	stop("")
	if id == "patrol":
		_take_off()
		return
	job = id
	_t = 0.0
	_left = 0
	_hurt = 0.0
	_hp = Game.health
	var from: Vector3 = level.player.global_position
	match id:
		"express": _start_express(from)
		"lost": _start_lost(from)
		_: _start_clear(from)
	Sfx.play("objective")
	Sfx.set_music("battle" if id.begins_with("clear") else "explore")
	level.hud.show_area(String(JOBS[id]["name"]).to_upper())
	_show()

## Up into orbit: the flight brings Jax back here when it is done.
func _take_off() -> void:
	level.player.controls_enabled = false
	Game.flags["flight_leg"] = "patrol_" + world
	Game.has_position = false
	Game.save_game()
	Sfx.play("ship_launch", 0.0)
	await level.hud.fade_to(1.0, 0.9).finished
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/flight.tscn")

## Writes down a rank and pays for it. Returns the credits earned.
static func record(w: String, id: String, rank: int, time: float) -> int:
	var old := rank_of(w, id)
	var best := best_of(w, id)
	var before := rating()
	if rank > old:
		Game.flags["job_%s_%s" % [w, id]] = rank
	if best <= 0.0 or time < best:
		Game.flags["jobtime_%s_%s" % [w, id]] = time
	var pay: int = [0, 90, 150, 240][rank] + (150 if rank > old else 0)
	Game.add_credits(pay)
	Game.add_xp([0, 80, 130, 200][rank])
	for j in JACKETS:
		if before < j[1] and rating() >= j[1]:
			Game.notify.emit("New jacket: %s  -  wear it from the Stamps page of the menu" % j[0], UI.CYAN)
	Album.check()
	Game.save_game()
	return pay

func stop(why: String) -> void:
	if job == "":
		return
	job = ""
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	for f in _foes:
		if is_instance_valid(f):
			f.queue_free()
	_foes.clear()
	drops.clear()
	Game.job_title = ""
	Game.job_marker = null
	level.hud.timer_text = ""
	level.hud._refresh_objective()
	Sfx.set_music(Sfx.WORLD_MUSIC.get(Sfx.world_kind, Sfx.world_kind))
	if why != "":
		Game.notify.emit(why, UI.GOLD)

func _show() -> void:
	Game.job_title = String(JOBS[job]["name"])
	match job:
		"express": Game.job_text = "Deliver to the marked mailbox  (%d / %d)" % [drops.size() - _left, drops.size()]
		"lost": Game.job_text = "Find the stray parcels  (%d / %d)" % [drops.size() - _left, drops.size()]
		_: Game.job_text = "Wave %d of 3  -  %d left" % [_wave, _foes.size()]

func _dry(p: Vector2) -> bool:
	var h := Terrain.height_at(p.x, p.y)
	if h < Terrain.water_level + 0.4 and Terrain.water_level > -50.0:
		return false
	return absf(Terrain.height_at(p.x + 1.5, p.y) - h) < 1.2 and absf(Terrain.height_at(p.x, p.y + 1.5) - h) < 1.2

func _start_express(from: Vector3) -> void:
	# Junctions and bends of the roads, well spread out, visited in a sensible order
	var spots: Array[Vector2] = []
	for path in roads(world):
		for v in path:
			var p := v as Vector2
			if not _dry(p) or p.distance_to(Vector2(from.x, from.z)) < 26.0:
				continue
			var ok := true
			for s in spots:
				if s.distance_to(p) < 42.0:
					ok = false
			if ok:
				spots.append(p)
	var at := Vector2(from.x, from.z)
	var length := 0.0
	while not spots.is_empty() and drops.size() < 7:
		var best := 0
		for i in spots.size():
			if spots[i].distance_to(at) < spots[best].distance_to(at):
				best = i
		var p := spots[best]
		spots.remove_at(best)
		length += at.distance_to(p)
		at = p
		drops.append(Vector3(p.x, Terrain.height_at(p.x, p.y), p.y))
	par = [length / 7.6 + 8.0, length / 5.6 + 14.0, length / 3.6 + 25.0]
	_left = drops.size()
	_next_box()

func _next_box() -> void:
	var at := Tidy.clear(_marker, drops[drops.size() - _left], 0.7)
	drops[drops.size() - _left] = at
	var n := Models.place(self, "post_box", at, 0.0, 1.35)
	_nodes.append(n)
	var beam := Build.cyl(n, 0.9, 26.0, Build.glow(Color(1.0, 0.75, 0.3, 0.16), 1.0), Vector3(0, 13, 0), Vector3.ZERO, 1.3, 20)
	beam.name = "Beam"
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.global_position = at + Vector3.UP * 2.4
	Game.job_marker = _marker

func _start_lost(from: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("lost" + world)
	var space := get_world_3d().direct_space_state
	var tries := 0
	while drops.size() < 8 and tries < 4000:
		tries += 1
		var p := Vector2(from.x, from.z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(24.0, 105.0)
		if maxf(absf(p.x), absf(p.y)) > 165.0 or not _dry(p) or _road_gap(p) > 26.0 or _road_gap(p) < 5.0:
			continue
		var h := Terrain.height_at(p.x, p.y)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, h + 25.0, p.y), Vector3(p.x, h - 1.0, p.y), 1))
		if hit.is_empty() or absf(hit.position.y - h) > 0.3:
			continue
		var ok := true
		for d in drops:
			if Vector2(d.x, d.z).distance_to(p) < 24.0:
				ok = false
		if ok:
			drops.append(Vector3(p.x, h, p.y))
	for d in drops:
		var n := Postlands.parcel(self, d, Vector3(0.8, 0.6, 0.7), d.x * 20.0)
		n.collision_layer = 0
		Build.sphere(n, 0.08, Build.glow(Color(1.0, 0.7, 0.3), 3.0), Vector3(0, 0.75, 0), Vector3.ONE, 10)
		_nodes.append(n)
	_left = drops.size()
	par = [100.0, 165.0, 300.0]
	Game.job_marker = null

func _road_gap(p: Vector2) -> float:
	var best := 1e9
	for path in roads(world):
		for i in range(path.size() - 1):
			var a: Vector2 = path[i]
			var ab: Vector2 = path[i + 1] - a
			best = minf(best, p.distance_to(a + ab * clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.01), 0.0, 1.0)))
	return best

func _start_clear(from: Vector3) -> void:
	_centre = from
	_wave = 0
	par = [50.0, 85.0, 160.0] if job == "clear" else [80.0, 130.0, 220.0]
	Game.job_marker = null
	_next_wave()

func _next_wave() -> void:
	_wave += 1
	_foes.clear()
	var crew: Array = CREW[world]
	var n := 3 + _wave + (2 if job == "clear2" else 0)
	var tough := pow(Game.damage_multiplier(), 0.9) * (1.35 if job == "clear2" else 1.0)
	var placed := 0
	for i in 60:
		if placed >= n:
			break
		var a := i * 2.399
		var p := _centre + Vector3(cos(a), 0, sin(a)) * (9.0 + (i % 5) * 2.2)
		var h := Terrain.height_at(p.x, p.z)
		if absf(h - _centre.y) > 3.5 or (h < Terrain.water_level + 0.3 and Terrain.water_level > -50.0):
			continue
		var kind: String = crew[placed % 3] if placed < n - 1 or _wave < 3 else crew[3]
		var boss := placed == n - 1 and _wave == 3
		var e := Enemy.create(kind, Vector3(p.x, h + (4.5 if kind in ["hornet", "paperwing"] else 0.5), p.z), boss, "Shift Supervisor" if boss else "")
		e.aggro_range = 70.0
		level.add_child(e)
		e.max_hp *= maxf(1.0, tough / Game.toughness())
		e.hp = e.max_hp
		e.cfg = e.cfg.duplicate()
		e.cfg["damage"] = float(e.cfg["damage"]) * maxf(1.0, Game.max_health / 230.0 / Game.threat())
		e.active = true
		e.defeated.connect(_on_down)
		_foes.append(e)
		FX.ring(e.global_position, Color(1.0, 0.6, 0.35), 2.6, 0.4)
		placed += 1
	if _wave > 1:
		Game.notify.emit("Wave %d!" % _wave, UI.ORANGE)
		Game.heal(Game.max_health * 0.2)

func _on_down(e: Enemy) -> void:
	_foes.erase(e)
	if job == "":
		return
	if _foes.is_empty():
		if _wave >= 3:
			_finish()
			return
		_next_wave()
	_show()

# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	if job == "" or level.player.dead or level.dialogue.active or level.menus.is_open():
		return
	_t += delta
	if Game.health < _hp:
		_hurt += _hp - Game.health
	_hp = Game.health
	var k := 0
	while k < 3 and _t > par[k]:
		k += 1
	var hud: HUD = level.hud
	if k >= 3:
		stop("Out of time. The board will take you back whenever you're ready.")
		Sfx.sting("death")
		return
	hud.timer_text = "%s   %s until %s" % [_clock(_t), RANKS[3 - k], _clock(par[k])]
	hud.timer_color = RANK_COLORS[3 - k]
	var p: Vector3 = level.player.global_position
	if job == "express":
		var at := drops[drops.size() - _left]
		if Vector2(p.x - at.x, p.z - at.z).length() < 3.2 and absf(p.y - at.y) < 5.0:
			_drop_off(at)
	elif job == "lost":
		_search(delta, p)
	elif not job.is_empty():
		for f in _foes.duplicate():
			if not is_instance_valid(f):
				_foes.erase(f)
				_on_down(null)
				break

func _drop_off(at: Vector3) -> void:
	_left -= 1
	var n: Node3D = _nodes.back()
	n.get_node("Beam").visible = false
	FX.flash(at + Vector3.UP * 1.6, UI.GOLD, 1.2, 0.3)
	FX.ring(at + Vector3.UP * 0.2, UI.GOLD, 4.0, 0.4)
	Sfx.play("pickup", 0.0, 0.9 + 0.08 * (drops.size() - _left))
	if _left <= 0:
		_finish()
	else:
		_next_box()
		_show()

func _search(delta: float, p: Vector3) -> void:
	var near := 1e9
	var at := -1
	for i in _nodes.size():
		if is_instance_valid(_nodes[i]) and _nodes[i].visible:
			var d := _nodes[i].global_position.distance_to(p)
			if d < near:
				near = d
				at = i
	if at < 0:
		return
	var heat := clampf(1.0 - near / 60.0, 0.0, 1.0)
	level.hud.timer_text += "\nSignal: %s" % ("BURNING HOT" if near < 8.0 else "HOT" if near < 18.0 else "WARM" if near < 34.0 else "COOL" if near < 60.0 else "COLD")
	_beep -= delta
	if _beep <= 0.0:
		_beep = lerpf(1.6, 0.16, heat)
		Sfx.play("ui", -10.0, lerpf(0.8, 1.9, heat))
	if near < 2.4:
		_nodes[at].visible = false
		_left -= 1
		FX.flash(_nodes[at].global_position + Vector3.UP * 0.5, UI.GOLD, 1.0, 0.3)
		Sfx.play("pickup", 0.0, 1.1)
		if _left <= 0:
			_finish()
		else:
			_show()

static func _clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]

func _finish() -> void:
	var id := job
	var rank := 3 if _t <= par[0] else (2 if _t <= par[1] else 1)
	var time := _t
	var clean := _hurt <= 0.0
	stop("")
	var before := rating()
	var old := rank_of(world, id)
	var best := best_of(world, id)
	if rank > old:
		Game.flags["job_%s_%s" % [world, id]] = rank
	var record := best <= 0.0 or time < best
	if record:
		Game.flags["jobtime_%s_%s" % [world, id]] = time
	if id.begins_with("clear") and clean:
		Game.flags["clean_sweep"] = true
	var pay: int = [0, 90, 150, 240][rank] + (150 if rank > old else 0)
	level.hud.show_area("%s\n%s" % [RANKS[rank], _clock(time)])
	Sfx.sting("victory" if rank == 3 else "mission")
	Game.add_credits(pay)
	Game.add_xp([0, 80, 130, 200][rank])
	Game.notify.emit("%s: %s in %s   +%d credits%s" % [JOBS[id]["name"], RANKS[rank].capitalize(), _clock(time), pay,
		"   New best!" if record else ""], RANK_COLORS[rank])
	for j in JACKETS:
		if before < j[1] and rating() >= j[1]:
			Game.notify.emit("New jacket: %s  -  wear it from the Stamps page of the menu" % j[0], UI.CYAN)
	Album.check()
	Game.save_game()
