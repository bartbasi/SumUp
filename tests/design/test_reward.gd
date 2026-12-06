extends "res://tests/base_test.gd"
## SkinReward in every skin (DESIGN_SYSTEM.md 15.4, TH26): the words, the lines
## it shows, any call order, never blocking input, staying off the board, and a
## play that ends within L6's 2.8 seconds.

const BOARD: Rect2 = Rect2(36.0, 500.0, 1008.0, 1600.0)
const HUD: Rect2 = Rect2(36.0, 60.0, 1008.0, 380.0)
const BAND: Rect2 = Rect2(36.0, 400.0, 1008.0, 90.0)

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


func _lane(skin_id: StringName) -> SkinReward:
	var lane: SkinReward = UiKit.make_reward(SkinCatalog.get_skin(skin_id))
	_made.append(lane)
	lane.size = Vector2(1080.0, 2400.0)
	return lane


func _reward(level: int, mix: int = 0, star: bool = false, free: bool = false) -> ChainReward:
	var reward: ChainReward = ChainReward.new()
	reward.level = level
	reward.step = level
	reward.mix = mix
	reward.star = star
	reward.free_booster = free
	reward.bonus = BigNum.from_int(5 * level)
	reward.sum = BigNum.from_int(100)
	reward.points = reward.sum.add(reward.bonus)
	return reward


func test_words() -> void:
	assert_eq(SkinReward.word(0), "", "level 0")
	assert_eq(SkinReward.word(1), "Nice", "level 1")
	assert_eq(SkinReward.word(2), "Great", "level 2")
	assert_eq(SkinReward.word(3), "Superb", "level 3")
	assert_eq(SkinReward.word(4), "Amazing", "level 4")
	assert_eq(SkinReward.word(5), "Incredible", "level 5")
	assert_eq(SkinReward.word(6), "", "level 6 has no word")
	assert_eq(SkinReward.word(-1), "", "negative level")


func test_shown_text_lines() -> void:
	var lane: SkinReward = _lane(&"gumdrop")
	lane.set_areas(BOARD, HUD)
	lane.show_progress(_reward(2))
	assert_eq(lane.shown_text(), PackedStringArray(["Great +10"]), "word and bonus")
	lane.show_progress(_reward(2, 3))
	assert_eq(lane.shown_text(), PackedStringArray(["Great +10", "Mix of 3"]), "mix")
	var full: float = lane.play(_reward(3, 4, true, true))
	assert_true(full > 0.0, "a play has a length")
	var lines: PackedStringArray = lane.shown_text()
	assert_eq(lines, PackedStringArray(["Superb +15", "Mix of 4", "+1 star", "Free booster"]), "play lines")


func test_slate_lines_are_cased() -> void:
	var lane: SkinReward = _lane(&"slate")
	lane.set_areas(BOARD, HUD)
	lane.show_progress(_reward(1, 3))
	var lines: PackedStringArray = lane.shown_text()
	assert_eq(lines[0], "NICE +5", "slate word is upper case, the number is not changed")
	assert_eq(lines[1], "MIX OF 3", "slate mix")


func test_null_and_level_zero_hide() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var lane: SkinReward = _lane(skin_id)
		lane.set_areas(BOARD, HUD)
		lane.show_progress(_reward(2))
		assert_true(lane.shown_text().size() > 0, "%s shows" % skin_id)
		lane.show_progress(null)
		assert_eq(lane.shown_text().size(), 0, "%s null hides" % skin_id)
		lane.show_progress(_reward(2))
		lane.show_progress(_reward(0))
		assert_eq(lane.shown_text().size(), 0, "%s level 0 hides" % skin_id)


func test_any_call_order() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var lane: SkinReward = UiKit.make_reward(skin)
		_made.append(lane)
		# Before any areas or size, and twice in a row.
		lane.show_progress(null)
		lane.show_progress(_reward(3))
		lane.play(_reward(3, 3))
		lane.play(_reward(5, 5, true, true))
		lane.set_areas(BOARD, BAND)
		lane.set_areas(BOARD, HUD)
		lane.show_progress(null)
		lane.size = Vector2(1080.0, 2400.0)
		lane.play(_reward(1))
		assert_true(is_instance_valid(lane), "%s survived" % skin_id)


func test_never_blocks_input() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var lane: SkinReward = _lane(skin_id)
		assert_eq(lane.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s lane ignores the mouse" % skin_id)
		for child: Node in lane.get_children():
			var control: Control = child as Control
			if control != null:
				assert_eq(control.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s child ignores the mouse" % skin_id)


func test_play_is_within_limit() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var lane: SkinReward = _lane(skin_id)
		lane.set_areas(BOARD, HUD)
		for level: int in range(1, 6):
			var seconds: float = lane.play(_reward(level, 5, true, true))
			assert_true(seconds > 0.0 and seconds <= 2.8, "%s level %d play %.2f s" % [skin_id, level, seconds])


func test_lane_stays_off_the_board() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var lane: SkinReward = _lane(skin_id)
		lane.set_areas(BOARD, HUD)
		lane.show_progress(_reward(5, 5))
		var rect: Rect2 = lane.get("lane_rect").call() as Rect2
		var global: Rect2 = Rect2(rect.position + lane.global_position, rect.size)
		assert_false(global.intersects(BOARD), "%s lane clear of the board" % skin_id)
