class_name ChallengeProgress extends RefCounted
## Which challenges are beaten, and the open rule of the map (GDD D-55,
## TH30). The only challenge data that is ever saved.

enum StopState { BEATEN, NEXT, OPEN, LOCKED }

var _beaten: PackedInt32Array = PackedInt32Array()   # ascending, no repeats


func is_beaten(stop: int) -> bool:
	return _beaten.has(stop)


## Marks a stop beaten. True when it was not beaten before. A stop below 1 is
## refused (false). The caller checks the stop against ChallengeCatalog.count().
func mark_beaten(stop: int) -> bool:
	if stop < 1 or _beaten.has(stop):
		return false
	_beaten.append(stop)
	_beaten.sort()
	return true


## The beaten stops, ascending. A copy.
func beaten() -> PackedInt32Array:
	return _beaten.duplicate()


func beaten_count() -> int:
	return _beaten.size()


## The lowest unbeaten stop from 1 to count, 0 when all are beaten (or count is 0).
func next_stop(count: int) -> int:
	for stop: int in range(1, count + 1):
		if not _beaten.has(stop):
			return stop
	return 0


## D-55. BEATEN when beaten. NEXT for the lowest unbeaten stop. OPEN for any
## other unbeaten stop with at most map_open_ahead unbeaten stops before it.
## LOCKED otherwise, and for a stop outside 1 to count.
func state_of(stop: int, count: int, config: GameConfig) -> StopState:
	if stop < 1 or stop > count:
		return StopState.LOCKED
	if _beaten.has(stop):
		return StopState.BEATEN
	if stop == next_stop(count):
		return StopState.NEXT
	if _unbeaten_before(_beaten, stop) <= config.map_open_ahead:
		return StopState.OPEN
	return StopState.LOCKED


## For loading and tests: replaces the list. Entries below 1 and repeats are left out.
## The caller checked is_reachable.
func set_beaten(stops: PackedInt32Array) -> void:
	_beaten = PackedInt32Array()
	for stop: int in stops:
		if stop >= 1 and not _beaten.has(stop):
			_beaten.append(stop)
	_beaten.sort()


func copy() -> ChallengeProgress:
	var other: ChallengeProgress = ChallengeProgress.new()
	other._beaten = _beaten.duplicate()
	return other


## The save check of GDD 15.1: numbers 1 to count, no repeats, each with at most map_open_ahead unbeaten stops before it.
static func is_reachable(stops: PackedInt32Array, count: int, config: GameConfig) -> bool:
	var seen: Dictionary[int, bool] = {}
	for stop: int in stops:
		if stop < 1 or stop > count or seen.has(stop):
			return false
		seen[stop] = true
	for stop: int in stops:
		if _unbeaten_before(stops, stop) > config.map_open_ahead:
			return false
	return true


## How many stops below stop are not in beaten.
static func _unbeaten_before(beaten_list: PackedInt32Array, stop: int) -> int:
	var below: int = 0
	for other: int in beaten_list:
		if other < stop:
			below += 1
	return stop - 1 - below
