class_name Townsfolk
extends Node3D
## The people of a town. They walk the lanes round whatever is really standing there, stop, talk to each other, and have a word for
## Jax as he goes by: about the trouble, or the letter that came at last, or how it is now that it is over. One of them is a child.
##
## The ground is worked out once, on arrival: a grid of footholds tested against everything solid. Townsfolk.route finds the way
## between two of them, and the named folk who wander use it too.

const CELL := 1.0
const REACH := 32.0
const MORE := 4                  # how many live in the new quarter, one of them a child

## [middle of town, how many people, the quest that ends the story here, colours they wear]
const TOWNS := {
	"verdance": [Vector2(0, 0), 5, "liftoff", [Color(0.36, 0.5, 0.3), Color(0.62, 0.42, 0.24), Color(0.3, 0.42, 0.5)]],
	"halcyon": [Vector2(0, 30), 6, "the_archive", [Color(0.34, 0.6, 0.78), Color(0.86, 0.54, 0.26), Color(0.62, 0.36, 0.56)]],
	"tessaly": [Vector2(-30, 58), 4, "cold_heart", [Color(0.75, 0.32, 0.22), Color(0.25, 0.42, 0.6), Color(0.85, 0.62, 0.25)]],
	"solenne": [Vector2(-45, 72), 5, "hostile_director", [Color(0.2, 0.55, 0.58), Color(0.86, 0.56, 0.24), Color(0.72, 0.3, 0.3)]],
	"embrys": [Vector2(-58, 98), 4, "heart_of_forge", [Color(0.55, 0.3, 0.2), Color(0.8, 0.46, 0.16), Color(0.34, 0.36, 0.42)]],
	"oriel": [Vector2(-58, 100), 5, "ascendant", [Color(0.3, 0.6, 0.72), Color(0.86, 0.5, 0.5), Color(0.92, 0.84, 0.66)]],
	"kaldra": [Vector2(-58, 96), 4, "great_forge", [Color(0.52, 0.38, 0.3), Color(0.3, 0.42, 0.52), Color(0.72, 0.52, 0.24)]],
	"meridian": [Vector2(-60, 100), 4, "the_lantern", [Color(0.5, 0.3, 0.46), Color(0.26, 0.38, 0.52), Color(0.76, 0.5, 0.3)]],
	"haven": [Vector2(-56, 104), 5, "final_notice", [Color(0.86, 0.5, 0.2), Color(0.3, 0.52, 0.42), Color(0.4, 0.46, 0.66)]],
	"vesper": [Vector2(-120, 120), 3, "eye_of_the_storm", [Color(0.72, 0.6, 0.22), Color(0.3, 0.38, 0.46), Color(0.55, 0.3, 0.26)]],
	"farthing": [Vector2(-96, 100), 3, "the_last_post", [Color(0.6, 0.3, 0.25), Color(0.45, 0.4, 0.62), Color(0.35, 0.5, 0.36)]],
	"jubilee": [Vector2(-92, 98), 5, "the_big_top", [Color(0.8, 0.36, 0.56), Color(0.3, 0.6, 0.66), Color(0.9, 0.7, 0.28)]],
}

## What there is to say. "now" while the trouble lasts, "after" once it is over, "letter" once the town's lost letter has come.
const TALK := {
	"verdance": {
		"now": ["Mind the moss. It minds you.", "The diggers start at six. In the MORNING.",
		"You're the courier! You're shorter than your ship.", "My roof was over there yesterday.", "If it's yellow and it's humming, run."],
		"after": ["Quiet, isn't it? I keep waking up to check.", "They left a digger behind. The kids have named it Susan.",
		"I can hear frogs again. I'd forgotten I don't like frogs."],
		"letter": ["The Marshal kicked the gate on the left. It OPENED.", "Fen waved at the lamp last night. Waved!"],
		"kid": ["Is he a bat or a robot?", "I can jump nearly as high as you.", "Do the spinny thing!"]},
	"halcyon": {
		"now": ["Mind the edge. There's rather a lot of it.", "Docking fee's gone up. While you were docking.",
		"I came for a day. That was the spring before last.", "The security's all in yellow now. It suits nobody.",
		"Don't look down. Look at the hats! Lovely hats."],
		"after": ["The Archive's OPEN. I went in and read a book about bread.", "Yellow's gone out of fashion overnight. Funny, that.",
		"I leaned on a railing today. Just to celebrate."],
		"letter": ["Read the sign over Mags's till. Go on. Very quietly.", "NO REFUNDS. I've had it put on a mug."],
		"kid": ["I dropped a grape off the edge. It's STILL FALLING.", "Can your ship do a loop? Mum says no. Can it?",
		"I'm going to live in the clouds. I mean, lower clouds."]},
	"tessaly": {
		"now": ["Can't stop. If I stop I freeze.", "Hat. HAT. Where is your hat?", "The boiler's making the noise again.",
		"Soup's at noon. It's always the same soup.", "Something's been knocking under the ice."],
		"after": ["Warm toes. Both of them. Both FEET, I mean.", "The knocking stopped. I sort of miss it.",
		"It's nearly above freezing. I might take off a scarf."],
		"letter": ["Tove's talking to the boiler. The boiler's never been better.", "The fourth bolt! Of course it was the fourth bolt."],
		"kid": ["I built a snow Pip. It fell over. It was very like him.", "Do your ears get cold? Do you HAVE ears?", "Race you to the generator!"]},
	"solenne": {
		"now": ["Shade's free. Everything else, ask.", "Three caravans late. That's not weather.",
		"Drink something. You look like a raisin.", "The sand gets in the bread. We call it seasoning.",
		"They told us the sky ended there."],
		"after": ["A caravan came in singing! Badly, but singing.", "The radio works. It's mostly my cousin.",
		"New people every week now. I've run out of cups."],
		"letter": ["There's water behind the well house. You didn't hear it from me.", "The Elder's been humming. The Elder does not hum."],
		"kid": ["My camel can beat your ship.", "Is space hot or cold? Mum says both.", "Can I hold the hammer? I'll be careful. I won't be."]},
	"embrys": {
		"now": ["Don't sit there. Don't sit anywhere, really.", "It's not smoke, it's atmosphere.",
		"Eyebrows? Haven't had any since spring.", "That's lava. That's also lava.", "The refinery never sleeps, so nor do we."],
		"after": ["The serpent went by last night. Didn't eat anyone. Lovely.", "Shift ends at five now. I don't know what to DO at five.",
		"You can smell the glass cooling. Like rain, but expensive."],
		"letter": ["There's a peg with the lad's name on it. Don't tell Otto we've seen.", "Otto smiled. We all went and checked the gauges."],
		"kid": ["I'm allowed in the forge when I'm twelve. I'm nine and three quarters.",
		"I found a rock and it was a different rock INSIDE.", "Your robot's hot. I mean his casing."]},
	"oriel": {
		"now": ["Tide's in. Or out. One of the two.", "Careful, the path shines when it's wet.",
		"Ships in the north bay, and not one of them waves.", "I dreamt about the deep place again.",
		"Fresh kelp! It's better than it sounds. It isn't."],
		"after": ["The causeway's lit all night. I go and stand on it.", "No more grey ships. The fish have come back to look.",
		"I took the boards off my windows. There's a VIEW."],
		"letter": ["Who hung the red lamp outside the end house? It's lovely.", "Miss Perla's got visitors. Miss PERLA."],
		"kid": ["I caught a crab and it caught me back.", "Do you like swimming? You look like you like swimming.",
		"If you listen to that shell it's just a shell."]},
	"kaldra": {
		"now": ["Mind your head. Everything here's a girder.", "They're cutting up the mountain and calling it progress.",
		"I had a hammer. Somebody's borrowed my hammer.", "Third shift. Or first. What day is it?", "Hear that? That's a bearing going."],
		"after": ["The Titan nodded at me. I nodded back. What else can you do?", "The harvesters make very good sheds.",
		"Quietest it's been in years, and it's still deafening."],
		"letter": ["The big spoon's back on the anvil where it belongs.", "There's a very tidy hole in the canteen now. We put a plant in it."],
		"kid": ["When I grow up I'm going to be a crane.", "My dad can lift a truck. A SMALL truck.", "Clang clang clang! That's my name in hammer."]},
	"meridian": {
		"now": ["Morning. Or evening. It's always both.", "Forty credits for a road! It's a ROAD.", "The woollies don't like the drones.",
		"Sit, sit. The kettle's older than the road.", "Walk on the warm side."],
		"after": ["The Lantern's lit. You can see it from under a blanket.", "No toll, no tollman. We held a small feast.",
		"I might walk all the way this time. I say that every time."],
		"letter": ["Everybody's singing the last verse. Nobody knows how to stop.", "It HAD an ending! All these years it had an ending."],
		"kid": ["That woolly's called Gerald. So's that one.", "Are we nearly there? Is anybody?", "I've never seen night. I've seen it from here."]},
	"haven": {
		"now": ["Jax! You still owe me a window. I have kept count.", "They took my kettle. A KETTLE. It had a tag on it.",
		"Look at the size of you. Look at the HAIR.", "Read before you sign, that's all I'm saying.",
		"The field's humming. Fields shouldn't."],
		"after": ["Kettle's back! It's got a tag on it. I'm keeping the tag.", "First harvest we've owned in a year.",
		"You'll stay for supper. That wasn't a question."],
		"letter": ["Three chicks! Left of the falls. Ask Kito. Actually don't, you'll be there all day.", "The Ranger's sharpened a new pencil. It's serious."],
		"kid": ["You used to live HERE? That's so normal.", "My gran says you broke that fence.", "When I'm a courier I'm having TWO robots."]},
	"vesper": {
		"now": ["Gust of ninety. Write it down.", "Hold on to something. Not me.", "The Syndicate came again. We wrote that down too.",
		"If your feathers stand up, lie down.", "Tea? It's horizontal, but it's hot."],
		"after": ["Calm. Force two. I don't trust it.", "I hung washing OUT. It was still there!", "We've had to invent a word for 'nice day'."],
		"letter": ["Hollis was on the roof till morning. Just looking up.", "Best reading we've ever logged, that. 'Stars.'"],
		"kid": ["I've been struck twice! Nearly.", "I'm holding on to the railing. It's a GAME.", "Can he fly in this? Can he? Can he?"]},
	"farthing": {
		"now": ["I'm not lost. I'm misfiled.", "Mind the drones. They're very thorough.", "Whatever you do, don't stand still near tape.",
		"I've been here so long I've got a shelf.", "Is that your handwriting? It explains a lot."],
		"after": ["I'm going home! First class!", "It says 'thank you' now, the big one. After every parcel.",
		"They're delivering again. I got a birthday card. It's from when I was six."],
		"letter": ["Clementine sat down. For a whole afternoon. We tiptoed.", "Somebody's put a cushion on the Returns Desk chair."],
		"kid": ["I posted myself! It WORKED!", "I've got eleven stamps on. That one's a dinosaur.", "Do you know the way to anywhere?"]},
	"jubilee": {
		"now": ["Free entry! I can't find the exit.", "I've won nothing nine times. I'm due.", "That duck looked at me.",
		"Don't play the wheel. I've still got one shoe.", "The candyfloss is the only honest thing here."],
		"after": ["I won a bear! An actual BEAR! The toy sort!", "The way out's open. I'm staying for one more go.", "It's much more fun when you can win."],
		"letter": ["Forty-one! Somebody finally called forty-one!", "Wren's been round with the prize three times. Everyone claps every time."],
		"kid": ["I went on the Comet FOUR TIMES. I was sick TWICE.", "Can I have a go on your boots?", "That horse is the fast one. I've tested."]},
}

static var here: Townsfolk

var world := ""
var mid := Vector2.ZERO
var ready_to_walk := false
var _grid := AStarGrid2D.new()
var _floor := {}                 # cell -> height of the ground there
var _open: Array[Vector2i] = []
var _people: Array[Walker] = []
var _room := _body()             # kept here and not in the survey, which may be cut short by leaving
var _said: Array[String] = []
var _names: Array[NPC] = []
var _turn := 0.0                 # how long until another of them may speak up

static func add_to(scene: Node) -> void:
	if scene == null or not ("player" in scene) or not TOWNS.has(Game.location) or scene.has_node("Townsfolk"):
		return
	var t := Townsfolk.new()
	t.name = "Townsfolk"
	t.world = Game.location
	t.mid = TOWNS[t.world][0]
	scene.add_child(t)

func _ready() -> void:
	here = self
	for k in 9:
		await get_tree().physics_frame
	await _survey()
	if not is_inside_tree() or _open.size() < 40:
		return
	ready_to_walk = true
	var wears: Array = TOWNS[world][3]
	for i in TOWNS[world][1]:
		_people.append(Walker.make(self, i, i == 0, wears[i % wears.size()], mid))
	var site := Quarter.site(world)
	if not site.is_empty():
		for i in MORE:
			_people.append(Walker.make(self, i + 5, i == 0, (wears[(i + 1) % wears.size()] as Color).lightened(0.12), site["at"]))
	for n in get_tree().get_nodes_in_group("npc"):
		var who := n as NPC
		if who:
			_names.append(who)
		if who and who.wander and who.interact_point:
			_give_more(who)
			# Anybody who was put down inside a stall comes out of it
			if not _free(who.position):
				var c := _near_cell(who.position)
				if c.x != 999:
					who.position = Vector3(mid.x + c.x * CELL, _floor[c], mid.y + c.y * CELL)
					who._home = who.position
					who._target = who.position

func _process(delta: float) -> void:
	_turn = maxf(0.0, _turn - delta)

func _exit_tree() -> void:
	if here == self:
		here = null

## Tries every foothold: is there a floor near the ground, and room for a person on it?
func _survey() -> void:
	# The old town, the new quarter, and the road from one to the other
	var parts := [[Vector2.ZERO, REACH]]
	var s := Quarter.site(world)
	if not s.is_empty():
		parts.append([(s["at"] as Vector2) - mid, Quarter.R + 1.0])
		var road: Array = s["road"]
		for i in road.size() - 1:
			for k in 5:
				parts.append([(road[i] as Vector2).lerp(road[i + 1], k / 4.0) - mid, 4.0])
	var box := Rect2()
	for g in parts:
		box = box.merge(Rect2((g[0] as Vector2) - Vector2.ONE * float(g[1]), Vector2.ONE * float(g[1]) * 2.0))
	var low := Vector2i((box.position / CELL).floor())
	var high := Vector2i((box.end / CELL).ceil())
	_grid.region = Rect2i(low, high - low + Vector2i.ONE)
	_grid.cell_size = Vector2.ONE
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_grid.fill_solid_region(_grid.region, true)
	var space := get_world_3d().direct_space_state
	var done := 0
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			var c := Vector2i(x, z)
			var p := mid + Vector2(c) * CELL
			if not parts.any(func(g): return (Vector2(c) * CELL).distance_to(g[0]) <= g[1]):
				continue
			var h := Terrain.height_at(p.x, p.y)
			if minf(minf(Terrain.height_at(p.x + 1.6, p.y), Terrain.height_at(p.x - 1.6, p.y)),
					minf(Terrain.height_at(p.x, p.y + 1.6), Terrain.height_at(p.x, p.y - 1.6))) < h - 3.0:
				continue
			var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, h + 1.5, p.y), Vector3(p.x, h - 1.0, p.y))
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < 0.8 or hit.position.y - h > 0.5:
				continue
			if _clear(space, hit.position):
				_floor[c] = hit.position.y
				_grid.set_point_solid(c, false)
			done += 1
			if done % 320 == 0:
				await get_tree().physics_frame
				if not is_inside_tree():
					return
				space = get_world_3d().direct_space_state
	for c in _floor:
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			if _floor.has(c + d) and absf(_floor[c + d] - _floor[c]) > 0.6:
				_grid.set_point_solid(c, true)
		_grid.set_point_weight_scale(c, 1.0 + 0.6 * clampf(_off_road(c), 0.0, 5.0))
	# Only what can be walked to from the biggest open stretch counts
	var seen := {}
	var best: Array[Vector2i] = []
	for c in _floor:
		if seen.has(c) or _grid.is_point_solid(c):
			continue
		var patch: Array[Vector2i] = [c]
		seen[c] = true
		var i := 0
		while i < patch.size():
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = patch[i] + d
				if _floor.has(q) and not seen.has(q) and not _grid.is_point_solid(q):
					seen[q] = true
					patch.append(q)
			i += 1
		if patch.size() > best.size():
			best = patch
	_open = best

static func _body() -> PhysicsShapeQueryParameters3D:
	var room := PhysicsShapeQueryParameters3D.new()
	var ball := CapsuleShape3D.new()
	ball.radius = 0.5
	ball.height = 1.5
	room.shape = ball
	return room

func _clear(space: PhysicsDirectSpaceState3D, feet: Vector3) -> bool:
	_room.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 1.1)
	for o in space.intersect_shape(_room, 6):
		var who: Node = o.collider
		if not (who is CharacterBody3D or who is AnimatableBody3D or who.get_parent() is NPC):
			return false
	return true

## Lamps have been made solid and crates pushed about since the survey: footholds that are taken now are crossed off. A little a frame.
func look_again() -> void:
	while not ready_to_walk:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var still: Array[Vector2i] = []
	var done := 0
	for c in _open:
		done += 1
		if done % 200 == 0:
			await get_tree().physics_frame
			if not is_inside_tree():
				return
		if _clear(get_world_3d().direct_space_state, Vector3(mid.x + c.x * CELL, _floor[c], mid.y + c.y * CELL)):
			still.append(c)
		else:
			_grid.set_point_solid(c, true)
	_open = still
	# A fence can run between two rows of footholds and touch neither
	done = 0
	for c in _open:
		done += 1
		if done % 300 == 0:
			await get_tree().physics_frame
			if not is_inside_tree():
				return
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			if _floor.has(c + d) and not _grid.is_point_solid(c + d) and _fenced(c, c + d):
				_grid.set_point_solid(c, true)
	_open = _open.filter(func(c): return not _grid.is_point_solid(c))
	# Anybody already on the way somewhere thinks again, and whoever is standing where something has been put steps off it
	for w in _people:
		w._path = PackedVector3Array()
		if not _free(w.global_position):
			var c := _near_cell(w.global_position)
			if c.x != 999:
				w._path = PackedVector3Array([Vector3(mid.x + c.x * CELL, _floor[c], mid.y + c.y * CELL)])
	for n in _names:
		if is_instance_valid(n) and n.wander:
			n._path = PackedVector3Array()
			n._target = n.position

func _fenced(a: Vector2i, b: Vector2i) -> bool:
	var from := Vector3(mid.x + a.x * CELL, _floor[a] + 0.7, mid.y + a.y * CELL)
	var to := Vector3(mid.x + b.x * CELL, _floor[b] + 0.7, mid.y + b.y * CELL)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return not hit.is_empty() and not (hit.collider is CharacterBody3D or hit.collider is AnimatableBody3D or hit.collider.get_parent() is NPC)

func _off_road(c: Vector2i) -> float:
	var p := mid + Vector2(c) * CELL
	match world:
		"verdance": return Mossgate.bare(p)
		"tessaly": return FrostStation.bare(p)
		"solenne": return Saltreach.bare(p)
		"embrys": return CinderRest.bare(p)
		"oriel": return LumenReach.bare(p)
		"kaldra": return Anvilhome.bare(p)
		"meridian": return Twilight.path_distance(p)
		"haven": return HavenTown.bare(p)
		"vesper": return Stormfront.path_distance(p)
		"farthing": return Postlands.path_distance(p)
		"jubilee": return Fairground.path_distance(p)
	return 1.0

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(((Vector2(p.x, p.z) - mid) / CELL).round())

func _near_cell(p: Vector3) -> Vector2i:
	var c := _cell(p)
	for r in 5:
		var best := Vector2i(999, 999)
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var q := c + Vector2i(x, z)
				if maxi(absi(x), absi(z)) == r and _floor.has(q) and not _grid.is_point_solid(q) and (best.x == 999 or Vector2(q - c).length() < Vector2(best - c).length()):
					best = q
		if best.x != 999:
			return best
	return Vector2i(999, 999)

func floor_at(p: Vector3) -> float:
	var f := (Vector2(p.x, p.z) - mid) / CELL
	var c := Vector2i(f.floor())
	var t := f - Vector2(c)
	var h := 0.0
	var w := 0.0
	for g in [[Vector2i(0, 0), (1.0 - t.x) * (1.0 - t.y)], [Vector2i(1, 0), t.x * (1.0 - t.y)], [Vector2i(0, 1), (1.0 - t.x) * t.y],
			[Vector2i(1, 1), t.x * t.y]]:
		if _floor.has(c + g[0]):
			h += _floor[c + g[0]] * g[1]
			w += g[1]
	return h / w if w > 0.05 else p.y

func _free(p: Vector3) -> bool:
	var c := _cell(p)
	return _floor.has(c) and not _grid.is_point_solid(c)

## The way from one place to another, corners cut where there is nothing in them. Empty if there is none.
func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := _near_cell(from)
	var b := _near_cell(to)
	if not ready_to_walk or a.x == 999 or b.x == 999 or a == b:
		return PackedVector3Array()
	var ids := _grid.get_id_path(a, b)
	var out := PackedVector3Array()
	var i := 0
	while i < ids.size() - 1:
		var j := mini(i + 9, ids.size() - 1)
		while j > i + 1 and not _straight(ids[i], ids[j]):
			j -= 1
		i = j
		var p := mid + Vector2(ids[i]) * CELL
		out.append(Vector3(p.x, _floor[ids[i]], p.y))
	return out

func _straight(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	var side := Vector2(b - a).normalized().orthogonal() * 0.45
	for k in range(1, n):
		var p := Vector2(a).lerp(Vector2(b), float(k) / n)
		for c in [Vector2i((p + side).round()), Vector2i((p - side).round())]:
			if not _floor.has(c) or _grid.is_point_solid(c):
				return false
	return true

## Somewhere to go within `far` of a place.
func somewhere(from: Vector3, near: float, far: float) -> Vector3:
	if _open.is_empty():
		return from
	for k in 24:
		var c: Vector2i = _open.pick_random()
		var p := mid + Vector2(c) * CELL
		var d := p.distance_to(Vector2(from.x, from.z))
		if d >= near and d <= far and (_off_road(c) < 1.6 or k > 14) and not _taken(p, from):
			return Vector3(p.x, _floor[c], p.y)
	return from

## Whether somebody other than whoever is asking is standing there.
func _taken(p: Vector2, asking: Vector3) -> bool:
	for o in _people + _names:
		if is_instance_valid(o) and Vector2(o.global_position.x, o.global_position.z).distance_to(p) < 1.4 and o.global_position.distance_to(asking) > 0.1:
			return true
	return false

func over() -> bool:
	return Game.is_quest_done(TOWNS[world][2])

## Something to say that has not been said lately.
func words(kid := false) -> String:
	var t: Dictionary = TALK[world]
	var all := []
	if kid:
		all = t["kid"]
	else:
		all = (t["after"] if over() else t["now"]).duplicate()
		if Game.is_quest_done("um_" + world):
			all += t["letter"]
	var left := all.filter(func(s): return not _said.has(s))
	if left.is_empty():
		for s in all:
			_said.erase(s)
		left = all
	var s: String = left.pick_random()
	_said.append(s)
	return s

## The named ones say their own piece first, and after that whatever the town is saying.
func _give_more(who: NPC) -> void:
	var first := who.interact_point.action
	var told := [0]
	who.interact_point.action = func():
		told[0] += 1
		if told[0] % 3 == 1 and not (told[0] == 1 and over()):
			first.call()
		else:
			get_parent()._talk([[who.display_name, words()]])

class Walker extends Node3D:
	var town: Townsfolk
	var kid := false
	var model: Humanoid
	var _path := PackedVector3Array()
	var _wait := 0.0
	var _with: Walker
	var _chat := 0.0
	var _bubble: Label3D
	var _says := 0.0
	var _hush := 0.0
	var _face := 0.0
	var _player: Player
	var _tag := 0.0
	var _v := 0.0
	var _pace := 1.4

	static func make(t: Townsfolk, i: int, p_kid: bool, wear: Color, near: Vector2) -> Walker:
		var w := Walker.new()
		w.town = t
		w.kid = p_kid
		t.add_child(w)
		w.model = Humanoid.new()
		w.add_child(w.model)
		w.model.build(Cast.local(i, wear, p_kid))
		w._pace = w.model.stroll()
		w._bubble = Build.label(w, "", Vector3(0, w.model.tall * w.model.scale.y + 0.2, 0), Color(1.0, 0.97, 0.88), 40)
		w._bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w._bubble.width = 620
		w._bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		w._bubble.visible = false
		w.global_position = t.somewhere(Vector3(near.x, 0, near.y), 4.0, 24.0)
		w._wait = randf() * 6.0
		w._face = randf() * TAU
		return w

	func say(s: String) -> void:
		_bubble.text = s
		_says = 2.2 + s.length() * 0.055
		_hush = _says + randf_range(8.0, 14.0)

	func _process(delta: float) -> void:
		if _player == null:
			_player = get_tree().get_first_node_in_group("player") as Player
			return
		var to := _player.global_position - global_position
		var d := to.length()
		visible = d < 75.0
		model.set_process(visible)
		if not visible:
			return
		_says = maxf(0.0, _says - delta)
		_hush = maxf(0.0, _hush - delta)
		_tag = maxf(0.0, _tag - delta)
		_bubble.visible = _says > 0.0 and d < 16.0
		_wait = maxf(0.0, _wait - delta)
		if d < 4.2 and _hush <= 0.0 and absf(to.y) < 2.5 and town._turn <= 0.0:
			say(town.words(kid))
			town._turn = _says + 0.6
			_wait = maxf(_wait, _says)
			if kid:
				_tag = 25.0
				_path.clear()
		var look := _face
		if _says > 0.0 and d < 6.0:
			look = atan2(to.x, to.z)
		# A chat goes on until one of them remembers what they came out for
		if _with:
			_chat -= delta
			var there := _with.global_position - global_position
			look = atan2(there.x, there.z)
			if _chat <= 0.0 or there.length() > 4.0:
				_with = null
				_wait = randf_range(0.5, 2.0)
		if kid and _tag > 0.0 and not _path.is_empty() and d < 24.0 and _path[-1].distance_to(_player.global_position) > 5.0:
			_path.clear()
		var moving := false
		if _with == null and _wait <= 0.0:
			if _path.is_empty():
				_next(d)
			else:
				var go := (_path[0] - global_position) * Vector3(1, 0, 1)
				if go.length() < 0.35:
					_path.remove_at(0)
					if _path.is_empty():
						_arrive()
				else:
					moving = true
					look = atan2(go.x, go.z)
					_v = move_toward(_v, 2.6 if kid else _pace, delta * 4.0)
					global_position += go.normalized() * minf(_v * delta, go.length())
		if not moving:
			_v = move_toward(_v, 0.0, delta * 6.0)
		# Nobody gets walked through: they step out of his way
		var flat := Vector2(to.x, to.z)
		if flat.length() < 0.85 and absf(to.y) < 1.8:
			var off := -Vector3(flat.x, 0, flat.y).normalized() * delta * 3.2
			if flat.length() < 0.05:
				off = global_basis.x * delta * 3.2
			if town._free(global_position + off):
				global_position += off
		if not moving:
			for o in town._people + town._names:
				if o == self or not is_instance_valid(o):
					continue
				var by: Vector3 = (global_position - o.global_position) * Vector3(1, 0, 1)
				if by.length() < 0.95:
					var step := (by.normalized() if by.length() > 0.05 else global_basis.x) * delta * 1.2
					if town._free(global_position + step):
						global_position += step
		global_position.y = lerpf(global_position.y, town.floor_at(global_position), clampf(delta * 12.0, 0.0, 1.0))
		_face += clampf(angle_difference(_face, look) * 6.0, -5.0, 5.0) * minf(delta, 0.1)
		model.rotation.y = _face
		model.speed = _v
		model.watching = _player.model if _says > 0.0 or (kid and _tag > 0.0) or (_with == null and d < 4.5) else _with.model if _with else null
		var my_turn := (fmod(_chat, 5.0) > 2.5) == (get_instance_id() > _with.get_instance_id()) if _with else false
		model.talking = _says > 0.0 or my_turn

	func _next(d: float) -> void:
		if kid and _tag > 0.0 and d < 24.0:
			# Tagging along
			if d > 4.0:
				var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 2.4
				_path = town.way(global_position, _player.global_position + side)
			if _path.is_empty():
				_wait = 0.4
			return
		# Half the time it is to see somebody
		var o: Walker = town._people.pick_random()
		if not kid and o != self and not o.kid and randf() < 0.6:
			var at := o._path[-1] if not o._path.is_empty() else o.global_position
			_path = town.way(global_position, at + (global_position - at).normalized() * 1.6)
		else:
			_path = town.way(global_position, town.somewhere(global_position, 8.0, 30.0))
		if _path.is_empty():
			_wait = 1.5

	func _arrive() -> void:
		if kid and _tag > 0.0:
			_wait = 0.3
			return
		_wait = randf_range(1.0, 3.0) if kid else randf_range(6.0, 15.0)
		for o in town._people:
			if o != self and o._with == null and o._path.is_empty() and o.global_position.distance_to(global_position) < 3.2:
				_with = o
				o._with = self
				_chat = randf_range(7.0, 14.0)
				o._chat = _chat
				return
		# Or go and find somebody who is standing about
		if randf() < 0.65 and not kid:
			for o in town._people:
				if o != self and o._with == null and o._path.is_empty() and not o.kid:
					var by := o.global_position + (global_position - o.global_position).normalized() * 1.5
					_path = town.way(global_position, by)
					_wait = 1.0
					return
