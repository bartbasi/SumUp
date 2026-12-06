extends "res://src/design/shared/reward_base.gd"
## Nova's reward lane (DESIGN_SYSTEM.md 15.4): a surface pill in the status
## line band, reward_lane_top under the HUD's top and reward_lane_height tall,
## as wide as its text needs (reward_lane_pad each side) and never wider than
## the content column, centered. The text is the level color on surface, in
## the body role, with a soft glow in that color behind the pill (the level
## row's glow alpha). On the challenge screen the same pill sits centered in
## the band.

const ThemeKit: GDScript = preload("res://src/design/shared/theme_kit.gd")
const NovaIcon: GDScript = preload("res://src/design/nova/nova_icon.gd")
const Glow: GDScript = preload("res://src/design/shared/glow.gd")

var _pill: StyleBoxFlat = null


func _on_setup() -> void:
	_pill = ThemeKit.box(Color.WHITE, _skin.num(&"reward_lane_height") * 0.5)


func _word_role() -> StringName:
	return &"body"


func _star_def() -> Dictionary:
	return NovaIcon.STAR


func _compact(_second_beat: bool) -> bool:
	return true


func _lane_base(_lifted: bool) -> Rect2:
	var hud: Rect2 = _hud_local()
	var margin: float = _skin.num(&"board_margin")
	var height: float = _skin.num(&"reward_lane_height")
	var top: float = hud.position.y + _skin.num(&"reward_lane_top")
	if _band:
		top = hud.position.y + (hud.size.y - height) * 0.5
	return Rect2(hud.position.x + margin, top, hud.size.x - margin * 2.0, height)


func _ink(level_now: int) -> Color:
	return _skin.color(LEVEL_COLORS[level_now - 1])


func _paint_lane(lane: Rect2, _bar_rect: Rect2, alpha: float) -> void:
	var level: int = _shown_level()
	var tone: Color = _skin.color(LEVEL_COLORS[level - 1])
	var glow: float = float(_skin.motion_spec(LEVEL_MOTIONS[level - 1]).get("glow", 0.0))
	var reach: float = lane.size.y * 0.5
	draw_texture_rect(Glow.texture(), lane.grow(reach), false, Color(tone, glow * alpha))
	_pill.bg_color = Color(_skin.color(&"surface"), alpha)
	draw_style_box(_pill, lane)
