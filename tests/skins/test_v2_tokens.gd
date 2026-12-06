extends "res://tests/base_test.gd"
## The version 2 tokens (DESIGN_SYSTEM.md 15.12): every skin resource holds
## exactly the values of tools/v2_spec.gd, the palette, the numbers and the
## motion rows with their extras, and the schema lists every name.

const V2Spec: GDScript = preload("res://tools/v2_spec.gd")


func test_every_skin_validates_with_the_version_2_names() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		assert_eq(skin.validate(), PackedStringArray(), "%s validate()" % skin_id)


func test_the_schema_lists_every_version_2_name() -> void:
	for name: String in V2Spec.PALETTE_NAMES:
		assert_true(SkinData.SHARED_PALETTE.has(StringName(name)), "SHARED_PALETTE has %s" % name)
	for name: String in V2Spec.NUMBER_NAMES:
		assert_true(SkinData.SHARED_NUMBERS.has(StringName(name)), "SHARED_NUMBERS has %s" % name)
	for name: String in V2Spec.MOTION_NAMES:
		assert_true(SkinData.MOTION_NAMES.has(StringName(name)), "MOTION_NAMES has %s" % name)


func test_validate_reports_a_missing_version_2_token() -> void:
	var skin: SkinData = SkinCatalog.get_skin(&"gumdrop").duplicate(true) as SkinData
	skin.palette.erase(&"reward_3")
	skin.numbers.erase(&"map_pitch")
	skin.motion.erase(&"reward_cue")
	var problems: PackedStringArray = skin.validate()
	assert_eq(problems.size(), 3, "three tokens missing: %s" % ", ".join(problems))


func test_palette_matches_the_spec() -> void:
	for skin_id: String in V2Spec.SKIN_IDS:
		var skin: SkinData = SkinCatalog.get_skin(StringName(skin_id))
		var palette: Dictionary = V2Spec.palette(skin_id)
		assert_eq(palette.size(), V2Spec.PALETTE_NAMES.size(), "%s spec palette size" % skin_id)
		for name: String in palette:
			assert_eq(skin.color(StringName(name)).to_html(true), (palette[name] as Color).to_html(true), "%s palette %s" % [skin_id, name])


func test_numbers_match_the_spec() -> void:
	for skin_id: String in V2Spec.SKIN_IDS:
		var skin: SkinData = SkinCatalog.get_skin(StringName(skin_id))
		var numbers: Dictionary = V2Spec.numbers(skin_id)
		assert_eq(numbers.size(), V2Spec.NUMBER_NAMES.size(), "%s spec number count" % skin_id)
		for name: String in numbers:
			assert_near(skin.num(StringName(name)), float(numbers[name]), 0.0001, "%s number %s" % [skin_id, name])


func test_motion_matches_the_spec_with_every_extra() -> void:
	for skin_id: String in V2Spec.SKIN_IDS:
		var skin: SkinData = SkinCatalog.get_skin(StringName(skin_id))
		var motion: Dictionary = V2Spec.motion(skin_id)
		assert_eq(motion.size(), V2Spec.MOTION_NAMES.size(), "%s spec motion count" % skin_id)
		for name: String in motion:
			var spec: Dictionary = skin.motion_spec(StringName(name))
			var expected: Dictionary = motion[name]
			assert_eq(spec.size(), expected.size(), "%s %s has the same keys" % [skin_id, name])
			for key: String in expected:
				assert_true(spec.has(key), "%s %s has %s" % [skin_id, name, key])
				assert_near(float(spec.get(key, -1.0e9)), float(expected[key]), 0.0001, "%s %s.%s" % [skin_id, name, key])
