extends RefCounted
## The version 2 values of docs/DESIGN_SYSTEM.md section 15 (2026-12-05), as data.
##
## Source for the checks (contrast_check.gd, label_check.gd, reward_check.gd)
## until the SkinData resources hold them, and the mirror the tile-board-artist's
## tests compare the resources with. If this file and DESIGN_SYSTEM.md section 15
## disagree, the document wins and this file is a bug.
##
## Owner: senior-graphic-designer. Artists read these values; they do not edit
## this file. Load it with preload, not class_name:
##     const V2Spec: GDScript = preload("res://tools/v2_spec.gd")

const SKIN_IDS: PackedStringArray = ["gumdrop", "slate", "nova"]

## Palette names every skin adds (15.12).
const PALETTE_NAMES: PackedStringArray = ["reward_1", "reward_2", "reward_3", "reward_4", "reward_5", "lit"]

## Number names every skin adds (15.12). Values differ per skin.
const NUMBER_NAMES: PackedStringArray = [
	"reward_lane_anchor", "reward_lane_top", "reward_lane_height", "reward_lane_pad", "reward_lane_left",
	"reward_lane_right", "reward_mark_icon",
	"reward_word_1", "reward_word_2", "reward_word_3", "reward_word_4", "reward_word_5",
	"reward_word_step", "reward_word_cap", "reward_word_min",
	"challenge_hud_height", "next_scale_1", "next_scale_2", "next_scale_3",
	"next_alpha_2", "next_alpha_3", "next_gap", "next_pad",
	"stop_size", "stop_next_scale", "map_pitch", "map_amplitude", "map_phase",
	"map_pad", "map_line", "map_line_lit",
	"list_rank_w", "list_date_w", "win_stamp",
]

## Motion names every skin adds (15.12). Each row also carries the skin's extras.
const MOTION_NAMES: PackedStringArray = [
	"reward_1", "reward_2", "reward_3", "reward_4", "reward_5",
	"reward_cue", "reward_pop", "reward_out", "reward_beat", "reward_cut",
	"next_advance", "map_light", "toast", "win_pop",
]

## The limits of 15.2 (L1 to L7). reward_check.gd holds the tokens to them.
const LIMIT_TINT_ALPHA: float = 0.14       # L2: any layer over the board, peak alpha
const LIMIT_TINT_RISE: float = 0.10        # L2: shortest rise, seconds
const LIMIT_TINT_FALL: float = 0.30        # L2: shortest fall, seconds
const LIMIT_SHAKE_PX: float = 10.0         # L4: largest board offset
const LIMIT_SHAKE_STEP_TIME: float = 0.07  # L4: shortest time between direction changes
const LIMIT_LANE_TOTAL: float = 2.8        # L6: longest a reward may run, seconds, from the lift
const LIMIT_BOARD_TOTAL: float = 1.8       # L6: longest the board part may run, seconds


static func palette(skin_id: String) -> Dictionary:
	match skin_id:
		"gumdrop":
			return {
				"reward_1": Color("#8FFFD0"), # mint
				"reward_2": Color("#5DAFF1"), # sky
				"reward_3": Color("#B681EF"), # lavender
				"reward_4": Color("#FF63B2"), # hot pink (the accent)
				"reward_5": Color("#FFF7FC"), # white hot, the rim of level 5 and its static fallback
				"lit": Color("#8FFFD0"),
			}
		"slate":
			return {
				"reward_1": Color("#F5F2E9"), # paper
				"reward_2": Color("#49F6FB"), # cyan
				"reward_3": Color("#F9CB3D"), # gold
				"reward_4": Color("#F74AD8"), # magenta
				"reward_5": Color("#FA5D36"), # vermilion (the accent)
				"lit": Color("#F5F2E9"),
			}
		"nova":
			return {
				"reward_1": Color("#7ECFFD"), # ice
				"reward_2": Color("#2AF0D5"), # aqua
				"reward_3": Color("#FED33F"), # yellow star
				"reward_4": Color("#FD8DC5"), # rose
				"reward_5": Color("#FAFCFF"), # white hole
				"lit": Color("#FED33F"),
			}
	return {}


static func numbers(skin_id: String) -> Dictionary:
	match skin_id:
		"gumdrop":
			return {
				"reward_lane_anchor": 0.0, "reward_lane_top": 4.0, "reward_lane_height": 88.0, "reward_lane_pad": 28.0,
				"reward_lane_left": 0.0, "reward_lane_right": 0.0, "reward_mark_icon": 40.0,
				"reward_word_1": 48.0, "reward_word_2": 54.0, "reward_word_3": 60.0, "reward_word_4": 66.0, "reward_word_5": 72.0,
				"reward_word_step": 2.0, "reward_word_cap": 80.0, "reward_word_min": 40.0,
				"challenge_hud_height": 380.0,
				"next_scale_1": 0.62, "next_scale_2": 0.46, "next_scale_3": 0.34,
				"next_alpha_2": 0.85, "next_alpha_3": 0.60, "next_gap": 10.0, "next_pad": 12.0,
				"stop_size": 150.0, "stop_next_scale": 1.2, "map_pitch": 236.0, "map_amplitude": 0.30, "map_phase": 0.62,
				"map_pad": 200.0, "map_line": 12.0, "map_line_lit": 22.0,
				"list_rank_w": 80.0, "list_date_w": 256.0, "win_stamp": 200.0,
			}
		"slate":
			return {
				"reward_lane_anchor": 1.0, "reward_lane_top": 0.0, "reward_lane_height": 112.0, "reward_lane_pad": 40.0,
				"reward_lane_left": 224.0, "reward_lane_right": 176.0, "reward_mark_icon": 36.0,
				"reward_word_1": 30.0, "reward_word_2": 32.0, "reward_word_3": 34.0, "reward_word_4": 36.0, "reward_word_5": 38.0,
				"reward_word_step": 1.0, "reward_word_cap": 44.0, "reward_word_min": 22.0,
				"challenge_hud_height": 350.0,
				"next_scale_1": 0.60, "next_scale_2": 0.44, "next_scale_3": 0.32,
				"next_alpha_2": 0.80, "next_alpha_3": 0.55, "next_gap": 8.0, "next_pad": 0.0,
				"stop_size": 136.0, "stop_next_scale": 1.0, "map_pitch": 220.0, "map_amplitude": 0.30, "map_phase": 0.62,
				"map_pad": 200.0, "map_line": 2.0, "map_line_lit": 6.0,
				"list_rank_w": 72.0, "list_date_w": 252.0, "win_stamp": 168.0,
			}
		"nova":
			return {
				"reward_lane_anchor": 0.0, "reward_lane_top": 132.0, "reward_lane_height": 64.0, "reward_lane_pad": 32.0,
				"reward_lane_left": 0.0, "reward_lane_right": 0.0, "reward_mark_icon": 32.0,
				"reward_word_1": 36.0, "reward_word_2": 38.0, "reward_word_3": 40.0, "reward_word_4": 42.0, "reward_word_5": 44.0,
				"reward_word_step": 1.0, "reward_word_cap": 50.0, "reward_word_min": 30.0,
				"challenge_hud_height": 260.0,
				"next_scale_1": 0.60, "next_scale_2": 0.45, "next_scale_3": 0.34,
				"next_alpha_2": 0.75, "next_alpha_3": 0.50, "next_gap": 12.0, "next_pad": 0.0,
				"stop_size": 140.0, "stop_next_scale": 1.25, "map_pitch": 232.0, "map_amplitude": 0.30, "map_phase": 0.62,
				"map_pad": 200.0, "map_line": 3.0, "map_line_lit": 8.0,
				"list_rank_w": 72.0, "list_date_w": 240.0, "win_stamp": 200.0,
			}
	return {}


static func _m(duration: float, trans: int, ease_type: int, extras: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"duration": duration, "trans": trans, "ease": ease_type}
	row.merge(extras)
	return row


static func motion(skin_id: String) -> Dictionary:
	match skin_id:
		"gumdrop":
			return _gumdrop_motion()
		"slate":
			return _slate_motion()
		"nova":
			return _nova_motion()
	return {}


## Gumdrop level rows. duration = the board part's length at step 5 (15.4).
## Extras, all in every row. Before the lift: pre_rope (rope width px), pre_ring
## (chained ring px), pre_shine (1: shine on every chained tile). After the lift:
## delay (s after the lift), dots and dots_step (per step above 5), dot_size
## (share of the tile side), dot_reach and reach_step (tile sides), dot_time
## and time_step, rings, ring_step (rings = rings + floor((step - 5) x ring_step)),
## ring_reach (tile sides), ring_w px, ring_time, ring_gap, wave (peak scale of the
## chain's tiles), wave_stagger, wave_time, glints, tint (peak alpha), tint_in,
## tint_out, shake (px at step 5) and shake_step (px per step above 5), shake_time.
## Overlay: lane_hold (s), hold_step (s per step above 5), lane_peak (pop scale),
## halo (1: a ring round the lane pill).
static func _gumdrop_motion() -> Dictionary:
	var m: Dictionary = {}
	m["reward_1"] = _m(0.50, Tween.TRANS_QUAD, Tween.EASE_OUT, {
		"delay": 0.18, "pre_rope": 34.0, "pre_ring": 7.0, "pre_shine": 0.0,
		"dots": 8.0, "dots_step": 0.0, "dot_size": 0.07, "dot_reach": 0.9, "reach_step": 0.0, "dot_time": 0.50, "time_step": 0.0,
		"rings": 1.0, "ring_step": 0.0, "ring_reach": 1.4, "ring_w": 8.0, "ring_time": 0.40, "ring_gap": 0.08,
		"wave": 1.06, "wave_stagger": 0.020, "wave_time": 0.22, "glints": 0.0,
		"tint": 0.0, "tint_in": 0.10, "tint_out": 0.30, "shake": 0.0, "shake_step": 0.0, "shake_time": 0.28,
		"lane_hold": 0.40, "hold_step": 0.0, "lane_peak": 1.12, "halo": 0.0})
	m["reward_2"] = _m(0.58, Tween.TRANS_QUAD, Tween.EASE_OUT, {
		"delay": 0.18, "pre_rope": 38.0, "pre_ring": 8.0, "pre_shine": 0.0,
		"dots": 12.0, "dots_step": 0.0, "dot_size": 0.07, "dot_reach": 1.2, "reach_step": 0.0, "dot_time": 0.58, "time_step": 0.0,
		"rings": 1.0, "ring_step": 0.0, "ring_reach": 1.7, "ring_w": 8.0, "ring_time": 0.44, "ring_gap": 0.08,
		"wave": 1.08, "wave_stagger": 0.020, "wave_time": 0.22, "glints": 0.0,
		"tint": 0.0, "tint_in": 0.10, "tint_out": 0.30, "shake": 0.0, "shake_step": 0.0, "shake_time": 0.28,
		"lane_hold": 0.46, "hold_step": 0.0, "lane_peak": 1.16, "halo": 0.0})
	m["reward_3"] = _m(0.66, Tween.TRANS_QUAD, Tween.EASE_OUT, {
		"delay": 0.18, "pre_rope": 42.0, "pre_ring": 9.0, "pre_shine": 1.0,
		"dots": 18.0, "dots_step": 0.0, "dot_size": 0.08, "dot_reach": 1.6, "reach_step": 0.0, "dot_time": 0.66, "time_step": 0.0,
		"rings": 2.0, "ring_step": 0.0, "ring_reach": 2.0, "ring_w": 8.0, "ring_time": 0.48, "ring_gap": 0.08,
		"wave": 1.10, "wave_stagger": 0.025, "wave_time": 0.22, "glints": 1.0,
		"tint": 0.0, "tint_in": 0.10, "tint_out": 0.30, "shake": 0.0, "shake_step": 0.0, "shake_time": 0.28,
		"lane_hold": 0.52, "hold_step": 0.0, "lane_peak": 1.20, "halo": 0.0})
	m["reward_4"] = _m(0.76, Tween.TRANS_QUAD, Tween.EASE_OUT, {
		"delay": 0.18, "pre_rope": 46.0, "pre_ring": 10.0, "pre_shine": 1.0,
		"dots": 26.0, "dots_step": 0.0, "dot_size": 0.08, "dot_reach": 2.0, "reach_step": 0.0, "dot_time": 0.76, "time_step": 0.0,
		"rings": 2.0, "ring_step": 0.0, "ring_reach": 2.4, "ring_w": 8.0, "ring_time": 0.52, "ring_gap": 0.08,
		"wave": 1.12, "wave_stagger": 0.025, "wave_time": 0.22, "glints": 2.0,
		"tint": 0.08, "tint_in": 0.10, "tint_out": 0.30, "shake": 0.0, "shake_step": 0.0, "shake_time": 0.28,
		"lane_hold": 0.60, "hold_step": 0.0, "lane_peak": 1.26, "halo": 0.0})
	m["reward_5"] = _m(0.90, Tween.TRANS_QUAD, Tween.EASE_OUT, {
		"delay": 0.18, "pre_rope": 50.0, "pre_ring": 11.0, "pre_shine": 1.0,
		"dots": 36.0, "dots_step": 2.0, "dot_size": 0.09, "dot_reach": 2.4, "reach_step": 0.1, "dot_time": 0.90, "time_step": 0.03,
		"rings": 3.0, "ring_step": 0.4, "ring_reach": 2.8, "ring_w": 8.0, "ring_time": 0.56, "ring_gap": 0.08,
		"wave": 1.14, "wave_stagger": 0.030, "wave_time": 0.22, "glints": 3.0,
		"tint": 0.12, "tint_in": 0.10, "tint_out": 0.30, "shake": 6.0, "shake_step": 0.8, "shake_time": 0.28,
		"lane_hold": 0.70, "hold_step": 0.04, "lane_peak": 1.32, "halo": 1.0})
	# The cue when a level is reached: a bead runs the rope, the last tile pops.
	m["reward_cue"] = _m(0.22, Tween.TRANS_QUAD, Tween.EASE_OUT, {"bead_scale": 1.3, "last_pop": 1.08, "last_time": 0.18})
	m["reward_pop"] = _m(0.30, Tween.TRANS_ELASTIC, Tween.EASE_OUT, {"from_scale": 0.5})
	m["reward_out"] = _m(0.16, Tween.TRANS_QUAD, Tween.EASE_IN, {"rise": 12.0})
	m["reward_beat"] = _m(0.22, Tween.TRANS_BACK, Tween.EASE_OUT, {"hold": 0.34, "from_scale": 0.6})
	m["reward_cut"] = _m(0.08, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
	m["next_advance"] = _m(0.24, Tween.TRANS_BACK, Tween.EASE_OUT, {"stagger": 0.02, "leave": 0.04, "from_scale": 0.8})
	m["map_light"] = _m(0.40, Tween.TRANS_BACK, Tween.EASE_OUT, {"peak_scale": 1.2})
	m["toast"] = _m(0.20, Tween.TRANS_BACK, Tween.EASE_OUT, {"hold": 2.0, "out": 0.30, "from_offset": 24.0})
	m["win_pop"] = _m(0.50, Tween.TRANS_ELASTIC, Tween.EASE_OUT, {
		"from_scale": 0.2, "dots": 24.0, "dot_size": 0.07, "dot_reach": 1.6, "dot_time": 0.70,
		"rings": 2.0, "ring_reach": 1.8, "ring_time": 0.50, "ring_gap": 0.10})
	return m


## Slate level rows. Before the lift: pre_line (chain line width px), pre_node
## (node square px), pre_brackets (0 none, 1 the last tile, 2 every chained
## tile), pre_double (1: a second, outer bracket). After the lift: delay, frames
## (square frames growing from the result tile), frame_step (frames = frames +
## floor((step - 5) x frame_step)), frame_reach (tile sides), frame_time,
## frame_gap, rules (0 none, 1 the result row, 2 row and column), rule_time,
## edge (1: a frame round the board), edge_time, jolt (px the board drops at
## step 5), jolt_step, jolt_time. Overlay: lane_fill (bar height px, 0 none),
## lane_hold, hold_step.
static func _slate_motion() -> Dictionary:
	var m: Dictionary = {}
	m["reward_1"] = _m(0.16, Tween.TRANS_QUART, Tween.EASE_OUT, {
		"delay": 0.12, "pre_line": 10.0, "pre_node": 28.0, "pre_brackets": 0.0, "pre_double": 0.0,
		"frames": 1.0, "frame_step": 0.0, "frame_reach": 0.5, "frame_time": 0.16, "frame_gap": 0.05,
		"rules": 0.0, "rule_time": 0.18, "edge": 0.0, "edge_time": 0.30, "jolt": 0.0, "jolt_step": 0.0, "jolt_time": 0.12,
		"lane_fill": 0.0, "lane_hold": 0.30, "hold_step": 0.0})
	m["reward_2"] = _m(0.20, Tween.TRANS_QUART, Tween.EASE_OUT, {
		"delay": 0.12, "pre_line": 12.0, "pre_node": 32.0, "pre_brackets": 0.0, "pre_double": 0.0,
		"frames": 2.0, "frame_step": 0.0, "frame_reach": 0.7, "frame_time": 0.18, "frame_gap": 0.05,
		"rules": 0.0, "rule_time": 0.18, "edge": 0.0, "edge_time": 0.30, "jolt": 0.0, "jolt_step": 0.0, "jolt_time": 0.12,
		"lane_fill": 56.0, "lane_hold": 0.36, "hold_step": 0.0})
	m["reward_3"] = _m(0.26, Tween.TRANS_QUART, Tween.EASE_OUT, {
		"delay": 0.12, "pre_line": 14.0, "pre_node": 36.0, "pre_brackets": 1.0, "pre_double": 0.0,
		"frames": 2.0, "frame_step": 0.0, "frame_reach": 0.9, "frame_time": 0.20, "frame_gap": 0.05,
		"rules": 1.0, "rule_time": 0.20, "edge": 0.0, "edge_time": 0.30, "jolt": 0.0, "jolt_step": 0.0, "jolt_time": 0.12,
		"lane_fill": 72.0, "lane_hold": 0.42, "hold_step": 0.0})
	m["reward_4"] = _m(0.32, Tween.TRANS_QUART, Tween.EASE_OUT, {
		"delay": 0.12, "pre_line": 16.0, "pre_node": 40.0, "pre_brackets": 2.0, "pre_double": 0.0,
		"frames": 3.0, "frame_step": 0.0, "frame_reach": 1.1, "frame_time": 0.22, "frame_gap": 0.05,
		"rules": 2.0, "rule_time": 0.22, "edge": 0.0, "edge_time": 0.30, "jolt": 4.0, "jolt_step": 0.0, "jolt_time": 0.12,
		"lane_fill": 88.0, "lane_hold": 0.50, "hold_step": 0.0})
	m["reward_5"] = _m(0.40, Tween.TRANS_QUART, Tween.EASE_OUT, {
		"delay": 0.12, "pre_line": 18.0, "pre_node": 44.0, "pre_brackets": 2.0, "pre_double": 1.0,
		"frames": 3.0, "frame_step": 0.4, "frame_reach": 1.4, "frame_time": 0.24, "frame_gap": 0.05,
		"rules": 2.0, "rule_time": 0.26, "edge": 1.0, "edge_time": 0.30, "jolt": 6.0, "jolt_step": 0.8, "jolt_time": 0.12,
		"lane_fill": 112.0, "lane_hold": 0.60, "hold_step": 0.03})
	# The cue: a scan segment runs the chain line from the first node to the last.
	m["reward_cue"] = _m(0.12, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, {"scan_len": 0.25})
	m["reward_pop"] = _m(0.06, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
	m["reward_out"] = _m(0.06, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
	m["reward_beat"] = _m(0.06, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, {"hold": 0.30})
	m["reward_cut"] = _m(0.04, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
	m["next_advance"] = _m(0.14, Tween.TRANS_QUART, Tween.EASE_OUT, {"stagger": 0.0, "leave": 0.0})
	m["map_light"] = _m(0.14, Tween.TRANS_EXPO, Tween.EASE_OUT)
	m["toast"] = _m(0.12, Tween.TRANS_EXPO, Tween.EASE_OUT, {"hold": 2.0, "out": 0.12, "from_offset": 16.0})
	m["win_pop"] = _m(0.20, Tween.TRANS_EXPO, Tween.EASE_OUT, {
		"frames": 3.0, "frame_reach": 1.4, "frame_time": 0.24, "frame_gap": 0.05, "rules": 2.0, "rule_time": 0.26})
	return m


## Nova level rows. Before the lift: pre_glow_w (beam glow width px),
## pre_glow_a (its alpha), pre_motes (motes drifting along the beam),
## pre_chain_glow (glow multiplier of chained orbs), pre_rim (1: the chained rim
## takes the level color). After the lift: delay, rings and ring_step (rings =
## rings + floor((step - 5) x ring_step), at most ring_cap), ring_reach (orb
## diameters), ring_w px, ring_time, ring_gap, sparks and sparks_step, spark_size
## px, spark_reach (orb diameters), spark_time, time_step, bloom (peak glow of the
## result orb), wash (peak alpha of the backdrop wash), wash_in, wash_out,
## breath (peak scale of the board), breath_time. Overlay: lane_hold, hold_step,
## glow (alpha of the glow behind the lane text).
static func _nova_motion() -> Dictionary:
	var m: Dictionary = {}
	m["reward_1"] = _m(0.90, Tween.TRANS_SINE, Tween.EASE_OUT, {
		"delay": 0.24, "pre_glow_w": 56.0, "pre_glow_a": 0.36, "pre_motes": 0.0, "pre_chain_glow": 1.5, "pre_rim": 0.0,
		"rings": 1.0, "ring_step": 0.0, "ring_cap": 7.0, "ring_reach": 2.0, "ring_w": 3.0, "ring_time": 0.90, "ring_gap": 0.10,
		"sparks": 8.0, "sparks_step": 0.0, "spark_size": 5.0, "spark_reach": 1.6, "spark_time": 1.10, "time_step": 0.0,
		"bloom": 1.8, "wash": 0.0, "wash_in": 0.30, "wash_out": 0.50, "breath": 1.0, "breath_time": 0.50,
		"lane_hold": 0.50, "hold_step": 0.0, "glow": 0.35})
	m["reward_2"] = _m(1.00, Tween.TRANS_SINE, Tween.EASE_OUT, {
		"delay": 0.24, "pre_glow_w": 72.0, "pre_glow_a": 0.44, "pre_motes": 3.0, "pre_chain_glow": 1.6, "pre_rim": 0.0,
		"rings": 2.0, "ring_step": 0.0, "ring_cap": 7.0, "ring_reach": 2.6, "ring_w": 3.0, "ring_time": 0.90, "ring_gap": 0.10,
		"sparks": 14.0, "sparks_step": 0.0, "spark_size": 5.0, "spark_reach": 2.0, "spark_time": 1.10, "time_step": 0.0,
		"bloom": 2.0, "wash": 0.0, "wash_in": 0.30, "wash_out": 0.50, "breath": 1.0, "breath_time": 0.50,
		"lane_hold": 0.56, "hold_step": 0.0, "glow": 0.45})
	m["reward_3"] = _m(1.10, Tween.TRANS_SINE, Tween.EASE_OUT, {
		"delay": 0.24, "pre_glow_w": 96.0, "pre_glow_a": 0.55, "pre_motes": 6.0, "pre_chain_glow": 1.8, "pre_rim": 0.0,
		"rings": 3.0, "ring_step": 0.0, "ring_cap": 7.0, "ring_reach": 3.2, "ring_w": 3.0, "ring_time": 0.90, "ring_gap": 0.10,
		"sparks": 22.0, "sparks_step": 0.0, "spark_size": 6.0, "spark_reach": 2.4, "spark_time": 1.10, "time_step": 0.0,
		"bloom": 2.3, "wash": 0.06, "wash_in": 0.30, "wash_out": 0.50, "breath": 1.0, "breath_time": 0.50,
		"lane_hold": 0.64, "hold_step": 0.0, "glow": 0.55})
	m["reward_4"] = _m(1.20, Tween.TRANS_SINE, Tween.EASE_OUT, {
		"delay": 0.24, "pre_glow_w": 120.0, "pre_glow_a": 0.65, "pre_motes": 10.0, "pre_chain_glow": 2.0, "pre_rim": 1.0,
		"rings": 4.0, "ring_step": 0.0, "ring_cap": 7.0, "ring_reach": 3.8, "ring_w": 3.0, "ring_time": 0.90, "ring_gap": 0.10,
		"sparks": 32.0, "sparks_step": 0.0, "spark_size": 6.0, "spark_reach": 2.8, "spark_time": 1.10, "time_step": 0.0,
		"bloom": 2.6, "wash": 0.10, "wash_in": 0.30, "wash_out": 0.50, "breath": 1.008, "breath_time": 0.50,
		"lane_hold": 0.72, "hold_step": 0.0, "glow": 0.70})
	m["reward_5"] = _m(1.30, Tween.TRANS_SINE, Tween.EASE_OUT, {
		"delay": 0.24, "pre_glow_w": 150.0, "pre_glow_a": 0.75, "pre_motes": 16.0, "pre_chain_glow": 2.3, "pre_rim": 1.0,
		"rings": 5.0, "ring_step": 0.4, "ring_cap": 7.0, "ring_reach": 4.4, "ring_w": 3.0, "ring_time": 0.90, "ring_gap": 0.10,
		"sparks": 44.0, "sparks_step": 2.0, "spark_size": 7.0, "spark_reach": 3.2, "spark_time": 1.10, "time_step": 0.02,
		"bloom": 3.0, "wash": 0.14, "wash_in": 0.30, "wash_out": 0.50, "breath": 1.014, "breath_time": 0.50,
		"lane_hold": 0.84, "hold_step": 0.04, "glow": 0.90})
	# The cue: a pulse of light runs the beam from the first orb to the last.
	m["reward_cue"] = _m(0.40, Tween.TRANS_SINE, Tween.EASE_OUT, {"pulse_len": 0.30})
	m["reward_pop"] = _m(0.40, Tween.TRANS_SINE, Tween.EASE_OUT, {"from_offset": 16.0, "from_alpha": 0.0})
	m["reward_out"] = _m(0.30, Tween.TRANS_SINE, Tween.EASE_IN)
	m["reward_beat"] = _m(0.30, Tween.TRANS_SINE, Tween.EASE_OUT, {"hold": 0.40})
	m["reward_cut"] = _m(0.12, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	m["next_advance"] = _m(0.30, Tween.TRANS_SINE, Tween.EASE_IN_OUT, {"stagger": 0.03, "leave": 0.05})
	m["map_light"] = _m(0.60, Tween.TRANS_SINE, Tween.EASE_OUT, {"peak_glow": 1.8})
	m["toast"] = _m(0.30, Tween.TRANS_SINE, Tween.EASE_OUT, {"hold": 2.0, "out": 0.30, "from_offset": 12.0})
	m["win_pop"] = _m(0.80, Tween.TRANS_SINE, Tween.EASE_OUT, {
		"rings": 4.0, "ring_reach": 4.0, "ring_time": 0.90, "ring_gap": 0.12, "sparks": 32.0, "spark_reach": 3.0, "spark_time": 1.10})
	return m


## The new text pairs of 15.12, per skin. fg and bg are palette tokens (the new
## ones come from palette() above) or "tile:<value>" for a tile fill. A pair that
## the skin already lists is repeated here on purpose when a new element uses it
## in a new place: the check then proves that place.
static func pairs(skin_id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var min_ratio: float = 4.5
	match skin_id:
		"gumdrop":
			for n: int in range(1, 6):
				list.append({"name": "Reward lane pill, level %d" % n, "fg": "ink_dark", "bg": "reward_%d" % n, "min": min_ratio})
			for value: int in [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024]:
				list.append({"name": "Reward lane pill, level 5 rainbow, tile %d" % value, "fg": "ink_dark", "bg": "tile:%d" % value, "min": min_ratio})
			list.append({"name": "Map: beaten stop number", "fg": "ink_dark", "bg": "lit", "min": min_ratio})
			list.append({"name": "Challenge HUD: last move number", "fg": "accent", "bg": "surface", "min": min_ratio})
			list.append({"name": "Map: locked stop label on the backdrop", "fg": "disabled_ink", "bg": "bg", "min": min_ratio})
			list.append({"name": "Map: open stop number", "fg": "ink", "bg": "surface_raised", "min": min_ratio})
			list.append({"name": "Map: Next tag and locked message", "fg": "badge_ink", "bg": "badge", "min": min_ratio})
			list.append({"name": "High scores: row text", "fg": "ink", "bg": "surface", "min": min_ratio})
			list.append({"name": "High scores: date and dash", "fg": "ink_muted", "bg": "surface", "min": min_ratio})
			list.append({"name": "High scores: Now playing row", "fg": "ink", "bg": "surface_raised", "min": min_ratio})
			list.append({"name": "High score #n badge", "fg": "ink", "bg": "surface_raised", "min": min_ratio})
		"slate":
			for n: int in range(2, 6):
				list.append({"name": "Reward lane bar, level %d" % n, "fg": "ink_dark", "bg": "reward_%d" % n, "min": min_ratio})
			list.append({"name": "Reward lane, level 1 text", "fg": "reward_1", "bg": "bg", "min": min_ratio})
			list.append({"name": "Map: beaten stop number", "fg": "ink_dark", "bg": "lit", "min": min_ratio})
			list.append({"name": "Challenge HUD: last move number", "fg": "accent", "bg": "bg", "min": min_ratio})
			list.append({"name": "Map: locked stop label", "fg": "disabled_ink", "bg": "bg", "min": min_ratio})
			list.append({"name": "Map: open stop number", "fg": "ink", "bg": "bg", "min": min_ratio})
			list.append({"name": "Map: Next tag and locked message", "fg": "badge_ink", "bg": "badge", "min": min_ratio})
			list.append({"name": "High scores: row text", "fg": "ink", "bg": "bg", "min": min_ratio})
			list.append({"name": "High scores: date and dash", "fg": "ink_muted", "bg": "bg", "min": min_ratio})
			list.append({"name": "High scores: Now playing label", "fg": "accent", "bg": "bg", "min": min_ratio})
			list.append({"name": "High score #n badge", "fg": "ink", "bg": "surface", "min": min_ratio})
		"nova":
			for n: int in range(1, 6):
				list.append({"name": "Reward lane text, level %d" % n, "fg": "reward_%d" % n, "bg": "surface", "min": min_ratio})
			list.append({"name": "Map: beaten stop number", "fg": "ink_dark", "bg": "lit", "min": min_ratio})
			list.append({"name": "Challenge HUD: last move number", "fg": "accent", "bg": "bg_glow", "min": min_ratio})
			list.append({"name": "Map: locked stop label", "fg": "disabled_ink", "bg": "bg_glow", "min": min_ratio})
			list.append({"name": "Map: open stop number", "fg": "ink", "bg": "bg_glow", "min": min_ratio})
			list.append({"name": "Map: Next tag and locked message", "fg": "badge_ink", "bg": "badge", "min": min_ratio})
			list.append({"name": "High scores: row text", "fg": "ink", "bg": "bg_glow", "min": min_ratio})
			list.append({"name": "High scores: date and dash", "fg": "ink_muted", "bg": "bg_glow", "min": min_ratio})
			list.append({"name": "High scores: Now playing label", "fg": "accent", "bg": "bg_glow", "min": min_ratio})
			list.append({"name": "High score #n badge", "fg": "ink", "bg": "surface_raised", "min": min_ratio})
	return list
