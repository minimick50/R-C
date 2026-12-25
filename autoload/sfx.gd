extends Node
## Sound and music. Effects are recorded clips (assets/sfx), music is rendered by tools/audio/make_music.py (assets/music), and
## a few quiet world ambiences and old beeps are still made here in code.

const RATE := 22050
const DIR := "res://assets/sfx/"
const VOICES := 28
const MUSIC_DB := -9.0
const VOICES_3D := 28

## The game's older sound names, each now played with recorded clips: [clip, extra dB]
const ALIAS := {
	"blaster": ["wpn_blaster", 0.0], "phaser": ["wpn_phaser_start", 0.0], "crossbow": ["wpn_crossbow", 0.0], "hammer": ["wpn_hammer_swing", 0.0],
	"hit": ["imp_robot", 0.0], "clang": ["wpn_hammer_hit", 0.0], "explode": ["exp_medium", 2.0], "hurt": ["jax_hurt_thud", 0.0],
	"jump": ["jax_jump_spring", -4.0], "boost": ["jax_double_jump", -2.0], "pickup": ["pick_item", 0.0], "coin": ["pick_coin", -2.0],
	"ui": ["ui_click", -2.0], "knock": ["foot_stone", 7.0], "shield": ["imp_shield", 0.0], "crystal": ["crystal_ring", -2.0],
	"engine": ["mach_door_hydraulic", 0.0],
	"objective": ["pick_quest", -3.0], "quest": ["ui_open", 0.0], "complete": ["power_up", -2.0], "levelup": ["power_up", 0.0], "talk": ["ui_tick", -4.0],
}

## Recorded sounds laid under the synthesised ambience of each world: kind -> [[clip, dB], ...]
const BEDS := {
	"jungle": [["amb_jungle_insects", -16.0], ["amb_birds", -13.0]], "haven": [["amb_birds", -12.0], ["amb_river", -26.0]],
	"city": [["amb_city", -14.0], ["amb_wind", -20.0], ["city_traffic", -24.0]],
	"ice": [["amb_wind_cold", -10.0]], "desert": [["amb_wind", -14.0]], "forge": [["lava_loop", -16.0], ["amb_quake_rumble", -18.0]],
	"tide": [["amb_wind", -20.0], ["amb_birds", -18.0]], "foundry": [["amb_machine_room", -16.0], ["amb_wind", -20.0]],
	"meridian": [["amb_night_insects", -16.0], ["amb_wind", -20.0]],
	"seren": [["amb_birds", -15.0], ["amb_wind", -18.0]], "farthing": [["amb_birds", -16.0], ["amb_wind", -15.0]],
	"jubilee": [["amb_night_insects", -20.0], ["amb_crowd", -20.0]], "vesper": [["amb_rain", -10.0], ["amb_wind_cold", -12.0]],
	"vesper_clear": [["amb_wind", -18.0], ["amb_birds", -16.0]],
}

var sounds := {}
var players: Array[AudioStreamPlayer] = []
var players_3d: Array[AudioStreamPlayer3D] = []
var ambience: AudioStreamPlayer
var music: AudioStreamPlayer
var _index := {}
var _clips := {}
var _last_variant := {}
var _last_time := {}
var _started := {}            # player -> when it began, so that the oldest voice gives way
var _loops := {}              # key -> AudioStreamPlayer
var _beds: Array[AudioStreamPlayer] = []
var _t := 0.0
var _coin_n := 0
var _coin_t := -10.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	_index = JSON.parse_string(FileAccess.get_file_as_string(DIR + "index.json"))
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		players.append(p)
	for i in VOICES_3D:
		var q := AudioStreamPlayer3D.new()
		q.bus = "SFX"
		q.unit_size = 9.0
		q.max_distance = 75.0
		q.attenuation_filter_cutoff_hz = 9000.0
		q.panning_strength = 0.8
		add_child(q)
		players_3d.append(q)
	_build()
	ambience = AudioStreamPlayer.new()
	ambience.volume_db = -20.0
	ambience.bus = "Ambience"
	add_child(ambience)
	music = AudioStreamPlayer.new()
	music.volume_db = -18.0
	music.bus = "Music"
	add_child(music)
	Game.apply_settings()

func _make_buses() -> void:
	for n in ["SFX", "Music", "Ambience"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var room := AudioEffectReverb.new()
	room.room_size = 0.35
	room.damping = 0.6
	room.wet = 0.07
	room.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), room)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)

func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.05)
	_t += real
	_mix_music(real)

## How far off a sound can be heard: 1 on the ground, more in space, where everything is ten times further away.
var _carry := 1.0

func carry(k: float) -> void:
	_carry = k
	for q in players_3d:
		q.unit_size = 9.0 * k
		q.max_distance = 75.0 * k

func has(id: String) -> bool:
	return _index.has(id) or sounds.has(id) or ALIAS.has(id)

## Picks a clip (never the same variant twice running). Returns [stream, dB, where in it to begin] or an empty array.
func _pick(id: String) -> Array:
	var gain := 0.0
	if ALIAS.has(id):
		gain = ALIAS[id][1]
		id = ALIAS[id][0]
	if _index.has(id):
		var n := int(_index[id]["n"])
		var k := randi_range(1, n)
		if n > 1 and k == _last_variant.get(id, 0):
			k = k % n + 1
		_last_variant[id] = k
		var path := "%s%s_%d.ogg" % [DIR, id, k]
		if not _clips.has(path):
			_clips[path] = load(path)
		# Takes of one sound are not equally loud as recorded: see tools/audio/level_sfx.py
		var trim: Array = _index[id].get("trim", [])
		# And some swell up before the blow comes: see tools/audio/start_sfx.py
		var from: Array = _index[id].get("from", [])
		return [_clips[path], gain + float(_index[id]["gain"]) + (float(trim[k - 1]) if k <= trim.size() else 0.0),
			float(from[k - 1]) if k <= from.size() else 0.0]
	if sounds.has(id):
		return [sounds[id], gain, 0.0]
	return []

## Many copies of one sound in the same instant only add noise, so near-identical starts are dropped.
func _too_soon(id: String) -> bool:
	if _t - _last_time.get(id, -10.0) < 0.03:
		return true
	_last_time[id] = _t
	return false

func _voice(pool: Array) -> Node:
	var oldest: Node = pool[0]
	for p in pool:
		if not p.playing:
			_started[p] = _t
			return p
		if _started.get(p, 0.0) < _started.get(oldest, 0.0):
			oldest = p
	_started[oldest] = _t
	return oldest

func play(id: String, volume_db := 0.0, pitch := 1.0) -> void:
	if _too_soon(id):
		return
	var c := _pick(id)
	if c.is_empty():
		return
	var p := _voice(players) as AudioStreamPlayer
	p.stream = c[0]
	p.volume_db = volume_db + float(c[1])
	p.pitch_scale = clampf(pow(pitch, 0.7) * randf_range(0.95, 1.05), 0.3, 3.0)
	p.play(c[2])

func play_at(id: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		play(id, volume_db, pitch)
		return
	if cam.global_position.distance_to(pos) > 75.0 * _carry or _too_soon(id + "@"):
		return
	var c := _pick(id)
	if c.is_empty():
		return
	var p := _voice(players_3d) as AudioStreamPlayer3D
	p.stream = c[0]
	p.global_position = pos
	p.volume_db = volume_db + float(c[1]) + 3.0
	p.pitch_scale = clampf(pow(pitch, 0.7) * randf_range(0.94, 1.06), 0.3, 3.0)
	p.play(c[2])

## A held sound such as a beam or a glide. Call it every frame with on = true; it fades in and out by itself.
func loop(key: String, id: String, on: bool, volume_db := -6.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	if p == null:
		if not on:
			return
		var c := _pick(id)
		if c.is_empty():
			return
		p = AudioStreamPlayer.new()
		p.stream = c[0]
		p.bus = "SFX"
		p.set_meta("gain", float(c[1]))
		p.volume_db = -60.0
		add_child(p)
		p.play()
		_loops[key] = p
	pitch = clampf(pitch, 0.3, 3.0)
	if absf(p.pitch_scale - pitch) > 0.002:
		p.pitch_scale = pitch
	var want: float = volume_db + float(p.get_meta("gain")) if on else -70.0
	_level(p, move_toward(p.volume_db, want, 6.0 if on else 3.5))
	if not on and p.volume_db <= -60.0:
		p.queue_free()
		_loops.erase(key)

func has_loop(key: String) -> bool:
	return _loops.has(key)

func stop_loops() -> void:
	for k in _loops:
		_loops[k].queue_free()
	_loops.clear()

## Coins climb a scale while they keep coming.
func coin() -> void:
	_coin_n = _coin_n + 1 if _t - _coin_t < 0.7 else 0
	_coin_t = _t
	var steps := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]
	var c := _pick("coin")
	if c.is_empty():
		return
	var p := _voice(players) as AudioStreamPlayer
	p.stream = c[0]
	p.volume_db = -6.0 + float(c[1])
	p.pitch_scale = pow(2.0, float(steps[mini(_coin_n, steps.size() - 1)]) / 12.0) * 0.9
	p.play(c[2])

func _set_bed(kind: String) -> void:
	for b in _beds:
		b.queue_free()
	_beds.clear()
	for e in BEDS.get(kind, []):
		var c := _pick(e[0])
		if c.is_empty():
			continue
		var p := AudioStreamPlayer.new()
		p.stream = c[0]
		p.bus = "Ambience"
		p.volume_db = float(e[1]) + float(c[1])
		add_child(p)
		p.play()
		_beds.append(p)

const MUSIC_DIR := "res://assets/music/"
var world_kind := ""                 # the world whose ambience is playing
const WORLD_MUSIC := {"jungle": "explore", "space": "explore", "vesper_clear": "home"}
const FADE := 1.2
## A boss begins with the beginning of its piece. Every other goes on from where it was when something else took over.
const AFRESH := ["finale", "titan", "executor", "liquidator", "receiver", "thunderhead", "sorter", "wheel"]

var _music_b: AudioStreamPlayer      # the track that is fading away
var _music_kind := ""
var _music_at := {}                  # how far each tune had got when something else took over
var _music_fade := 1.0
var _duck := 0.0

## Starts a world's sound: recorded beds, the made ambience underneath, and its music. "" stops everything.
func start_ambience(kind: String) -> void:
	world_kind = kind
	_set_bed(kind)
	stop_loops()
	if kind == "" or kind == "none":
		ambience.stop()
		set_music("")
		return
	var id: String = {"haven": "amb_jungle", "vesper_clear": "amb_seren", "farthing": "amb_seren", "jubilee": "amb_meridian"}.get(kind, "amb_" + kind)
	ambience.stream = _lazy(id)
	ambience.play()
	set_music(WORLD_MUSIC.get(kind, kind))

## Crossfades to another track without touching the ambience: a world's name, "battle", a boss's name, or "" for silence.
func set_music(kind: String) -> void:
	if kind == _music_kind and music.playing:
		return
	if music.playing:
		_music_at[_music_kind] = music.get_playback_position()
	_music_kind = kind
	if _music_b == null:
		_music_b = AudioStreamPlayer.new()
		_music_b.bus = "Music"
		add_child(_music_b)
	if music.playing:
		var old := music
		music = _music_b
		_music_b = old
	_music_fade = 0.0
	var path := MUSIC_DIR + kind + ".ogg"
	if kind == "" or not ResourceLoader.exists(path):
		music.stop()
		return
	music.stream = load(path)
	music.volume_db = -60.0
	music.play(0.0 if kind in AFRESH else _music_at.get(kind, 0.0))

## The tune that is playing.
func tune() -> String:
	return _music_kind

## A short piece for a big moment ("mission", "victory", "area", "item", "death"). The music dips under it.
func sting(id: String) -> void:
	var path := MUSIC_DIR + "st_" + id + ".ogg"
	if not ResourceLoader.exists(path) or _t - _last_time.get("st_" + id, -10.0) < 1.0:
		return
	_last_time["st_" + id] = _t
	var p := _voice(players) as AudioStreamPlayer
	p.stream = load(path)
	p.volume_db = -5.0
	p.pitch_scale = 1.0
	p.play()
	_duck = 1.0

## Every change of volume makes the engine hand its mixer a new record and throw the old one away, and once in a great while the two meet and the
## game goes down. So a volume moves in steps that can just be heard, and not sixty times a second.
func _level(p: AudioStreamPlayer, db: float) -> void:
	if absf(p.volume_db - db) > 0.3:
		p.volume_db = db

func _mix_music(delta: float) -> void:
	_music_fade = minf(1.0, _music_fade + delta / FADE)
	_duck = move_toward(_duck, 0.0, delta * 0.45)
	var low := -10.0 if get_tree().paused else 0.0
	var want := MUSIC_DB + low - _duck * 12.0
	if _music_fade < 1.0:
		_level(music, linear_to_db(maxf(0.001, sin(_music_fade * PI * 0.5))) + MUSIC_DB)
	else:
		_level(music, move_toward(music.volume_db, want, maxf(absf(music.volume_db - want) * 0.2, 0.35)))
	if _music_b and _music_b.playing:
		_level(_music_b, linear_to_db(maxf(0.001, cos(_music_fade * PI * 0.5))) + MUSIC_DB)
		if _music_fade >= 1.0:
			_music_b.stop()

## Long loops that only some levels need are made the first time they are asked for.
func _lazy(id: String) -> AudioStreamWAV:
	if not sounds.has(id):
		match id:
			"amb_city": sounds[id] = _loop(8.0, _city_sample)
			"amb_ice": sounds[id] = _loop(8.0, _ice_sample)
			"amb_desert": sounds[id] = _loop(8.0, _desert_sample)
			"amb_forge": sounds[id] = _loop(8.0, _forge_sample)
			"amb_tide": sounds[id] = _loop(8.0, _tide_sample)
			"amb_foundry": sounds[id] = _loop(8.0, _foundry_sample)
			"amb_meridian": sounds[id] = _loop(8.0, _meridian_sample)
			"amb_seren": sounds[id] = _loop(8.0, _seren_sample)
			"amb_vesper": sounds[id] = _loop(8.0, _vesper_sample)
	return sounds[id]

var _wind := 0.0
var _wind2 := 0.0
var _ice_w := 0.0
var _ice_w2 := 0.0
var _sand_w := 0.0
var _sand_w2 := 0.0
var _rumble := 0.0
var _rumble2 := 0.0
var _surf := 0.0
var _surf2 := 0.0
var _hum := 0.0
var _rain := 0.0
var _gale := 0.0

func _city_sample(t: float, _i: int) -> float:
	# High-altitude wind with slow gusts, a distant traffic hum and the odd wind chime
	_wind = lerp(_wind, randf() * 2.0 - 1.0, 0.02)
	_wind2 = lerp(_wind2, _wind, 0.05)
	var gust := 0.5 + 0.5 * sin(TAU * t / 8.0) * sin(TAU * t / 4.0 + 1.0)
	var s := _wind2 * (0.9 + gust * 1.4)
	s += sin(TAU * 98.0 * t + sin(TAU * 0.5 * t) * 2.0) * 0.025
	for c in [[1.3, 1568.0], [1.45, 2093.0], [4.8, 1760.0], [6.2, 2349.0], [6.35, 1568.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 1.4:
			s += sin(TAU * c[1] * dt) * exp(-dt * 3.5) * 0.05
	return s

func _ice_sample(t: float, _i: int) -> float:
	# Hollow polar wind: filtered noise with a whistling resonance and slow gusts
	_ice_w = lerp(_ice_w, randf() * 2.0 - 1.0, 0.04)
	_ice_w2 = lerp(_ice_w2, _ice_w, 0.08)
	var gust := 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TAU * t / 8.0 + sin(TAU * t / 2.0) * 0.6), 2.0)
	var s := _ice_w2 * (0.7 + gust * 1.6)
	s += sin(TAU * (620.0 + 80.0 * sin(TAU * t / 8.0)) * t) * 0.012 * gust
	s += sin(TAU * 73.4 * t) * 0.02
	return s

func _desert_sample(t: float, _i: int) -> float:
	# Warm, dry wind with sand hiss on the gusts, and a hawk crying far overhead
	_sand_w = lerp(_sand_w, randf() * 2.0 - 1.0, 0.03)
	_sand_w2 = lerp(_sand_w2, _sand_w, 0.06)
	var gust := 0.4 + 0.6 * pow(0.5 + 0.5 * sin(TAU * t / 8.0 + 0.8), 2.0)
	var s := _sand_w2 * (0.6 + gust * 1.2)
	s += (randf() * 2.0 - 1.0) * 0.015 * gust
	for c in [[2.0, 1.0], [5.3, 0.8]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 0.9:
			var f: float = 2600.0 - dt * 1300.0
			s += sin(TAU * f * dt) * sin(PI * dt / 0.9) * 0.05 * c[1]
	return s

func _forge_sample(t: float, _i: int) -> float:
	# A deep volcanic rumble, crackling embers and the odd lava bubble popping
	_rumble = lerp(_rumble, randf() * 2.0 - 1.0, 0.004)
	_rumble2 = lerp(_rumble2, _rumble, 0.01)
	var swell := 0.6 + 0.4 * sin(TAU * t / 8.0)
	var s := _rumble2 * 3.0 * swell
	if randf() < 0.0009:
		s += (randf() * 2.0 - 1.0) * 0.25
	s += (randf() * 2.0 - 1.0) * 0.006
	for b in [[1.3, 90.0], [3.9, 70.0], [6.2, 110.0]]:
		var dt: float = t - b[0]
		if dt > 0.0 and dt < 0.3:
			var f: float = b[1] * (1.0 + dt * 4.0)
			s += sin(TAU * f * dt) * exp(-dt * 12.0) * 0.18
	return s

func _tide_sample(t: float, _i: int) -> float:
	# Waves rolling over shallows in slow swells, a light breeze and the odd glassy shimmer from the reef
	_surf = lerp(_surf, randf() * 2.0 - 1.0, 0.08)
	_surf2 = lerp(_surf2, _surf, 0.05)
	var swell := pow(0.5 + 0.5 * sin(TAU * t / 4.0 - 1.2), 3.0)
	var s := (_surf - _surf2) * 1.6 * (0.15 + swell) + _surf2 * 0.4 * swell
	for c in [[1.1, 1568.0], [3.4, 2093.0], [5.7, 1760.0], [6.3, 2637.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 1.2:
			s += sin(TAU * c[1] * dt) * exp(-dt * 4.0) * 0.025
	return s

func _foundry_sample(t: float, _i: int) -> float:
	# A deep machine hum under everything, slow distant hammer strokes and a warm dusty wind
	_hum = lerp(_hum, randf() * 2.0 - 1.0, 0.03)
	var s := (sin(TAU * 41.0 * t) * 0.5 + sin(TAU * 61.5 * t) * 0.25) * 0.06 * (0.8 + 0.2 * sin(TAU * t / 8.0))
	s += _hum * 0.18
	for c in [[0.6, 92.0], [2.6, 87.0], [4.6, 92.0], [6.1, 78.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 1.5:
			s += (sin(TAU * c[1] * dt) + 0.5 * sin(TAU * c[1] * 2.71 * dt)) * exp(-dt * 3.0) * 0.07
	return s

func _meridian_sample(t: float, _i: int) -> float:
	# A soft endless wind across the twilight, far-off wind chimes and crickets in the dusk grass
	_hum = lerp(_hum, randf() * 2.0 - 1.0, 0.02)
	var s := _hum * 0.16 * (0.75 + 0.25 * sin(TAU * t / 8.0))
	for c in [[0.7, 1568.0], [2.2, 1975.5], [3.1, 1318.5], [5.0, 2349.3], [6.4, 1760.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 2.0:
			s += (sin(TAU * c[1] * dt) + 0.4 * sin(TAU * c[1] * 2.76 * dt)) * exp(-dt * 2.2) * 0.025
	var ct := fmod(t, 0.9)
	if ct < 0.12:
		s += sin(TAU * 4400.0 * t) * (0.5 + 0.5 * sin(TAU * 60.0 * t)) * exp(-ct * 30.0) * 0.012
	return s

func _seren_sample(t: float, _i: int) -> float:
	# High wind over the cloud sea, falling water far below and glassy bell tones from the bloom spires
	_hum = lerp(_hum, randf() * 2.0 - 1.0, 0.015)
	var s := _hum * 0.14 * (0.7 + 0.3 * sin(TAU * t / 8.0))
	s += (randf() * 2.0 - 1.0) * 0.012
	for c in [[0.4, 1046.5], [1.9, 1396.9], [3.3, 1174.7], [4.6, 1568.0], [6.2, 1318.5]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 2.5:
			s += (sin(TAU * c[1] * dt) + 0.3 * sin(TAU * c[1] * 3.01 * dt)) * exp(-dt * 1.6) * 0.022
	return s

# ------------------------------------------------------------------ synthesis
func _build() -> void:
	sounds["amb_jungle"] = _loop(8.0, _jungle_sample)
	sounds["amb_space"] = _loop(6.0, func(t, _i): return sin(TAU * 55.0 * t) * 0.15 + sin(TAU * 82.5 * t) * 0.1 + (randf() * 2 - 1) * 0.02)

var _noise_lp := 0.0
func _jungle_sample(t: float, _i: int) -> float:
	_noise_lp = lerp(_noise_lp, randf() * 2.0 - 1.0, 0.04)
	var s := _noise_lp * 0.6
	# Bird calls: short chirps at fixed times within the loop
	for c in [[0.7, 2400.0], [1.1, 2900.0], [3.2, 1800.0], [3.35, 2100.0], [5.6, 3100.0], [6.9, 2600.0], [7.05, 2600.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 0.12:
			s += sin(TAU * (c[1] + sin(dt * 90.0) * 300.0) * dt) * sin(PI * dt / 0.12) * 0.25
	# Insects: amplitude-modulated buzz
	s += sin(TAU * 4200.0 * t) * (0.5 + 0.5 * sin(TAU * 13.0 * t)) * 0.03 * (0.5 + 0.5 * sin(TAU * 0.25 * t))
	return s

func _vesper_sample(t: float, _i: int) -> float:
	# A storm: hard rain, a howling wind that rises and falls, and two long rolls of thunder per loop
	_rain = lerp(_rain, randf() * 2.0 - 1.0, 0.6)
	_gale = lerp(_gale, randf() * 2.0 - 1.0, 0.012)
	var gust := 0.6 + 0.4 * sin(TAU * t / 8.0) * sin(TAU * t / 2.67 + 0.7)
	var s := _rain * 0.05 + _gale * 0.32 * gust
	s += sin(TAU * (180.0 + 40.0 * gust) * t) * _gale * 0.03
	for c in [1.2, 5.4]:
		var dt: float = t - c
		if dt > 0.0 and dt < 2.4:
			s += (randf() * 2.0 - 1.0) * exp(-dt * 1.4) * 0.12 * (0.6 + 0.4 * sin(TAU * 3.0 * dt))
			s += sin(TAU * 38.0 * dt) * exp(-dt * 2.0) * 0.1
	return s

func _env(t: float, attack: float, length: float) -> float:
	if t < attack:
		return t / attack
	return clamp(1.0 - (t - attack) / (length - attack), 0.0, 1.0)

func _wav(length: float, gen: Callable) -> AudioStreamWAV:
	var n := int(length * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v: float = clamp(gen.call(float(i) / RATE, i), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _loop(length: float, gen: Callable) -> AudioStreamWAV:
	var w := _wav(length, gen)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(length * RATE)
	return w
