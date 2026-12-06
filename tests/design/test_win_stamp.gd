extends "res://tests/base_test.gd"
## SkinWinStamp in every skin (DESIGN_SYSTEM.md 15.7): size, length, a play
## that can run twice, and never blocking input.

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


func _stamp(skin_id: StringName) -> SkinWinStamp:
	var stamp: SkinWinStamp = UiKit.make_win_stamp(SkinCatalog.get_skin(skin_id))
	_made.append(stamp)
	return stamp


func test_size_and_input() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var stamp: SkinWinStamp = _stamp(skin_id)
		assert_eq(stamp.size, Vector2(skin.num(&"win_stamp"), skin.num(&"win_stamp")), "%s win_stamp square" % skin_id)
		assert_eq(stamp.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % skin_id)


func test_length_matches_the_burst() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var stamp: SkinWinStamp = _stamp(skin_id)
		var seconds: float = stamp.play()
		assert_true(seconds > 0.0 and seconds <= 2.8, "%s length %.2f" % [skin_id, seconds])
		var spec: Dictionary = SkinCatalog.get_skin(skin_id).motion_spec(&"win_pop")
		assert_true(seconds >= float(spec.get("duration", 0.0)), "%s covers the pop" % skin_id)


func test_pop_grows_to_full_size() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var stamp: SkinWinStamp = _stamp(skin_id)
		stamp.play()
		stamp.get("seek_play").call(0.0)
		assert_true(float(stamp.get("body_alpha").call()) < 1.0, "%s starts unseen" % skin_id)
		stamp.get("seek_play").call(float(stamp.get("total_time").call()))
		assert_near(float(stamp.get("body_scale").call()), 1.0, 0.001, "%s ends at full size" % skin_id)
		assert_near(float(stamp.get("body_alpha").call()), 1.0, 0.001, "%s ends opaque" % skin_id)


func test_plays_twice_and_before_the_tree() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var stamp: SkinWinStamp = _stamp(skin_id)
		var first: float = stamp.play()
		var second: float = stamp.play()
		assert_eq(first, second, "%s same length each time" % skin_id)
