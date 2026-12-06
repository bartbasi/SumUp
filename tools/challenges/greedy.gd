extends RefCounted
## The greedy players G1 and G2 of GDD 22.3 in GDScript, on the fast simulation
## in sim.gd (which tests/core cross checks against ChallengeRules). The Java
## tool (tools/challenges/java) measured the same players; the stop tests compare
## the two. Tools use preload and add no class names.
##
## Tie order: points then tiles for G1, tiles then points for G2, then the
## chain whose cells, sorted in reading order, come first, then the lower last cell.

const SimScript := preload("res://tools/challenges/sim.gd")


## True when the chain (mask_a, last_a) comes before (mask_b, last_b) in reading order.
static func earlier(mask_a: int, last_a: int, mask_b: int, last_b: int) -> bool:
	if mask_a != mask_b:
		var diff: int = mask_a ^ mask_b
		var low: int = diff & -diff
		return (mask_a & low) != 0
	return last_a < last_b


static func _better(moves: PackedInt64Array, a: int, b: int, by_length: bool) -> bool:
	var pa: int = moves[a * 4 + 2]
	var pb: int = moves[b * 4 + 2]
	var ca: int = moves[a * 4 + 3] & 255
	var cb: int = moves[b * 4 + 3] & 255
	if by_length:
		if ca != cb:
			return ca > cb
		if pa != pb:
			return pa > pb
	else:
		if pa != pb:
			return pa > pb
		if ca != cb:
			return ca > cb
	return earlier(moves[a * 4], moves[a * 4 + 1], moves[b * 4], moves[b * 4 + 1])


## The score G1 (by_length false) or G2 (true) reaches on a definition within its moves.
static func play(def: ChallengeDef, by_length: bool) -> int:
	var queues: Array[PackedInt32Array] = []
	for queue: PackedInt64Array in def.queues:
		var copy: PackedInt32Array = PackedInt32Array()
		for tile: int in queue:
			copy.append(tile)
		queues.append(copy)
	var sim: RefCounted = SimScript.make(def.rows, queues)
	var cells: PackedInt32Array = PackedInt32Array()
	for tile: int in def.cells:
		cells.append(tile)
	var pos: PackedInt32Array = sim.start_pos()
	var score: int = 0
	for step: int in def.moves:
		var moves: PackedInt64Array = sim.enumerate(cells)
		var total: int = moves.size() / 4
		if total == 0:
			break
		var pick: int = 0
		for index: int in range(1, total):
			if _better(moves, index, pick, by_length):
				pick = index
		var applied: Array = sim.apply(cells, pos, moves[pick * 4], moves[pick * 4 + 1], moves[pick * 4 + 3] >> 8)
		score += moves[pick * 4 + 2]
		cells = applied[0]
		pos = applied[1]
	return score
