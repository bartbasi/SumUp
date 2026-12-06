extends "res://tests/base_test.gd"
## SkinChallengeHud in every skin (DESIGN_SYSTEM.md 15.6): texts, the score's
## fit, the pause signal, Slate's context row and preview slot, input.

var _made: Array[Node] = []


func before_each() -> void:
	Motion.bind_tweens = false


func after_each() -> void:
	Motion.bind_tweens = true
	for node: Node in _made:
		if is_instance_valid(node):
			node.free()
	_made.clear()


func _hud(skin_id: StringName, width: float = 1008.0) -> SkinChallengeHud:
	var hud: SkinChallengeHud = UiKit.make_challenge_hud(SkinCatalog.get_skin(skin_id))
	_made.append(hud)
	hud.size = Vector2(width, hud.preferred_height())
	hud.notification(Control.NOTIFICATION_RESIZED)
	return hud


func test_preferred_height_is_the_token() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var hud: SkinChallengeHud = _hud(skin_id)
		assert_eq(hud.preferred_height(), skin.num(&"challenge_hud_height"), "%s height" % skin_id)


func test_texts() -> void:
	var texts: Dictionary[StringName, PackedStringArray] = {
		&"gumdrop": PackedStringArray(["Challenge 7 of 30", "Reach 150,000", "5", "Moves"]),
		&"slate": PackedStringArray(["CHALLENGE 7 OF 30", "REACH 150,000", "5", "MOVES LEFT"]),
		&"nova": PackedStringArray(["challenge 7 of 30", "reach 150,000", "5", "moves left"]),
	}
	for skin_id: StringName in SkinCatalog.IDS:
		var hud: SkinChallengeHud = _hud(skin_id)
		hud.set_challenge(7, 30, 12, BigNum.from_int(150000))
		hud.set_progress(BigNum.from_int(45000), 5)
		assert_eq(hud.get("shown_texts").call(), texts[skin_id], "%s texts" % skin_id)
		assert_eq(hud.score_label().text, "45,000", "%s score" % skin_id)


func test_set_challenge_resets_the_score() -> void:
	var hud: SkinChallengeHud = _hud(&"gumdrop")
	hud.set_challenge(1, 30, 10, BigNum.from_int(100))
	hud.set_progress(BigNum.from_int(70), 4)
	hud.set_challenge(2, 30, 8, BigNum.from_int(200))
	assert_eq(hud.score_label().text, "0", "score back to 0")
	assert_eq(hud.get("shown_texts").call()[2], "8", "moves back to the limit")


func test_progress_share() -> void:
	var hud: SkinChallengeHud = _hud(&"nova")
	hud.set_challenge(1, 30, 10, BigNum.from_int(200))
	hud.set_progress(BigNum.from_int(50), 9)
	assert_near(float(hud.get("progress_share").call()), 0.25, 0.0001, "a quarter")
	hud.set_progress(BigNum.from_int(500), 8)
	assert_near(float(hud.get("progress_share").call()), 1.0, 0.0001, "capped at 1")
	hud.set_challenge(1, 30, 10, BigNum.zero())
	assert_near(float(hud.get("progress_share").call()), 0.0, 0.0001, "no target")


func test_last_moves_only() -> void:
	var hud: SkinChallengeHud = _hud(&"slate")
	hud.set_challenge(1, 30, 10, BigNum.from_int(100))
	hud.set_progress(BigNum.zero(), 4)
	assert_false(bool(hud.get("last_moves").call()), "four left is not last")
	hud.set_progress(BigNum.zero(), 3)
	assert_true(bool(hud.get("last_moves").call()), "three left is last")


func test_long_score_fits() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var hud: SkinChallengeHud = _hud(skin_id, 936.0)
		hud.set_challenge(30, 30, 20, BigNum.parse("9221253119629040934", 40))
		hud.set_progress(BigNum.parse("9221253119629040934", 40), 1)
		var label: Label = hud.score_label()
		var font: Font = skin.font(&"display")
		var fitted: int = label.get_theme_font_size(&"font_size")
		var width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x
		assert_true(width <= label.size.x + 0.5, "%s long score fits its slot (%.0f of %.0f)" % [skin_id, width, label.size.x])
		assert_true(label.position.x >= 0.0 and label.position.x + label.size.x <= hud.size.x + 0.5, "%s score inside the HUD" % skin_id)


func test_pause_signal_and_input() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var hud: SkinChallengeHud = _hud(skin_id)
		assert_eq(hud.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s hud ignores the mouse" % skin_id)
		var pause: Control = hud.get_node("Pause") as Control
		assert_not_null(pause, "%s has Pause" % skin_id)
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		assert_true(pause.size.x >= skin.num(&"touch_min") and pause.size.y >= skin.num(&"touch_min"), "%s pause is a touch target" % skin_id)
		var emitted: Array[int] = [0]
		hud.pause_pressed.connect(func() -> void: emitted[0] += 1)
		pause.emit_signal(&"tapped")
		assert_eq(emitted[0], 1, "%s pause_pressed once" % skin_id)


func test_context_and_preview_slot() -> void:
	var slate: SkinChallengeHud = _hud(&"slate")
	assert_not_null(slate.preview_slot(), "slate has a preview slot")
	assert_true(slate.preview_slot().size.x > 0.0, "the slot has a size")
	slate.set_context("Chain 6", false)
	assert_eq(slate.get("context_text").call(), "CHAIN 6", "slate cases the context")
	for skin_id: StringName in [&"gumdrop", &"nova"]:
		var hud: SkinChallengeHud = _hud(skin_id)
		assert_null(hud.preview_slot(), "%s previews on the board" % skin_id)
		hud.set_context("Chain 6", true)


func test_parts_stay_inside() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var hud: SkinChallengeHud = _hud(skin_id)
		hud.set_challenge(30, 30, 99, BigNum.parse("123456789012", 40))
		hud.set_progress(BigNum.parse("98765", 40), 99)
		var pause: Control = hud.get_node("Pause") as Control
		assert_true(Rect2(Vector2.ZERO, hud.size).encloses(Rect2(pause.position, pause.size)), "%s pause inside" % skin_id)
		# The label box may reach above the HUD by the font's empty headroom; its digits do not.
		var score: Label = hud.score_label()
		assert_true(score.position.x >= 0.0 and score.position.x + score.size.x <= hud.size.x + 0.5, "%s score inside across" % skin_id)
		assert_true(score.position.y + score.size.y <= hud.size.y + 0.5, "%s score above the bottom" % skin_id)
