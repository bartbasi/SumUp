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


func test_slate_one_line_bar_is_short() -> void:
	var skin: SkinData = SkinCatalog.get_skin(&"slate")
	var lane: SkinReward = _lane(&"slate")
	lane.set_areas(BOARD, HUD)
	lane.show_progress(_reward(2))
	var bar: Rect2 = lane.get("bar_rect").call() as Rect2
	var fill: float = float(skin.motion_spec(&"reward_2").get("lane_fill", 0.0))
	assert_true(bar.size.y >= fill, "at least lane_fill")
	assert_true(bar.size.y <= fill + skin.num(&"space_xs") * 4.0 + 40.0, "one line is not a two line bar (%.0f px)" % bar.size.y)
	lane.show_progress(_reward(2, 3))
	var tall: Rect2 = lane.get("bar_rect").call() as Rect2
	assert_true(tall.size.y > bar.size.y, "two lines are taller")


func test_second_beat_keeps_the_first_width() -> void:
	for skin_id: StringName in [&"gumdrop", &"nova"]:
		var lane: SkinReward = _lane(skin_id)
		lane.set_areas(BOARD, HUD)
		var length: float = lane.play(_reward(3, 4, true, true))
		var first: float = 0.0
		var widest_second: float = 0.0
		var narrowest_second: float = INF
		var steps: int = 40
		for i: int in steps + 1:
			lane.get("seek_play").call(length * float(i) / float(steps))
			var lines: PackedStringArray = lane.get("drawn_text").call() as PackedStringArray
			var width: float = (lane.get("lane_rect").call() as Rect2).size.x
			if lines.has("+1 star"):
				narrowest_second = minf(narrowest_second, width)
				widest_second = maxf(widest_second, width)
			elif not lines.is_empty():
				first = maxf(first, width)
		assert_true(first > 0.0 and narrowest_second < INF, "%s both beats seen" % skin_id)
		assert_true(narrowest_second >= first - 0.5, "%s second beat %.0f at least first %.0f" % [skin_id, narrowest_second, first])


func test_play_has_a_length_for_every_skin_level_and_step() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		for level: int in range(1, 6):
			for step: int in [level, 5, 10]:
				for marks: bool in [false, true]:
					var lane: SkinReward = _lane(skin_id)
					lane.set_areas(BOARD, HUD)
					var reward: ChainReward = _reward(level, 4, marks, marks)
					reward.step = step
					var seconds: float = lane.play(reward)
					var label: String = "%s level %d step %d marks %s" % [skin_id, level, step, marks]
					assert_true(seconds > 0.0, "%s length %.2f" % [label, seconds])
					var seen: float = 0.0
					var samples: int = 28
					var last_shown: float = 0.0
					for i: int in samples + 1:
						var t: float = seconds * float(i) / float(samples)
						lane.get("seek_play").call(t)
						if not (lane.get("drawn_text").call() as PackedStringArray).is_empty():
							last_shown = t
					assert_true(last_shown >= seconds * 0.5, "%s shows text for most of the play (last at %.2f of %.2f)" % [label, last_shown, seconds])
					assert_true((lane.get("pop_rect").call() as Rect2).size.x > 0.0, "%s has a lane" % label)


func test_gumdrop_pop_stays_in_the_column() -> void:
	var skin: SkinData = SkinCatalog.get_skin(&"gumdrop")
	for width: float in [1080.0, 1350.0, 1999.0]:
		var lane: SkinReward = UiKit.make_reward(skin)
		_made.append(lane)
		lane.size = Vector2(width, 2400.0)
		var hud: Rect2 = Rect2(0.0, 60.0, width, 380.0)
		lane.set_areas(Rect2(36.0, 500.0, width - 72.0, 1600.0), hud)
		var margin: float = skin.num(&"board_margin")
		for level: int in range(1, 6):
			var seconds: float = lane.play(_reward(level, 4, true, true))
			for i: int in 41:
				lane.get("seek_play").call(seconds * float(i) / 40.0)
				var rect: Rect2 = lane.get("pop_rect").call() as Rect2
				assert_true(rect.position.x >= margin - 0.5 and rect.end.x <= width - margin + 0.5, "width %d level %d t %d: pill %.1f to %.1f inside %.0f to %.0f" % [width, level, i, rect.position.x, rect.end.x, margin, width - margin])
