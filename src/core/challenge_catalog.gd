class_name ChallengeCatalog extends RefCounted
## The shipped challenges (TH29). Part 1: no stop is shipped yet, so count()
## is 0 and get_def() gives null. The 30 stops come from the generator.


static func count() -> int:
	return 0


## The challenge of a stop, 1 to count(). null for anything else.
static func get_def(stop: int) -> ChallengeDef:
	if stop < 1 or stop > count():
		return null
	return null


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
