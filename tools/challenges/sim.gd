extends RefCounted
## The solver's fast simulation of a challenge (GDD 22.1, 22.2). Boards are
## PackedInt32Array exponents with 5 columns. State is (cells, pos) where pos
## has 5 queue positions and, as element 5, a count of blockers dropped so far
## (drop blind). tests/core cross checks every function here against
## ChallengeRules. Tools use preload and add no class names.
##
## Tiles are exponents, 0 is empty. A blocker has the exponent BLOCKER + 4 k,
## unique per drop, so it equals no neighbor and is nobody's double.

const COLS: int = 5
const BLOCKER: int = 1000

var rows: int = 5
var cells_n: int = 25
var queues: Array[PackedInt32Array] = []
var length_pct: PackedInt32Array = PackedInt32Array([0, 10, 16, 20, 23, 26, 28, 30, 32, 33, 35])
var variety_pct: PackedInt32Array = PackedInt32Array([5, 8, 10, 12, 13, 14, 15])
var bonus_on: bool = true
var blind: bool = false
var neighbors: Array[PackedInt32Array] = []


static func make(rows_in: int, queues_in: Array[PackedInt32Array]) -> RefCounted:
	var sim: RefCounted = load("res://tools/challenges/sim.gd").new()
	sim.rows = rows_in
	sim.cells_n = rows_in * COLS
	sim.queues = queues_in
	sim._build_neighbors()
	return sim


func with_queues(new_queues: Array[PackedInt32Array]) -> RefCounted:
	var other: RefCounted = load("res://tools/challenges/sim.gd").new()
	other.rows = rows
	other.cells_n = cells_n
	other.queues = new_queues
	other.bonus_on = bonus_on
	other.blind = blind
	other.neighbors = neighbors
	return other


func variant(bonus: bool, blind_mode: bool) -> RefCounted:
	var other: RefCounted = with_queues(queues)
	other.bonus_on = bonus
	other.blind = blind_mode
	return other


func _build_neighbors() -> void:
	neighbors = []
	for index: int in cells_n:
		var list: PackedInt32Array = PackedInt32Array()
		var x: int = index % COLS
		var y: int = index / COLS
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var nx: int = x + dx
				var ny: int = y + dy
				if nx >= 0 and nx < COLS and ny >= 0 and ny < rows:
					list.append(ny * COLS + nx)
		neighbors.append(list)


func start_pos() -> PackedInt32Array:
	var pos: PackedInt32Array = PackedInt32Array()
	pos.resize(COLS + 1)
	pos.fill(0)
	return pos


## The points of a chain: sum of 2^k plus the bonus (GDD 11.6), plain ints.
func points_of(sum: int, count: int, variety: int) -> int:
	if not bonus_on:
		return sum
	var step: int = mini(count / 4, length_pct.size() - 1)
	var share: int = length_pct[step]
	if variety >= 3:
		share += variety_pct[mini(variety - 3, variety_pct.size() - 1)]
	return sum + (sum * share + 50) / 100


## Every distinct move on cells: 4 ints each, mask, last cell, points, and
## meta = tile count + 256 x result exponent. Distinct means (mask, last).
func enumerate(cells: PackedInt32Array) -> PackedInt64Array:
	var out: PackedInt64Array = PackedInt64Array()
	var seen: Dictionary = {}
	for a: int in cells_n:
		var v: int = cells[a]
		if v <= 0:
			continue
		for b: int in neighbors[a]:
			if cells[b] == v:
				var mask: int = (1 << a) | (1 << b)
				var key: int = (mask << 5) | b
				if not seen.has(key):
					seen[key] = true
					_extend(cells, mask, b, v, v, 2, 2 << v, out, seen)
	return out


func _extend(cells: PackedInt32Array, mask: int, last: int, first_v: int, last_v: int, count: int, sum: int, out: PackedInt64Array, seen: Dictionary) -> void:
	var points: int = points_of(sum, count, last_v - first_v + 1)
	var res: int = 0
	var rest: int = sum
	while rest > 1:
		rest >>= 1
		res += 1
	out.append(mask)
	out.append(last)
	out.append(points)
	out.append(count + 256 * res)
	for n: int in neighbors[last]:
		if (mask >> n) & 1 == 1:
			continue
		var nv: int = cells[n]
		if nv == last_v or nv == last_v + 1:
			var nmask: int = mask | (1 << n)
			var key: int = (nmask << 5) | n
			if not seen.has(key):
				seen[key] = true
				_extend(cells, nmask, n, first_v, nv, count + 1, sum + (1 << nv), out, seen)


## Applies one move: result on last, the rest emptied, gravity, drops. Returns
## [cells, pos].
func apply(cells: PackedInt32Array, pos: PackedInt32Array, mask: int, last: int, res: int) -> Array:
	var board: PackedInt32Array = cells.duplicate()
	var np: PackedInt32Array = pos.duplicate()
	for index: int in cells_n:
		if (mask >> index) & 1 == 1:
			board[index] = 0
	board[last] = res
	for column: int in COLS:
		var landing: int = rows - 1
		for row: int in range(rows - 1, -1, -1):
			var value: int = board[row * COLS + column]
			if value != 0:
				if row != landing:
					board[landing * COLS + column] = value
					board[row * COLS + column] = 0
				landing -= 1
		if landing >= 0:
			var queue: PackedInt32Array = queues[column]
			var p: int = np[column]
			while landing >= 0:
				if blind:
					board[landing * COLS + column] = BLOCKER + 4 * np[COLS]
					np[COLS] += 1
				else:
					board[landing * COLS + column] = queue[p]
				p = (p + 1) % queue.size()
				landing -= 1
			np[column] = p
	return [board, np]


func has_move(cells: PackedInt32Array) -> bool:
	for a: int in cells_n:
		var v: int = cells[a]
		if v <= 0:
			continue
		for b: int in neighbors[a]:
			if cells[b] == v:
				return true
	return false
