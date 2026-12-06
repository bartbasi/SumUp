class_name ChallengeEndPanel extends "res://src/ui/dialog_base.gd"
## The end of a challenge attempt (GDD 22.2, DESIGN_SYSTEM.md 15.7), a panel
## over the scrim with the final board dimmed behind it:
## - Won: "Challenge beaten", the skin's stamp (played once when the panel
##   opens), "Challenge 7 of 30", the score line "150,200 of 150,000", then
##   Next challenge (primary, left out when there is no next stop) and Map.
## - Lost, "Out of moves" or "No moves left": the same, with Try again
##   (primary) and Map.
## It changes nothing. Android back on it goes to the map (the App handles it).
## No coffee button is here (GDD 15.5).

signal next_chosen()
signal retry_chosen()
signal map_chosen()

const UiCopy: GDScript = preload("res://src/design/shared/ui_copy.gd")

var _status: ChallengeState.Status = ChallengeState.Status.PLAYING
var _stop: int = 0
var _count: int = 0
var _score: BigNum = null
var _target: BigNum = null
var _has_next: bool = false
var _all_beaten: bool = false
var _shown: bool = false
var _title_label: Label = null
var _score_label: Label = null
var _stamp: SkinWinStamp = null
var _entries: PackedStringArray = PackedStringArray()


func setup(skin: SkinData) -> void:
	_frame(skin)
	if _shown:
		_fill(skin)


## status is WON or one of the two losses. count is how many stops there are,
## for the "Challenge 7 of 30" line (0 leaves the line out). all_beaten is true
## when every stop is now beaten; with a win and no next stop the line then
## reads "All 30 beaten" in the lit color (15.18). A win on the last stop with
## earlier stops still open keeps "Challenge 30 of 30".
func show_result(status: ChallengeState.Status, stop: int, score: BigNum, target: BigNum, has_next: bool, count: int = 0, all_beaten: bool = false) -> void:
	_all_beaten = all_beaten
	_status = status
	_stop = stop
	_count = count
	_score = score
	_target = target
	_has_next = has_next
	_shown = true
	if _skin != null:
		_frame(_skin)
		_fill(_skin)


func apply_skin(skin: SkinData) -> void:
	setup(skin)


## Plays the panel in and, for a win, the stamp once.
func play_in() -> void:
	super.play_in()
	if _stamp != null and is_inside_tree():
		_stamp.play()


## The title as shown ("Challenge beaten", cased by the skin).
func title_text() -> String:
	return _title_label.text if _title_label != null else ""


## The score line as shown ("150,200 of 150,000").
func score_text() -> String:
	return _score_label.text if _score_label != null else ""


## The buttons in order, as written before the skin's case rule: "Next challenge" or
## "Try again", then "Map".
func entries() -> PackedStringArray:
	return _entries


func stamp() -> SkinWinStamp:
	return _stamp


func status() -> ChallengeState.Status:
	return _status


func stop() -> int:
	return _stop


func _fill(skin: SkinData) -> void:
	var align: HorizontalAlignment = UiParts.block_alignment(skin)
	_entries = PackedStringArray()
	var won: bool = _status == ChallengeState.Status.WON
	var key: StringName = &"beaten"
	if _status == ChallengeState.Status.LOST_OUT_OF_MOVES:
		key = &"out_of_moves"
	elif _status == ChallengeState.Status.LOST_NO_MOVES:
		key = &"no_moves"
	_title_label = UiParts.label(skin, &"TitleLabel", "", align)
	_title_label.name = "Title"
	_title_label.text = UiCopy.panel_title(skin, &"title", key)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(_title_label)
	_stamp = null
	if won:
		# Slate's stamp sits at the text's left edge, the others stay centered
		# (15.17, M4). The holder never clips: the burst reaches past the stamp.
		var holder: HBoxContainer = HBoxContainer.new()
		holder.alignment = BoxContainer.ALIGNMENT_BEGIN if UiParts.ruled(skin) else BoxContainer.ALIGNMENT_CENTER
		holder.clip_contents = false
		holder.name = "StampHolder"
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content.add_child(holder)
		_stamp = UiKit.make_win_stamp(skin)
		_stamp.name = "Stamp"
		_stamp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		holder.add_child(_stamp)
		_stamp.setup(skin)
		holder.custom_minimum_size = Vector2(0.0, skin.num(&"win_stamp"))
		_stamp.custom_minimum_size = Vector2(skin.num(&"win_stamp"), skin.num(&"win_stamp"))
	if _count > 0:
		var which: Label = UiParts.label(skin, &"CaptionLabel", "", align)
		which.name = "Which"
		if won and not _has_next and _all_beaten:
			which.text = skin.cased(&"label", Copy.ALL_BEATEN % _count)
			which.add_theme_color_override(&"font_color", skin.color(&"lit"))
		else:
			which.text = UiCopy.challenge_title(skin, _stop, _count)
		_content.add_child(which)
	_score_label = UiParts.label(skin, &"BodyLabel", "", align)
	_score_label.name = "Score"
	_score_label.text = UiCopy.score_of_target(skin, _score, _target)
	_score_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(_score_label)

	var buttons: VBoxContainer = UiParts.vbox(skin.num(&"space_s"))
	buttons.name = "Buttons"
	_content.add_child(buttons)
	if won:
		if _has_next:
			buttons.add_child(_choice(skin, &"PrimaryButton", &"next", "Next", next_chosen))
	else:
		buttons.add_child(_choice(skin, &"PrimaryButton", &"retry", "Retry", retry_chosen))
	buttons.add_child(_choice(skin, &"SecondaryButton", &"map", "Map", map_chosen))
	_layout()


func _choice(skin: SkinData, variation: StringName, key: StringName, node_name: String, chosen: Signal) -> Button:
	var made: Button = UiParts.button(skin, variation, "")
	made.name = node_name
	made.text = UiCopy.button(skin, &"body", key)
	made.pressed.connect(_emit.bind(chosen))
	_entries.append(String(UiCopy.BUTTONS.get(key, "")))
	return made


func _emit(chosen: Signal) -> void:
	if not _closing:
		chosen.emit()
