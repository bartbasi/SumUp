class_name ChallengeState extends RefCounted
## One challenge attempt (GDD D-53, TH28). Never saved. ChallengeRules builds
## and changes it.

enum Status { PLAYING, WON, LOST_OUT_OF_MOVES, LOST_NO_MOVES }

var def: ChallengeDef
var run: RunState = RunState.new()                  # the board and the score; nothing else in it is used
var moves_left: int = 0
var positions: PackedInt32Array = PackedInt32Array()   # per column: tiles dropped so far, modulo the queue length
var status: Status = Status.PLAYING


## The next count tiles of that column's queue, the next to drop first, wrapping
## after the last tile. Empty for a column that does not exist or a count of 0 or less.
func next_tiles(column: int, count: int) -> PackedInt64Array:
	var tiles: PackedInt64Array = PackedInt64Array()
	if def == null or column < 0 or column >= def.queues.size() or column >= positions.size():
		return tiles
	var queue: PackedInt64Array = def.queues[column]
	if queue.is_empty():
		return tiles
	for offset: int in maxi(0, count):
		tiles.append(queue[(positions[column] + offset) % queue.size()])
	return tiles


## Takes the next tile of the column's queue and moves its position on, wrapping.
## Internal to core: ChallengeRules uses it. 0 for a column that does not exist.
func _take(column: int) -> int:
	if def == null or column < 0 or column >= def.queues.size() or column >= positions.size():
		return 0
	var queue: PackedInt64Array = def.queues[column]
	if queue.is_empty():
		return 0
	var tile: int = queue[positions[column]]
	positions[column] = (positions[column] + 1) % queue.size()
	return tile
