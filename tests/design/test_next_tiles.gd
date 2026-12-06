extends "res://tests/base_test.gd"
## SkinNextTiles in every skin (DESIGN_SYSTEM.md 15.6): 1 to 3 shown, any
## column count, real tiles, the advance, and the height it asks for.

var _made: Array[Node] = []


func before_each() -> void:
	Motion.bind_tweens = false


func after_each() -> void:
	Motion.bind_tweens = true
	for tween: Tween in (Engine.get_main_loop() as SceneTree).get_processed_tweens():
		tween.kill()
	for node: Node in _made:
		if is_instance_valid(node):
			node.free()
	_made.clear()


func _next(skin_id: StringName, columns: int, shown: int) -> SkinNextTiles:
	var skin: SkinData = SkinCatalog.get_skin(skin_id)
	var next: SkinNextTiles = UiKit.make_next_tiles(skin)
	_made.append(next)
	next.setup(skin, columns, shown)
	var pitch: float = 1008.0 / float(columns)
	next.size = Vector2(1008.0, next.preferred_height(1008.0))
	next.set_columns(pitch * 0.5, pitch)
	return next


func _tiles(columns: int, depth: int, base: int) -> Array[PackedInt64Array]:
	var out: Array[PackedInt64Array] = []
	for c: int in columns:
		var column: PackedInt64Array = PackedInt64Array()
		for d: int in depth:
			column.append(base + c + d)
		out.append(column)
	return out


func test_shown_tiles_follow_set_tiles() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		for shown: int in [1, 2, 3]:
			var next: SkinNextTiles = _next(skin_id, 5, shown)
			next.set_tiles(_tiles(5, 3, 1))
			var got: Array[PackedInt64Array] = next.shown_tiles()
			assert_eq(got.size(), 5, "%s columns" % skin_id)
			assert_eq(got[0].size(), shown, "%s %d shown" % [skin_id, shown])
			assert_eq(got[2][0], 3, "%s next to drop first" % skin_id)


func test_any_column_count() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		for columns: int in [1, 4, 5, 6, 8]:
			var next: SkinNextTiles = _next(skin_id, columns, 3)
			next.set_tiles(_tiles(columns, 3, 2))
			assert_eq(next.shown_tiles().size(), columns, "%s %d columns" % [skin_id, columns])


func test_tiles_are_real_tile_views_with_a_number() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var next: SkinNextTiles = _next(skin_id, 5, 3)
		next.set_tiles(_tiles(5, 3, 1))
		for slot: int in 3:
			var view: SkinTileView = next.tile_view(0, slot)
			assert_true(view.visible, "%s slot %d shows" % [skin_id, slot])
			assert_true(view.size.x > 0.0, "%s slot %d has a size" % [skin_id, slot])
		var near: SkinTileView = next.tile_view(0, 0)
		var far: SkinTileView = next.tile_view(0, 2)
		assert_true(near.size.x > far.size.x, "%s nearest tile is the biggest" % skin_id)
		assert_true(near.modulate.a > far.modulate.a, "%s far tiles fade" % skin_id)
		assert_true(next.slot_rect(0, 0).position.y > next.slot_rect(0, 2).position.y, "%s next is nearest the board" % skin_id)


func test_short_columns_leave_slots_empty() -> void:
	var next: SkinNextTiles = _next(&"gumdrop", 3, 3)
	var tiles: Array[PackedInt64Array] = _tiles(3, 1, 4)
	next.set_tiles(tiles)
	assert_true(next.tile_view(1, 0).visible, "the one tile shows")
	assert_false(next.tile_view(1, 1).visible, "no second tile")
	assert_eq(next.shown_tiles()[1].size(), 1, "one shown")


func test_advance_ends_showing_the_new_tiles() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var next: SkinNextTiles = _next(skin_id, 5, 3)
		next.set_tiles(_tiles(5, 3, 1))
		var taken: PackedInt32Array = PackedInt32Array([1, 0, 2, 0, 1])
		var fresh: Array[PackedInt64Array] = _tiles(5, 3, 7)
		var seconds: float = next.play_advance(fresh, taken)
		assert_true(seconds > 0.0 and seconds <= 2.8, "%s advance length %.2f" % [skin_id, seconds])
		assert_eq(next.shown_tiles(), fresh, "%s shows the new tiles at once" % skin_id)
		next.seek_advance(seconds * 0.5)
		next.seek_advance(seconds)
		for slot: int in 3:
			var rect: Rect2 = next.slot_rect(2, slot)
			assert_near(next.tile_view(2, slot).size.x, rect.size.x, 0.01, "%s slot %d settled" % [skin_id, slot])


func test_advance_with_nothing_taken_is_instant() -> void:
	var next: SkinNextTiles = _next(&"nova", 5, 3)
	next.set_tiles(_tiles(5, 3, 1))
	var seconds: float = next.play_advance(_tiles(5, 3, 9), PackedInt32Array([0, 0, 0, 0, 0]))
	assert_eq(seconds, 0.0, "nothing moves")


func test_call_order_and_input() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var next: SkinNextTiles = SkinNextTiles.new()
		_made.append(next)
		# Before setup: nothing may fail.
		next.set_tiles(_tiles(3, 3, 1))
		next.play_advance(_tiles(3, 3, 1), PackedInt32Array([1, 1, 1]))
		next.setup(skin, 3, 3)
		next.set_tiles(_tiles(5, 3, 1))
		next.set_columns(100.0, 200.0)
		assert_eq(next.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % skin_id)
		assert_eq(next.shown_tiles().size(), 3, "%s extra columns ignored" % skin_id)


func test_preferred_height_grows_with_depth() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var one: SkinNextTiles = _next(skin_id, 5, 1)
		var three: SkinNextTiles = _next(skin_id, 5, 3)
		assert_true(three.preferred_height(1008.0) > one.preferred_height(1008.0), "%s deeper is taller" % skin_id)
		assert_true(three.preferred_height(1008.0) > three.preferred_height(700.0), "%s wider board is taller" % skin_id)
