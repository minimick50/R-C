class_name Skyland
extends Frontier
## New islands for the two worlds that have no ground. There is no pass and no cliff: the islands are part of the world's own list
## (Skyport.MESAS, Garden.ISLES), and this only furnishes them. Places are given in the world's own x and z.

var title := ""
var news := ""

static func add_sky(scene: Node) -> void:
	var s: String = {"halcyon": "wharf", "seren": "choir"}.get(Game.location, "")
	if s == "" or scene == null or not ("player" in scene) or not ("triggers" in scene) or scene.has_node("Skyland"):
		return
	var f := (load("res://scripts/frontier/%s.gd" % s) as GDScript).new() as Skyland
	f.name = "Skyland"
	f.w = scene
	scene.add_child(f)

func _ready() -> void:
	_rng.seed = hash("skyland" + title)
	var t0 := Time.get_ticks_msec()
	build()
	restore()
	print("%s built in %d ms" % [title, Time.get_ticks_msec() - t0])

func _exit_tree() -> void:
	pass

func at(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, Terrain.height_at(x, z) + lift, z)

func turn(deg: float) -> float:
	return deg

func road_distance(_q: Vector2) -> float:
	return 1e9

func way_to(goal: Node3D) -> Node3D:
	return goal

## Is Jax out here?
func here_now(_at: Vector3) -> bool:
	return false

func _process(delta: float) -> void:
	tick(delta)
	_tick_t -= delta
	if _tick_t > 0.0:
		return
	_tick_t = 0.4
	if w == null or w.player == null:
		return
	var is_in := here_now(w.player.global_position)
	if is_in != _was_in:
		_was_in = is_in
		if is_in:
			Game.flags["seen_" + title] = true
			w.hud.show_area(title)
	if _news_t > 0.0 and not get_tree().paused and w.player.controls_enabled:
		_news_t -= 0.4
		if _news_t <= 0.0 and not Game.flags.has("seen_" + title) and not Game.flags.has("news_" + title) and Game.play_time > 60.0:
			Game.flags["news_" + title] = true
			Game.notify.emit(news, Color(1.0, 0.8, 0.35))
	point_markers()
