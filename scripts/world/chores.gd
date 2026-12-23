class_name Chores
extends RefCounted
## Work that goes on behind the scenes after a level is up: the grass map, the plants, the leaves, the welding. They all draw on
## one allowance of time per frame, so that however many are busy, the game itself never waits for them. Whoever comes first in a
## frame gets most of it, which means the land Jax is in is finished before the land next door.
##
##     Chores.begin()                     after every await
##     if Chores.due(): await get_tree().process_frame; Chores.begin()

const SHARE := 4500              # microseconds of each frame, for all of them together
const EARLY := 6500              # the same while the picture is still fading in

static var _frame := -1
static var _used := 0
static var _mark := 0
static var _since := 0

## A level has just been put up: a little more haste for the first moments.
static func arrive() -> void:
	_since = Engine.get_process_frames()

static func begin() -> void:
	_mark = Time.get_ticks_usec()

static func due() -> bool:
	var f := Engine.get_process_frames()
	if f != _frame:
		_frame = f
		_used = 0
	var now := Time.get_ticks_usec()
	_used += now - _mark
	_mark = now
	return _used > (EARLY if f - _since < 45 else SHARE)
