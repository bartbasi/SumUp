extends SceneTree
## Reward and version 2 token check (DESIGN_SYSTEM.md 15.2, 15.12).
##
## Run from the repo root:
##     godot --headless --path . --script res://tools/reward_check.gd
##
## For every skin it takes the version 2 values (tools/v2_spec.gd) and proves:
##   1. every new name is there: the palette names, the numbers and the motion
##      rows, each row with the extras its siblings have;
##   2. the reward grows: from level 1 to level 5 no size, count, reach,
##      brightness or hold ever gets smaller (GDD 11.7), and the lane's word
##      sizes rise;
##   3. the limits that keep the effect safe (15.2, L1 to L7): the strongest
##      layer over the board stays at or below 0.14 alpha with a rise of at
##      least 0.10 s and a fall of at least 0.30 s, the board never moves more
##      than 10 px and never turns faster than every 0.07 s, a reward lane
##      never runs longer than 2.8 s and a board part never longer than 1.8 s,
##      at the highest step;
##   4. when the skin resource already holds the version 2 values, that they
##      are exactly these (the numbers, the palette and every motion extra).
##
## Exits with 0 when everything passes and 1 otherwise.

const V2Spec: GDScript = preload("res://tools/v2_spec.gd")

## The step a level 5 chain can reach at most (GDD 11.6: 40 tiles is step 10).
const TOP_STEP: int = 10
## Keys of each skin's level rows that may never fall from one level to the next.
const GROWING: Dictionary = {
	"gumdrop": ["duration", "pre_rope", "pre_ring", "pre_shine", "dots", "dot_size", "dot_reach", "dot_time", "rings",
		"ring_reach", "ring_time", "wave", "glints", "tint", "shake", "lane_hold", "lane_peak", "halo"],
	"slate": ["duration", "pre_line", "pre_node", "pre_brackets", "pre_double", "frames", "frame_reach", "frame_time",
		"rules", "edge", "jolt", "lane_fill", "lane_hold"],
	"nova": ["duration", "pre_glow_w", "pre_glow_a", "pre_motes", "pre_chain_glow", "pre_rim", "rings", "ring_reach",
		"sparks", "spark_size", "spark_reach", "bloom", "wash", "breath", "lane_hold", "glow"],
}

var _checked: int = 0
var _failed: int = 0


func _initialize() -> void:
	print("Reward and version 2 token check (DESIGN_SYSTEM.md 15.2, 15.12).")
	for skin_id: String in V2Spec.SKIN_IDS:
		_check_skin(skin_id)
	print("")
	print("%s: %d checks, %d failed." % ["PASS" if _failed == 0 else "FAIL", _checked, _failed])
	quit(0 if _failed == 0 else 1)


func _check_skin(skin_id: String) -> void:
	print("")
	var palette: Dictionary = V2Spec.palette(skin_id)
	var numbers: Dictionary = V2Spec.numbers(skin_id)
	var motion: Dictionary = V2Spec.motion(skin_id)
	print(skin_id)
	# 1. Names.
	for name: String in V2Spec.PALETTE_NAMES:
		_report("palette %s present" % name, palette.has(name))
	var missing_numbers: PackedStringArray = PackedStringArray()
	for name: String in V2Spec.NUMBER_NAMES:
		if not numbers.has(name):
			missing_numbers.append(name)
	_report("all %d number names present%s" % [V2Spec.NUMBER_NAMES.size(), "" if missing_numbers.is_empty() else ", missing " + ", ".join(missing_numbers)], missing_numbers.is_empty())
	var missing_motion: PackedStringArray = PackedStringArray()
	for name: String in V2Spec.MOTION_NAMES:
		if not motion.has(name):
			missing_motion.append(name)
	_report("all %d motion rows present%s" % [V2Spec.MOTION_NAMES.size(), "" if missing_motion.is_empty() else ", missing " + ", ".join(missing_motion)], missing_motion.is_empty())
	if not missing_motion.is_empty():
		return
	var same_keys: bool = true
	var first_keys: Array = (motion["reward_1"] as Dictionary).keys()
	for level: int in range(2, 6):
		var keys: Array = (motion["reward_%d" % level] as Dictionary).keys()
		if keys.size() != first_keys.size():
			same_keys = false
		for key: Variant in first_keys:
			if not keys.has(key):
				same_keys = false
	_report("reward_1 to reward_5 define the same extras", same_keys)

	# 2. Growth.
	var growing: Array = GROWING.get(skin_id, [])
	var ok_growth: bool = true
	var bad: PackedStringArray = PackedStringArray()
	for key: String in growing:
		for level: int in range(2, 6):
			var before: float = float((motion["reward_%d" % (level - 1)] as Dictionary).get(key, 0.0))
			var after: float = float((motion["reward_%d" % level] as Dictionary).get(key, 0.0))
			if after < before:
				ok_growth = false
				bad.append("%s %d to %d" % [key, level - 1, level])
	_report("the reward never gets smaller from level 1 to 5%s" % ("" if ok_growth else ": " + ", ".join(bad)), ok_growth)
	var words_rise: bool = true
	for level: int in range(2, 6):
		if float(numbers["reward_word_%d" % level]) <= float(numbers["reward_word_%d" % (level - 1)]):
			words_rise = false
	_report("the lane's word size rises with every level", words_rise)
	var top_word: float = minf(float(numbers["reward_word_5"]) + float(numbers["reward_word_step"]) * (TOP_STEP - 5), float(numbers["reward_word_cap"]))
	_report("the word at step %d is %d px (the cap %d holds it there); the cap is not below level 5's %d px" % [TOP_STEP, roundi(top_word), roundi(float(numbers["reward_word_cap"])), roundi(float(numbers["reward_word_5"]))],
		float(numbers["reward_word_cap"]) >= float(numbers["reward_word_5"]))
	_report("reward_word_min %d is below level 1's word %d" % [roundi(float(numbers["reward_word_min"])), roundi(float(numbers["reward_word_1"]))],
		float(numbers["reward_word_min"]) < float(numbers["reward_word_1"]))

	# 3. Limits, at the highest step.
	var top: Dictionary = motion["reward_5"]
	var extra_steps: float = float(TOP_STEP - 5)
	var tint_peak: float = maxf(float(top.get("tint", 0.0)), float(top.get("wash", 0.0)))
	_report("L2: the strongest layer over the board peaks at %.2f alpha (limit %.2f)" % [tint_peak, V2Spec.LIMIT_TINT_ALPHA], tint_peak <= V2Spec.LIMIT_TINT_ALPHA)
	if top.has("tint"):
		_report("L2: the tint rises in %.2f s and falls in %.2f s (at least %.2f and %.2f)" % [float(top["tint_in"]), float(top["tint_out"]), V2Spec.LIMIT_TINT_RISE, V2Spec.LIMIT_TINT_FALL],
			float(top["tint_in"]) >= V2Spec.LIMIT_TINT_RISE and float(top["tint_out"]) >= V2Spec.LIMIT_TINT_FALL)
	if top.has("wash"):
		_report("L2: the wash rises in %.2f s and falls in %.2f s (at least %.2f and %.2f)" % [float(top["wash_in"]), float(top["wash_out"]), V2Spec.LIMIT_TINT_RISE, V2Spec.LIMIT_TINT_FALL],
			float(top["wash_in"]) >= V2Spec.LIMIT_TINT_RISE and float(top["wash_out"]) >= V2Spec.LIMIT_TINT_FALL)
	if top.has("shake"):
		var amplitude: float = float(top["shake"]) + float(top["shake_step"]) * extra_steps
		_report("L4: the board moves at most %.1f px at step %d (limit %.0f)" % [amplitude, TOP_STEP, V2Spec.LIMIT_SHAKE_PX], amplitude <= V2Spec.LIMIT_SHAKE_PX)
		var turn: float = float(top["shake_time"]) / 4.0
		_report("L4: the board turns every %.3f s at the fastest (at least %.2f)" % [turn, V2Spec.LIMIT_SHAKE_STEP_TIME], turn >= V2Spec.LIMIT_SHAKE_STEP_TIME - 0.0001)
	if top.has("jolt"):
		var drop: float = float(top["jolt"]) + float(top["jolt_step"]) * extra_steps
		_report("L4: the board drops at most %.1f px at step %d (limit %.0f)" % [drop, TOP_STEP, V2Spec.LIMIT_SHAKE_PX], drop <= V2Spec.LIMIT_SHAKE_PX)
	var beat: Dictionary = motion["reward_beat"]
	var lane_total: float = float(top["delay"]) + float((motion["reward_pop"] as Dictionary)["duration"]) \
		+ float(top["lane_hold"]) + float(top.get("hold_step", 0.0)) * extra_steps \
		+ float(beat["duration"]) + float(beat["hold"]) + float((motion["reward_out"] as Dictionary)["duration"])
	_report("L6: a level 5, step %d reward with a star and a free booster runs %.2f s in the lane (limit %.1f)" % [TOP_STEP, lane_total, V2Spec.LIMIT_LANE_TOTAL], lane_total <= V2Spec.LIMIT_LANE_TOTAL)
	var board_total: float = float(top["delay"]) + float(top["duration"]) + float(top.get("time_step", 0.0)) * extra_steps
	_report("L6: the board part at step %d runs %.2f s (limit %.1f)" % [TOP_STEP, board_total, V2Spec.LIMIT_BOARD_TOTAL], board_total <= V2Spec.LIMIT_BOARD_TOTAL)

	# 4. The skin resource, when it holds the version 2 values.
	var skin: SkinData = SkinCatalog.get_skin(StringName(skin_id))
	if skin == null or skin.id != StringName(skin_id) or not skin.motion.has(&"reward_1"):
		print("  note: the skin resource does not hold the version 2 values yet, so only tools/v2_spec.gd is checked")
		return
	var differences: PackedStringArray = PackedStringArray()
	for name: String in palette:
		if not skin.palette.has(StringName(name)) or not skin.palette[StringName(name)].is_equal_approx(palette[name]):
			differences.append("palette %s" % name)
	for name: String in numbers:
		if not skin.numbers.has(StringName(name)) or absf(skin.numbers[StringName(name)] - float(numbers[name])) > 0.0001:
			differences.append("number %s" % name)
	for name: String in motion:
		if not skin.motion.has(StringName(name)):
			differences.append("motion %s missing" % name)
			continue
		var row: Dictionary = skin.motion[StringName(name)]
		for key: String in (motion[name] as Dictionary):
			if not row.has(key) and not row.has(StringName(key)):
				differences.append("motion %s.%s missing" % [name, key])
				continue
			var value: Variant = row[key] if row.has(key) else row[StringName(key)]
			if absf(float(value) - float((motion[name] as Dictionary)[key])) > 0.0001:
				differences.append("motion %s.%s" % [name, key])
	_report("the skin resource holds exactly the version 2 values%s" % ("" if differences.is_empty() else ", differing: " + ", ".join(differences)), differences.is_empty())


func _report(text: String, ok: bool) -> void:
	_checked += 1
	if not ok:
		_failed += 1
	print("  %s %s" % ["PASS" if ok else "FAIL", text])
