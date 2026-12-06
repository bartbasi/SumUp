extends RefCounted
## Shared helpers for the three theme builders. They only save typing; every
## color, size and font comes from the skin passed in.

## Every type variation each skin's Theme defines, with its base type:
## docs/ARCHITECTURE.md section 7 (with the reading screens' HeadingLabel,
## ReadingLabel, SectionPanel, RowButton and RowDetailLabel of
## DESIGN_SYSTEM.md 7.11), then the ones DESIGN_SYSTEM.md adds (IconButton
## for the settings and close icon buttons of 7.2 and 7.7, BadgePanel and
## BadgeLabel for the badges of 7.8, SignalLabel for Slate's accent signal
## label of 7.5 and 7.6, HintLabel for text in a HintPanel).
const VARIATIONS: Dictionary[StringName, StringName] = {
	&"DisplayLabel": &"Label",
	&"TitleLabel": &"Label",
	&"BodyLabel": &"Label",
	&"MutedLabel": &"Label",
	&"CaptionLabel": &"Label",
	&"PrimaryButton": &"Button",
	&"SecondaryButton": &"Button",
	&"ChipButton": &"Button",
	&"CardPanel": &"PanelContainer",
	&"PillPanel": &"PanelContainer",
	&"HintPanel": &"PanelContainer",
	&"Hairline": &"HSeparator",
	&"IconButton": &"Button",
	&"BadgePanel": &"PanelContainer",
	&"BadgeLabel": &"Label",
	&"SignalLabel": &"Label",
	&"HintLabel": &"Label",
	&"HeadingLabel": &"Label",
	&"ReadingLabel": &"Label",
	&"SectionPanel": &"PanelContainer",
	&"RowButton": &"Button",
	&"RowDetailLabel": &"Label",
	# Version 2 (DESIGN_SYSTEM.md 15.12).
	&"ChallengeHud": &"PanelContainer",
	&"RewardLane": &"PanelContainer",
	&"StopCard": &"PanelContainer",
	&"MapStop": &"PanelContainer",
	&"HighScoreRow": &"PanelContainer",
	&"HighScoreRowNow": &"PanelContainer",
	&"PanelBadge": &"PanelContainer",
	&"MapProgress": &"ProgressBar",
}

## The scroll indicator's shortest length in px (DESIGN_SYSTEM.md 7.9).
const SCROLL_BAR_MIN: float = 96.0

## The style names every button type defines. Hover matches normal and
## hover_pressed matches pressed: this is a touch game.
const BUTTON_STYLES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]

## Corner smoothness for every rounded box (DESIGN_SYSTEM.md 1.5).
const CORNER_DETAIL: int = 12


## A new Theme with the default font, every variation registered on its base
## type, and plain Label, PanelContainer and HSeparator defaults.
static func new_theme(skin: SkinData) -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = skin.font(&"body")
	theme.default_font_size = skin.font_size(&"body")
	for type_name: StringName in VARIATIONS:
		theme.add_type(type_name)
		theme.set_type_variation(type_name, VARIATIONS[type_name])
	label_type(theme, &"Label", skin, &"body", skin.color(&"ink"))
	theme.set_stylebox(&"panel", &"PanelContainer", StyleBoxEmpty.new())
	return theme


## A flat, antialiased box.
static func box(fill: Color, radius: float) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = fill
	made.set_corner_radius_all(roundi(radius))
	made.corner_detail = CORNER_DETAIL
	made.anti_aliasing = true
	return made


## An outline only box.
static func outline(color: Color, width: float, radius: float) -> StyleBoxFlat:
	var made: StyleBoxFlat = box(Color(color, 0.0), radius)
	made.draw_center = false
	made.border_color = color
	made.set_border_width_all(roundi(width))
	return made


## An outline width wide, gap outside the box it surrounds. inset moves it in
## when the drawn shape is smaller than the control (IconButton).
static func focus_ring(color: Color, width: float, radius: float, gap: float, inset: Vector4 = Vector4.ZERO) -> StyleBoxFlat:
	var made: StyleBoxFlat = outline(color, width, radius + gap + width)
	made.expand_margin_left = gap + width - inset.x
	made.expand_margin_top = gap + width - inset.y
	made.expand_margin_right = gap + width - inset.z
	made.expand_margin_bottom = gap + width - inset.w
	return made


## Sets all four content margins.
static func pad(target: StyleBox, left: float, top: float, right: float, bottom: float) -> void:
	target.content_margin_left = left
	target.content_margin_top = top
	target.content_margin_right = right
	target.content_margin_bottom = bottom


## A Label type in a role's font and size, in color.
static func label_type(theme: Theme, type_name: StringName, skin: SkinData, role: StringName, color: Color) -> void:
	theme.set_font(&"font", type_name, skin.font(role))
	theme.set_font_size(&"font_size", type_name, skin.font_size(role))
	theme.set_color(&"font_color", type_name, color)


## A Button type: its styles (keyed by BUTTON_STYLES), the body font, and the
## text colors for normal, pressed and disabled.
static func button_type(theme: Theme, type_name: StringName, styles: Dictionary[StringName, StyleBox], skin: SkinData, ink: Color, pressed_ink: Color, disabled_ink: Color) -> void:
	for style_name: StringName in BUTTON_STYLES:
		theme.set_stylebox(style_name, type_name, styles[style_name])
	theme.set_font(&"font", type_name, skin.font(&"body"))
	theme.set_font_size(&"font_size", type_name, skin.font_size(&"body"))
	theme.set_color(&"font_color", type_name, ink)
	theme.set_color(&"font_hover_color", type_name, ink)
	theme.set_color(&"font_focus_color", type_name, ink)
	theme.set_color(&"font_pressed_color", type_name, pressed_ink)
	theme.set_color(&"font_hover_pressed_color", type_name, pressed_ink)
	theme.set_color(&"font_disabled_color", type_name, disabled_ink)


## The style dictionary button_type wants, from the four distinct looks.
static func styles(normal: StyleBox, pressed: StyleBox, disabled: StyleBox, focus: StyleBox) -> Dictionary[StringName, StyleBox]:
	return {
		&"normal": normal,
		&"hover": normal,
		&"pressed": pressed,
		&"hover_pressed": pressed,
		&"disabled": disabled,
		&"focus": focus,
	}


## A divider: a line thick px tall in color, drawn by an HSeparator type.
## A separator draws its style at the style's minimum height, so the content
## margins set the line's thickness.
static func divider(theme: Theme, type_name: StringName, color: Color, thick: float, rounded: bool) -> void:
	var line: StyleBoxFlat = box(color, thick * 0.5 if rounded else 0.0)
	pad(line, 0.0, thick * 0.5, 0.0, thick * 0.5)
	theme.set_stylebox(&"separator", type_name, line)
	theme.set_constant(&"separation", type_name, roundi(thick))


## Height in px of one line of text in a type role.
static func line_height(skin: SkinData, role: StringName) -> float:
	return skin.font(role).get_height(skin.font_size(role))


## The reading screens' pieces (DESIGN_SYSTEM.md 7.11) in one skin's look:
## - HeadingLabel: the heading role in ink;
## - ReadingLabel: the reading role in ink_muted, its lines
##   reading_line_spacing apart;
## - SectionPanel: section, the skin's section box;
## - RowButton: a row that opens a screen, flat, text in the body role ink;
##   pressed, row_pressed fills behind its content, reaching space_s past it
##   on both sides; focus is the skin's focus look, focus;
## - RowDetailLabel: the row's detail line, the label role in ink_muted;
## - ScrollContainer: no panel and no gap before the bar;
## - VScrollBar: board_margin wide with no track and no arrows; the grabber
##   draws scroll_bar wide in its middle, in line (ink_muted while dragged),
##   with grabber_radius corners, and is never shorter than SCROLL_BAR_MIN.
## Text pairs: ink and ink_muted on the page and on the section box, ink on
## row_pressed's fill.
static func reading_types(theme: Theme, skin: SkinData, section: StyleBox, row_pressed: StyleBoxFlat, focus: StyleBox, grabber_radius: float) -> void:
	var ink: Color = skin.color(&"ink")
	var muted: Color = skin.color(&"ink_muted")
	label_type(theme, &"HeadingLabel", skin, &"heading", ink)
	label_type(theme, &"ReadingLabel", skin, &"reading", muted)
	theme.set_constant(&"line_spacing", &"ReadingLabel", roundi(skin.num(&"reading_line_spacing")))
	label_type(theme, &"RowDetailLabel", skin, &"label", muted)
	theme.set_stylebox(&"panel", &"SectionPanel", section)

	var reach: float = skin.num(&"space_s")
	row_pressed.expand_margin_left = reach
	row_pressed.expand_margin_right = reach
	var flat: StyleBoxEmpty = StyleBoxEmpty.new()
	for style: StyleBox in [flat, row_pressed]:
		pad(style, 0.0, 0.0, 0.0, 0.0)
	button_type(theme, &"RowButton", styles(flat, row_pressed, flat, focus), skin, ink, ink, skin.color(&"disabled_ink"))

	theme.set_stylebox(&"panel", &"ScrollContainer", StyleBoxEmpty.new())
	theme.set_stylebox(&"focus", &"ScrollContainer", StyleBoxEmpty.new())
	theme.set_constant(&"scrollbar_v_separation", &"ScrollContainer", 0)
	var margin: float = skin.num(&"board_margin")
	var bar: float = skin.num(&"scroll_bar")
	var track: StyleBoxEmpty = StyleBoxEmpty.new()
	pad(track, margin * 0.5, 0.0, margin * 0.5, 0.0)
	theme.set_stylebox(&"scroll", &"VScrollBar", track)
	theme.set_stylebox(&"scroll_focus", &"VScrollBar", track)
	var grabbers: Dictionary[StringName, Color] = {&"grabber": skin.color(&"line"), &"grabber_highlight": skin.color(&"line"), &"grabber_pressed": muted}
	for item: StringName in grabbers:
		var grab: StyleBoxFlat = box(grabbers[item], grabber_radius)
		# Drawn scroll_bar wide in the middle of the board_margin wide bar.
		grab.expand_margin_left = -(margin - bar) * 0.5
		grab.expand_margin_right = -(margin - bar) * 0.5
		pad(grab, 0.0, SCROLL_BAR_MIN * 0.5, 0.0, SCROLL_BAR_MIN * 0.5)
		theme.set_stylebox(item, &"VScrollBar", grab)
	# No arrows: empty textures made in code.
	for icon: StringName in [&"increment", &"increment_highlight", &"increment_pressed", &"decrement", &"decrement_highlight", &"decrement_pressed"]:
		theme.set_icon(icon, &"VScrollBar", ImageTexture.new())


## The version 2 panel types (DESIGN_SYSTEM.md 15.12), each given the skin's
## own box: the challenge HUD's chrome, the reward lane, the stop card, a map
## stop's chip, a list row, the "now playing" row and the badge. Their text is
## the existing label types, so every pair is one already listed.
static func v2_types(theme: Theme, hud: StyleBox, lane: StyleBox, card: StyleBox, stop: StyleBox, row: StyleBox, row_now: StyleBox, badge: StyleBox) -> void:
	theme.set_stylebox(&"panel", &"ChallengeHud", hud)
	theme.set_stylebox(&"panel", &"RewardLane", lane)
	theme.set_stylebox(&"panel", &"StopCard", card)
	theme.set_stylebox(&"panel", &"MapStop", stop)
	theme.set_stylebox(&"panel", &"HighScoreRow", row)
	theme.set_stylebox(&"panel", &"HighScoreRowNow", row_now)
	theme.set_stylebox(&"panel", &"PanelBadge", badge)


## MapProgress (DESIGN_SYSTEM.md 15.17): the map header's progress bar. A
## ProgressBar variation: the track is line, the fill is lit, both with the
## corner radius of the skin. The screen sets show_percentage false and a
## custom_minimum_size height of space_xs.
static func map_progress(theme: Theme, skin: SkinData, radius: float) -> void:
	theme.set_stylebox(&"background", &"MapProgress", box(skin.color(&"line"), radius))
	theme.set_stylebox(&"fill", &"MapProgress", box(skin.color(&"lit"), radius))
