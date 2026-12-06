extends RefCounted
## The interface words the design components show on their own
## (DESIGN_SYSTEM.md 7.10 and the booster names of GDD section 13). Screens
## write their own copy and pass it in (hints, context text).

const NOTICE_ONE: String = "No more {a}s"
const NOTICE_TWO: String = "No more {a}s or {b}s"
const NOTICE_RANGE: String = "No more {a}s to {b}s"
const SUGGESTED: String = "Suggested"
## The 2026-10-13 additions (7.10).
const STARS_EARNED: String = "+{a}"
const FREE: String = "Free"
const FREE_HELD: String = "{a} free"
const STARS: String = "Stars"

## Version 2 (DESIGN_SYSTEM.md 15.11). The words of the reward levels 1 to 5,
## index 0 for level 0 (no word). Plain, uncased: SkinReward.word() returns
## them as written, and every line the player reads is cased with the label
## role's rule (none for Gumdrop, upper for Slate, lower for Nova).
const REWARD_WORDS: PackedStringArray = ["", "Nice", "Great", "Superb", "Amazing", "Incredible"]
const MIX: String = "Mix of {a}"
const STAR_MARK: String = "+1 star"
const STAR_SHORT: String = "+1"
const FREE_MARK: String = "Free booster"
const CHALLENGE_TITLE: String = "Challenge {a} of {b}"
const REACH: String = "Reach {a}"
const SCORE_OF_TARGET: String = "{a} of {b}"
const STOP_CARD_TITLE: String = "Challenge {a}"
const STOP_CARD_MOVES: String = "{a} moves"
const STOP_CARD_MOVE: String = "{a} move"
const BADGE_RANK: String = "High score #{a}"
const NEXT_TAG: String = "Next"
const LOCKED_MESSAGE: String = "Locked. Beat the stops before it first."
## Panel titles and buttons, by key.
const PANEL_TITLES: Dictionary[StringName, String] = {
	&"beaten": "Challenge beaten",
	&"out_of_moves": "Out of moves",
	&"no_moves": "No moves left",
}
const BUTTONS: Dictionary[StringName, String] = {
	&"next": "Next challenge",
	&"retry": "Try again",
	&"restart": "Restart",
	&"map": "Map",
	&"challenges": "Challenges",
	&"high_scores": "High scores",
}
## The moves caption of the challenge HUD: Gumdrop "Moves", the others "Moves left".
const MOVES_CAPTION: Dictionary[StringName, String] = {
	&"gumdrop": "Moves",
	&"slate": "Moves left",
	&"nova": "Moves left",
}
const MONTHS: PackedStringArray = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

const BOOSTER_NAMES: Dictionary[StringName, String] = {
	&"hammer": "Hammer",
	&"swap": "Swap",
	&"shuffle": "Shuffle",
	&"double": "Double",
	&"undo": "Undo",
}


## The clear notice copy for the cleared values (tile exponents, ascending),
## cased with the skin's rule for role. Only the words take the case rule: the
## values keep the tile label format exactly, so 2K never becomes 2k and 64aa
## never becomes 64AA (DESIGN_SYSTEM.md 2.5). The plural "s" after a value is
## never cased, in any skin, so Slate reads "NO MORE 2Ks" (QA21-04). It is
## left out when its label ends in a lowercase letter: "No more 64Qs", but
## "No more 64aa" and "No more 128aa to 512aa" (7.10). "" for no values.
static func clear_notice(skin: SkinData, role: StringName, values: PackedInt64Array) -> String:
	if values.is_empty():
		return ""
	var low: String = NumberFormat.tile_label(values[0])
	var high: String = NumberFormat.tile_label(values[values.size() - 1])
	var template: String = NOTICE_RANGE
	if values.size() == 1:
		template = NOTICE_ONE
	elif values.size() == 2:
		template = NOTICE_TWO
	return _fill(skin, role, template, low, high, true)


## "+n" after the clear notice copy for the stars a move earned, cased like
## the copy (digits keep their form).
static func stars_earned(skin: SkinData, role: StringName, stars: int) -> String:
	return _fill(skin, role, STARS_EARNED, str(stars), "")


## "Free", the booster cost while a free booster is held (D-46), cased with
## role: Slate "FREE", Nova "free".
static func free_cost(skin: SkinData, role: StringName) -> String:
	return skin.cased(role, FREE)


## "{n} free", the free boosters held (D-46), cased with role.
static func free_held(skin: SkinData, role: StringName, count: int) -> String:
	return _fill(skin, role, FREE_HELD, str(count), "")


## "Stars", Slate's star counter caption, cased with role.
static func stars_caption(skin: SkinData, role: StringName) -> String:
	return skin.cased(role, STARS)


## A booster's name, cased with role.
static func booster_name(skin: SkinData, role: StringName, booster_id: StringName) -> String:
	return skin.cased(role, BOOSTER_NAMES.get(booster_id, String(booster_id)))


## Version 2 copy (DESIGN_SYSTEM.md 15.11). Every line is cased with the label
## role's rule; numbers and scores are put in as written, so "220,496,237B"
## keeps its capital B in Nova.

## The word of a reward level (1 to 5), cased. "" for any other level.
static func reward_word(skin: SkinData, level: int) -> String:
	if level < 1 or level >= REWARD_WORDS.size():
		return ""
	return skin.cased(&"label", REWARD_WORDS[level])


## "Great +5": the cased word, a space, "+" and the bonus in the score format.
static func reward_line(skin: SkinData, level: int, bonus: BigNum) -> String:
	return "%s +%s" % [reward_word(skin, level), NumberFormat.score(bonus)]


## "Mix of 3", cased.
static func reward_mix(skin: SkinData, variety: int) -> String:
	return _fill(skin, &"label", MIX, str(variety), "")


## "+1 star", the second beat's star line.
static func star_mark(skin: SkinData) -> String:
	return skin.cased(&"label", STAR_MARK)


## "+1", the star mark while dragging (the star icon stands before it).
static func star_short(skin: SkinData) -> String:
	return skin.cased(&"label", STAR_SHORT)


## "Free booster", the second beat's free booster line.
static func free_mark(skin: SkinData) -> String:
	return skin.cased(&"label", FREE_MARK)


## "Challenge 7 of 30", cased.
static func challenge_title(skin: SkinData, stop: int, count: int) -> String:
	return _fill(skin, &"label", CHALLENGE_TITLE, str(stop), str(count))


## "Reach 150,000", cased, the target in the score format.
static func reach(skin: SkinData, target: BigNum) -> String:
	return _fill(skin, &"label", REACH, NumberFormat.score(target), "")


## "Moves" or "Moves left", cased, the challenge HUD's moves caption.
static func moves_caption(skin: SkinData) -> String:
	return skin.cased(&"label", MOVES_CAPTION.get(skin.id, "Moves"))


## "150,200 of 150,000", the win and loss panels' score line.
static func score_of_target(skin: SkinData, score: BigNum, target: BigNum) -> String:
	return _fill(skin, &"label", SCORE_OF_TARGET, NumberFormat.score(score), NumberFormat.score(target))


## The title of a win or loss panel by key: &"beaten", &"out_of_moves", &"no_moves".
static func panel_title(skin: SkinData, role: StringName, key: StringName) -> String:
	return skin.cased(role, PANEL_TITLES.get(key, ""))


## A challenge button by key (BUTTONS), cased with role.
static func button(skin: SkinData, role: StringName, key: StringName) -> String:
	return skin.cased(role, BUTTONS.get(key, ""))


## The stop card's lines: "Challenge 7", "Reach 1,250", "5 moves" ("1 move").
static func stop_card_title(skin: SkinData, role: StringName, stop: int) -> String:
	return _fill(skin, role, STOP_CARD_TITLE, str(stop), "")


static func stop_card_moves(skin: SkinData, role: StringName, moves: int) -> String:
	return _fill(skin, role, STOP_CARD_MOVE if moves == 1 else STOP_CARD_MOVES, str(moves), "")


## "High score #3", cased.
static func badge_rank(skin: SkinData, rank: int) -> String:
	return _fill(skin, &"label", BADGE_RANK, str(rank), "")


## "Next", the tag on the map's next stop, cased.
static func next_tag(skin: SkinData) -> String:
	return skin.cased(&"label", NEXT_TAG)


## The toast of a locked stop, cased.
static func locked_message(skin: SkinData) -> String:
	return skin.cased(&"label", LOCKED_MESSAGE)


## "5 Dec 2026" from a day (1 to 31), month (1 to 12) and year, cased.
static func date_text(skin: SkinData, day: int, month: int, year: int) -> String:
	var month_name: String = MONTHS[clampi(month, 1, 12) - 1]
	return skin.cased(&"label", "%d %s %d" % [day, month_name, year])


## The template with {a} and {b} replaced by the labels and every other part
## cased. With plurals, the "s" right after a placeholder belongs to the value
## and is never cased: it is a literal lowercase "s", so Slate reads
## "NO MORE 8Qs", not "8QS" (DESIGN_SYSTEM.md 7.10, QA21-04). It is dropped
## when the label ends in a lowercase letter, since "1as" would read as 1as.
static func _fill(skin: SkinData, role: StringName, template: String, a: String, b: String, plurals: bool = false) -> String:
	var out: String = ""
	var rest: String = template
	while not rest.is_empty():
		var start: int = rest.find("{")
		if start < 0:
			out += skin.cased(role, rest)
			break
		var finish: int = rest.find("}", start)
		out += skin.cased(role, rest.substr(0, start))
		var key: String = rest.substr(start + 1, finish - start - 1)
		var value: String = a if key == "a" else b
		out += value
		rest = rest.substr(finish + 1)
		if plurals and rest.begins_with("s"):
			rest = rest.substr(1)
			if not _ends_lowercase(value):
				out += "s"
	return out


## Whether label ends in a lowercase letter (a suffix like aa).
static func _ends_lowercase(label: String) -> bool:
	if label.is_empty():
		return false
	var last: String = label.right(1)
	return last != last.to_upper()
