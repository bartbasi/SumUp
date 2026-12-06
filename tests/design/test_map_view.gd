extends "res://tests/base_test.gd"
## SkinMapView in every skin (DESIGN_SYSTEM.md 15.8): geometry, states, taps
## that fire once and never on a drag, and the light.

var _made: Array[Node] = []
var _taps: Array[int] = []


func before_each() -> void:
	Motion.bind_tweens = false
	_taps.clear()


func after_each() -> void:
	Motion.bind_tweens = true
	for tween: Tween in (Engine.get_main_loop() as SceneTree).get_processed_tweens():
		tween.kill()
	for node: Node in _made:
		if is_instance_valid(node):
			node.free()
	_made.clear()


func _moves() -> PackedInt32Array:
	var moves: PackedInt32Array = PackedInt32Array()
	for i: int in 30:
		moves.append(5 + i % 7)
	return moves


func _states(beaten: int) -> PackedInt32Array:
	var states: PackedInt32Array = PackedInt32Array()
	for i: int in 30:
		if i < beaten:
			states.append(ChallengeProgress.StopState.BEATEN)
		elif i == beaten:
			states.append(ChallengeProgress.StopState.NEXT)
		elif i == beaten + 1:
			states.append(ChallengeProgress.StopState.OPEN)
		else:
			states.append(ChallengeProgress.StopState.LOCKED)
	return states


func _map(skin_id: StringName, beaten: int = 3) -> SkinMapView:
	var map: SkinMapView = UiKit.make_map_view(SkinCatalog.get_skin(skin_id))
	_made.append(map)
	map.setup(SkinCatalog.get_skin(skin_id), _moves())
	map.size = Vector2(1008.0, map.preferred_height(1008.0))
	map.notification(Control.NOTIFICATION_RESIZED)
	map.set_states(_states(beaten))
	map.stop_pressed.connect(func(stop: int) -> void: _taps.append(stop))
	return map


func _touch(index: int, at: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	return event


func _click(at: Vector2, pressed: bool) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	return event


func test_geometry_follows_the_tokens() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var map: SkinMapView = _map(skin_id)
		var pitch: float = skin.num(&"map_pitch")
		assert_near(map.preferred_height(1008.0), skin.num(&"map_pad") * 2.0 + pitch * 29.0, 0.01, "%s height" % skin_id)
		assert_near(map.custom_minimum_size.y, map.preferred_height(1008.0), 0.01, "%s minimum height" % skin_id)
		var first: Vector2 = map.stop_center(1)
		var second: Vector2 = map.stop_center(2)
		assert_near(first.y - second.y, pitch, 0.01, "%s stops are a pitch apart" % skin_id)
		assert_true(first.y > map.stop_center(30).y, "%s stop 1 is at the bottom" % skin_id)
		var expected_x: float = 504.0 + skin.num(&"map_amplitude") * 1008.0 * sin(2.0 * skin.num(&"map_phase"))
		assert_near(second.x, expected_x, 0.01, "%s winds by a sine" % skin_id)
		assert_eq(map.stop_center(0), Vector2.ZERO, "%s stop 0" % skin_id)
		assert_eq(map.stop_center(31), Vector2.ZERO, "%s stop 31" % skin_id)


func test_stops_stay_inside_the_width() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var map: SkinMapView = _map(skin_id)
		var half: float = skin.num(&"stop_size") * skin.num(&"stop_next_scale") * 0.5
		for stop: int in range(1, 31):
			var x: float = map.stop_center(stop).x
			assert_true(x - half >= 0.0 and x + half <= 1008.0, "%s stop %d inside" % [skin_id, stop])


func test_labels() -> void:
	var map: SkinMapView = _map(&"gumdrop")
	assert_eq(map.get("label_text").call(1), "5 moves", "gumdrop label")
	assert_eq(_map(&"slate").get("label_text").call(1), "5 MOVES", "slate label")
	assert_eq(_map(&"gumdrop").get("label_text").call(30), "6 moves", "stop 30")


func test_a_tap_fires_once() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		_taps.clear()
		var map: SkinMapView = _map(skin_id)
		var at: Vector2 = map.stop_center(5)
		map._gui_input(_touch(0, at, true))
		map._gui_input(_touch(0, at, false))
		assert_eq(_taps, [5] as Array[int], "%s touch tap" % skin_id)
		# The emulated mouse copies of a touch never count.
		var copy: InputEventMouseButton = _click(at, true)
		copy.device = InputEvent.DEVICE_ID_EMULATION
		map._gui_input(copy)
		copy = _click(at, false)
		copy.device = InputEvent.DEVICE_ID_EMULATION
		map._gui_input(copy)
		assert_eq(_taps.size(), 1, "%s emulated copies ignored" % skin_id)
		map._gui_input(_click(at, true))
		map._gui_input(_click(at, false))
		assert_eq(_taps.size(), 2, "%s mouse tap" % skin_id)


func test_locked_stops_report_too() -> void:
	var map: SkinMapView = _map(&"nova")
	var at: Vector2 = map.stop_center(20)
	map._gui_input(_touch(0, at, true))
	map._gui_input(_touch(0, at, false))
	assert_eq(_taps, [20] as Array[int], "a locked stop is reported")


func test_a_drag_is_not_a_tap() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var map: SkinMapView = _map(skin_id)
		var at: Vector2 = map.stop_center(5)
		map._gui_input(_touch(0, at, true))
		var drag: InputEventScreenDrag = InputEventScreenDrag.new()
		drag.index = 0
		drag.position = at + Vector2(0.0, 60.0)
		drag.relative = Vector2(0.0, 60.0)
		map._gui_input(drag)
		map._gui_input(_touch(0, at + Vector2(0.0, 60.0), false))
		assert_eq(_taps.size(), 0, "%s drag does not tap" % skin_id)
		# A small wobble is still a tap.
		map._gui_input(_touch(0, at, true))
		map._gui_input(_touch(0, at + Vector2(4.0, 3.0), false))
		assert_eq(_taps.size(), 1, "%s wobble taps" % skin_id)
		_taps.clear()


func test_a_tap_on_empty_space_does_nothing() -> void:
	var map: SkinMapView = _map(&"slate")
	var at: Vector2 = Vector2(4.0, 4.0)
	map._gui_input(_touch(0, at, true))
	map._gui_input(_touch(0, at, false))
	assert_eq(_taps.size(), 0, "nothing there")


func test_events_are_not_accepted() -> void:
	# The scroll container above must still see every drag.
	var map: SkinMapView = _map(&"gumdrop")
	assert_eq(map.mouse_filter, Control.MOUSE_FILTER_PASS, "events pass on to the scroll container")


func test_light_turns_a_stop_on() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var map: SkinMapView = _map(skin_id, 3)
		assert_eq(int(map.get("light_stop").call()), 0, "%s no light yet" % skin_id)
		map.set_states(_states(4))
		assert_eq(int(map.get("light_stop").call()), 4, "%s stop 4 lights" % skin_id)
		map.get("seek_light").call(0.0)
		assert_near(float(map.get("light_progress").call()), 0.0, 0.001, "%s starts at 0" % skin_id)
		var seconds: float = float(SkinCatalog.get_skin(skin_id).motion_spec(&"map_light").get("duration", 0.0))
		map.get("seek_light").call(seconds)
		assert_near(float(map.get("light_progress").call()), 1.0, 0.001, "%s ends at 1" % skin_id)


func test_setup_with_nothing_and_any_order() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var map: SkinMapView = UiKit.make_map_view(skin)
		_made.append(map)
		map.set_states(_states(2))
		assert_eq(map.stop_center(1), Vector2.ZERO, "%s no stops yet" % skin_id)
		assert_eq(map.preferred_height(1008.0), 0.0, "%s no height yet" % skin_id)
		map.setup(skin, _moves())
		map.set_states(PackedInt32Array([ChallengeProgress.StopState.NEXT]))
		assert_true(map.preferred_height(1008.0) > 0.0, "%s has height" % skin_id)


func _real_moves(mixed: bool) -> PackedInt32Array:
	var moves: PackedInt32Array = PackedInt32Array()
	for i: int in 30:
		if mixed:
			moves.append([3, 10, 5][i % 3])
		else:
			moves.append(3 if i < 10 else (5 if i < 20 else 10))
	return moves


func test_labels_stay_in_the_column_and_off_the_path() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		for mixed: bool in [false, true]:
			for width: float in [904.0, 1080.0]:
				var map: SkinMapView = UiKit.make_map_view(skin)
				_made.append(map)
				map.setup(skin, _real_moves(mixed))
				map.size = Vector2(width, map.preferred_height(width))
				map.notification(Control.NOTIFICATION_RESIZED)
				map.set_states(_states(5))
				var rects: Array[Rect2] = map.get("label_rects").call() as Array[Rect2]
				assert_eq(rects.size(), 30, "%s one label per stop" % skin_id)
				var margin: float = skin.num(&"board_margin")
				var path: PackedVector2Array = map.get("path_points").call() as PackedVector2Array
				for i: int in rects.size():
					var rect: Rect2 = rects[i]
					assert_true(rect.position.x >= margin and rect.end.x <= width - margin, "%s %s stop %d label inside the margins at %d" % [skin_id, mixed, i + 1, width])
					var center: Vector2 = map.stop_center(i + 1)
					assert_near(rect.get_center().y, center.y, 12.0, "%s label level with its stop" % skin_id)
					for point: Vector2 in path:
						assert_false(rect.grow(2.0).has_point(point), "%s %s stop %d label clear of the path" % [skin_id, mixed, i + 1])
