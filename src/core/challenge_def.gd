class_name ChallengeDef extends RefCounted
## One challenge, fixed data (GDD D-52, docs/ARCHITECTURE.md section 18.1).
## Tiles are exponents (the tile is 2^k, so 4 is 2). A challenge has no
## random part: the same moves always give the same result.

const COLUMNS: int = 5       # CHALLENGE_COLUMNS
const MIN_ROWS: int = 4      # the rules model takes 4 to 8 rows
const MAX_ROWS: int = 8

var stop: int = 0                                   # 1 to 30 for a shipped stop
var tier: int = 0
var moves: int = 0
var target: BigNum = BigNum.zero()
var columns: int = 5
var rows: int = 0
var cells: PackedInt64Array = PackedInt64Array()    # the start board, exponents, row by row
var queues: Array[PackedInt64Array] = []            # one per column, exponents
var line: Array[PackedInt32Array] = []              # the recorded winning line: one chain per entry, as cell indexes in drag order


## The chain at line[index] as cells, in drag order. Empty for an index outside the line.
func line_chain(index: int) -> Array[Vector2i]:
	var chain: Array[Vector2i] = []
	if index < 0 or index >= line.size():
		return chain
	for cell_index: int in line[index]:
		chain.append(CoreRules.cell_of(cell_index, columns))
	return chain


## The shape rules of D-52: 5 columns, 4 to 8 rows, every cell a tile (exponent
## 1 or more, at most the ceiling), a valid move on the start board, one queue
## per column with 1 or more tiles of the same kind, 1 or more moves, and a
## target of 1 or more.
func is_valid() -> bool:
	if columns != COLUMNS or rows < MIN_ROWS or rows > MAX_ROWS or moves < 1:
		return false
	if target == null or target.is_zero():
		return false
	var base: GameConfig = GameConfig.new()
	if cells.size() != columns * rows:
		return false
	for exponent: int in cells:
		if exponent < 1 or exponent > base.max_exponent:
			return false
	if queues.size() != columns:
		return false
	for queue: PackedInt64Array in queues:
		if queue.is_empty():
			return false
		for exponent: int in queue:
			if exponent < 1 or exponent > base.max_exponent:
				return false
	return CoreRules.has_valid_move(cells, BigNum.zero(), config_for(base))


## A copy of base with this challenge's columns and rows. base itself is not changed.
func config_for(base: GameConfig) -> GameConfig:
	var config: GameConfig = base.copy()
	config.columns = columns
	config.rows = rows
	return config
