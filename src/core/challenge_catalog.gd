class_name ChallengeCatalog extends RefCounted
## The shipped challenges (TH29). The stops are fixed data in challenge_data.gd,
## written by the generator in tools/challenges/java, never by hand (GDD 22.3).

const Data := preload("res://src/core/challenge_data.gd")


static func count() -> int:
	return Data.STOPS.size()


## The challenge of a stop, 1 to count(): a fresh copy each call, so a caller
## may change it. null for anything else.
static func get_def(stop: int) -> ChallengeDef:
	if stop < 1 or stop > count():
		return null
	var row: Dictionary = Data.STOPS[stop - 1]
	var def: ChallengeDef = ChallengeDef.new()
	def.stop = int(row["stop"])
	def.tier = int(row["tier"])
	def.moves = int(row["moves"])
	def.rows = int(row["rows"])
	def.columns = ChallengeDef.COLUMNS
	def.target = BigNum.from_int(int(row["target"]))
	def.cells = _longs(row["cells"])
	var queues: Array[PackedInt64Array] = []
	for queue: Array in row["queues"]:
		queues.append(_longs(queue))
	def.queues = queues
	var line: Array[PackedInt32Array] = []
	for chain: Array in row["line"]:
		var indexes: PackedInt32Array = PackedInt32Array()
		for index: int in chain:
			indexes.append(index)
		line.append(indexes)
	def.line = line
	return def


static func _longs(source: Array) -> PackedInt64Array:
	var out: PackedInt64Array = PackedInt64Array()
	for value: int in source:
		out.append(value)
	return out


## CHX of GDD 22.1, for tests in every area: a 4 row board, 2 moves, target 85.
## It is not a shipped stop, so its stop number is 0. The recorded line is the
## two chains of the worked example.
static func test_def() -> ChallengeDef:
	var def: ChallengeDef = ChallengeDef.new()
	def.stop = 0
	def.tier = 0
	def.moves = 2
	def.target = BigNum.from_int(85)
	def.columns = 5
	def.rows = 4
	# Tiles 2, 4, 8, 16 are the exponents 1, 2, 3, 4.
	def.cells = PackedInt64Array([
		1, 2, 1, 2, 1,
		3, 4, 3, 4, 3,
		1, 2, 1, 2, 1,
		3, 3, 3, 4, 3,
	])
	def.queues = [
		PackedInt64Array([2, 1, 3, 2, 1, 3]),
		PackedInt64Array([2, 3, 1, 2, 3, 1]),
		PackedInt64Array([3, 1, 2, 3, 1, 2]),
		PackedInt64Array([1, 2, 3, 1, 2, 3]),
		PackedInt64Array([2, 1, 2, 1, 2, 1]),
	]
	def.line = [
		PackedInt32Array([15, 16, 17, 18]),
		PackedInt32Array([0, 1, 6, 10, 11]),
	]
	return def
