class_name PausePanel extends "res://src/ui/dialog_base.gd"
## Pause (DESIGN_SYSTEM.md 7.3 and 15.10, GDD D-56). Two modes:
## - RUN: "Paused", Resume (primary), New game, Home, Info, Settings, and last,
##   space_l below Settings, the quiet Buy me a coffee row.
## - CHALLENGE: Resume (primary), Restart, Map, Info, Settings, the coffee row.
## Opened by the HUD's pause button or Android back during play; back resumes.
## The App cancels the drag and targeting before it opens this panel
## (docs/ARCHITECTURE.md section 11, flow 9). Info and Settings open over it,
## so the run or attempt stays paused. Restart and Map take no confirmation:
## tries are free (GDD 22.2).

signal resume_chosen()
signal new_game_chosen()
signal settings_chosen()
signal info_chosen()
signal home_chosen()
signal restart_chosen()
signal map_chosen()

enum Mode { RUN, CHALLENGE }

const CoffeeButton: GDScript = preload("res://src/ui/coffee_button.gd")

var _coffee: Control = null
var _mode: Mode = Mode.RUN
var _entries: PackedStringArray = PackedStringArray()


func setup(skin: SkinData, mode: Mode = Mode.RUN) -> void:
	_mode = mode
	_frame(skin)
	_entries = PackedStringArray()
	var gap: float = skin.num(&"space_s")
	_content.add_theme_constant_override(&"separation", roundi(gap))
	_content.add_child(UiParts.label(skin, &"TitleLabel", Copy.PAUSED, UiParts.block_alignment(skin)))
	_choice(skin, &"PrimaryButton", Copy.RESUME, resume_chosen)
	if mode == Mode.RUN:
		_choice(skin, &"SecondaryButton", Copy.NEW_GAME, new_game_chosen)
		_choice(skin, &"SecondaryButton", Copy.HOME, home_chosen)
	else:
		_choice(skin, &"SecondaryButton", Copy.RESTART, restart_chosen)
		_choice(skin, &"SecondaryButton", Copy.MAP, map_chosen)
	_choice(skin, &"SecondaryButton", Copy.INFO, info_chosen)
	_choice(skin, &"SecondaryButton", Copy.SETTINGS, settings_chosen)
	# space_l above the coffee button, not the space_s between the buttons:
	# the box adds what the content's separation leaves.
	var coffee_box: MarginContainer = MarginContainer.new()
	coffee_box.name = "CoffeeRow"
	coffee_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coffee_box.add_theme_constant_override(&"margin_top", roundi(skin.num(&"space_l") - gap))
	_content.add_child(coffee_box)
	_coffee = CoffeeButton.new()
	_coffee.call(&"setup", skin)
	_coffee.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coffee_box.add_child(_coffee)
	_entries.append(Copy.COFFEE)


## Rebuilds the panel in a new skin, still open, in the same mode.
func apply_skin(skin: SkinData) -> void:
	setup(skin, _mode)


func mode() -> Mode:
	return _mode


## TH31. The entries in order, as written (before the skin's case rule):
## "Resume", "New game", "Home", "Info", "Settings", "Buy me a coffee" in a
## run; "Resume", "Restart", "Map", "Info", "Settings", "Buy me a coffee" in a
## challenge.
func entries() -> PackedStringArray:
	return _entries


## The Buy me a coffee button. For tests.
func coffee_button() -> Control:
	return _coffee


func _choice(skin: SkinData, variation: StringName, text: String, chosen: Signal) -> Button:
	var made: Button = UiParts.button(skin, variation, text)
	made.name = text.replace(" ", "")
	made.pressed.connect(_emit.bind(chosen))
	_content.add_child(made)
	_entries.append(text)
	return made


func _emit(chosen: Signal) -> void:
	if not _closing:
		chosen.emit()
