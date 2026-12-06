class_name SaveCodec extends RefCounted
## Turns the run and the profile into JSON shaped data and back
## (docs/ARCHITECTURE.md sections 10 and 17, GDD 15.1). Pure: no files.
## SaveService does the reading and writing.
##
## Godot's JSON parser returns every number as a float, which cannot hold a
## large integer exactly. So tiles are stored as exponents (2 is 1, 1024 is
## 10, 2^56 is 56) and scores and points as strings of decimal digits. Since
## 2026-10-21 neither has a 64 bit limit: exponents go up to max_exponent and
## digit strings up to the length of 2^max_score_bits, with the value below
## 2^max_score_bits (GDD D-37). The format itself did not change, so every
## earlier save loads unchanged and writes back byte for byte the same.
##
## Loading trusts nothing. The input is only ever plain JSON values
## (Dictionary, Array, String, float, bool, null), and nothing here turns data
## into objects or code. Every field is checked for type, exact keys and range.
## Numbers may arrive as float (from the JSON parser) or int (from code); both
## must be whole and in range. A digit string is refused by its length before
## any of it is converted, so a huge one costs nothing.
##
## Run files are written as format 3 (version 2, D-57). A format 2 run file
## (before version 2) has exactly the format 2 keys and a format 1 run file
## (before D-46) exactly the format 1 keys; each still loads. Format 1 loads
## with free_used 0 and best_at_start null (unknown); formats 1 and 2 load with
## no chain stars, no chain free boosters, a peak score equal to the score and
## no grants on the snapshot. Anything else is invalid.
##
## Profiles are written as format 2: settings and records as before, plus the
## high score list and the beaten challenges, each its own part (D-57). A format
## 1 profile still loads, with a list seeded from Best Score and nothing beaten.
##
## A state whose best_at_start is null is never written. run_to_data encodes
## it as JSON null, which data_to_run refuses, so SaveService refuses the save
## and the last good file stays. In play this never happens: GameSession sets
## best_at_start when a run starts, and on resume turns null into the loaded
## Best Score (ARCHITECTURE.md section 5), so the next save writes that value.

const RUN_FORMAT: int = 3              # D-57 added chain stars, chain free boosters, peak score and the snapshot grants; formats 1 and 2 still load
const PROFILE_FORMAT: int = 2          # D-57 added the high score list and the beaten challenges; format 1 still loads

const _RUN_FORMAT_1: int = 1
const _RUN_FORMAT_2: int = 2
const _PROFILE_FORMAT_1: int = 1
const _RUN_KEYS: Array[String] = ["format", "columns", "rows", "cells", "score", "run_highest", "free_used", "best_at_start", "chain_stars", "chain_free", "peak_score", "snapshot"]
const _RUN_KEYS_FORMAT_2: Array[String] = ["format", "columns", "rows", "cells", "score", "run_highest", "free_used", "best_at_start", "snapshot"]
const _RUN_KEYS_FORMAT_1: Array[String] = ["format", "columns", "rows", "cells", "score", "run_highest", "snapshot"]
const _SNAPSHOT_KEYS: Array[String] = ["cells", "points", "star", "free"]
const _SNAPSHOT_KEYS_OLD: Array[String] = ["cells", "points"]
const _PROFILE_KEYS: Array[String] = ["format", "settings", "records", "high_scores", "challenges"]
const _PROFILE_KEYS_FORMAT_1: Array[String] = ["format", "settings", "records"]
const _ROW_KEYS: Array[String] = ["score", "tile", "date"]
const _SETTINGS_KEYS: Array[String] = ["sound_on", "skin"]
const _RECORDS_KEYS: Array[String] = ["best_score", "best_tile"]

const _MIN_SNAPSHOT_POINTS: int = 4        # the smallest chain, 2 + 2 (GDD 15.1)
const _MIN_STAR_POINTS: int = 19           # D-57: the smallest 8 tile chain, eight 2s, sum 16, bonus 3
const _MIN_FREE_POINTS: int = 39           # D-57: the smallest 16 tile chain, sixteen 2s, sum 32, bonus 7
const _SKIN_ID_MAX_LENGTH: int = 32
const _CHAR_A: int = 97
const _CHAR_Z: int = 122
const _CHAR_UNDERSCORE: int = 95
const _LOG10_2: float = 0.30102999566398120

## _max_digits worked out per max_score_bits, so it is computed once.
static var _digits_for_bits: Dictionary[int, int] = {}


## The run in the save format, always format 3. A state that breaks a rule (an
## empty cell, a negative score, free_used above what was earned,
## best_at_start null, a peak score null) still encodes, but data_to_run refuses the result, and
## SaveService checks that before it writes.
@warning_ignore("integer_division")
static func run_to_data(state: RunState) -> Dictionary:
	if state == null:
		return {}
	var rows: int = 0
	if state.columns > 0:
		rows = state.cells.size() / state.columns
	var snapshot: Variant = null
	if state.has_snapshot():
		snapshot = {
			"cells": _list_of(state.snapshot_cells),
			"points": _text_of(state.snapshot_points),
			"star": state.snapshot_star,
			"free": state.snapshot_free,
		}
	return {
		"format": RUN_FORMAT,
		"columns": state.columns,
		"rows": rows,
		"cells": _list_of(state.cells),
		"score": _text_of(state.score),
		"run_highest": state.run_highest,
		"free_used": state.free_used,
		"best_at_start": _text_of(state.best_at_start),
		"chain_stars": state.chain_stars,
		"chain_free": state.chain_free,
		"peak_score": _text_of(state.peak_score),
		"snapshot": snapshot,
	}


## TH18. The run in data, or null when anything about it is invalid. Follows
## GDD 15.1 and D-57 exactly: format 3, 2 or 1 with exactly the keys of that
## format; the board size of config; every exponent from 1 to
## config.max_exponent; a score of 0 or more and below 2^max_score_bits; a run
## highest tile at least the highest exponent on the board and on the snapshot
## board; a snapshot that is null or a full board plus points of 4 or more
## (and below the ceiling). Formats 2 and 3 also need free_used and
## best_at_start, a digit string under the same ceiling (not checked against
## the records). Format 3 also needs chain_stars (0 to config.chain_stars_max),
## chain_free (0 to chain_stars), peak_score (a digit string, at least the
## score, under the ceiling) and, inside a snapshot, star and free (0 or 1; a
## free grant needs a star grant; a star grant needs chain_stars of 1 or more
## and points of 19 or more; a free grant needs chain_free of 1 or more and
## points of 39 or more). free_used is a whole number from 0 up to
## CoreRules.free_earned_total of the loaded state. Format 1 loads with
## free_used 0 and best_at_start null; formats 1 and 2 with no chain counts, a
## peak score equal to the score and no grants.
static func data_to_run(data: Variant, config: GameConfig) -> RunState:
	if config == null or config.columns < 1 or config.rows < 1 or config.max_exponent < 1 or config.max_score_bits < 1:
		return null
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var run: Dictionary = data
	if not run.has("format"):
		return null
	var format: int = _read_whole(run["format"], _RUN_FORMAT_1, RUN_FORMAT)
	if format == RUN_FORMAT:
		if not _has_exact_keys(run, _RUN_KEYS):
			return null
	elif format == _RUN_FORMAT_2:
		if not _has_exact_keys(run, _RUN_KEYS_FORMAT_2):
			return null
	elif format == _RUN_FORMAT_1:
		if not _has_exact_keys(run, _RUN_KEYS_FORMAT_1):
			return null
	else:
		return null
	if _read_whole(run["columns"], config.columns, config.columns) < 0:
		return null
	if _read_whole(run["rows"], config.rows, config.rows) < 0:
		return null
	var cells: PackedInt64Array = _read_board(run["cells"], config.cell_count(), config.max_exponent)
	if cells.is_empty():
		return null
	var score: BigNum = _read_number(run["score"], config.max_score_bits)
	if score == null:
		return null
	var run_highest: int = _read_whole(run["run_highest"], 1, config.max_exponent)
	if run_highest < 0:
		return null
	var chain_stars: int = 0
	var chain_free: int = 0
	var peak_score: BigNum = score
	if format == RUN_FORMAT:
		chain_stars = _read_whole(run["chain_stars"], 0, config.chain_stars_max)
		if chain_stars < 0:
			return null
		chain_free = _read_whole(run["chain_free"], 0, chain_stars)
		if chain_free < 0:
			return null
		peak_score = _read_number(run["peak_score"], config.max_score_bits)
		if peak_score == null or peak_score.compare(score) < 0:
			return null
	var snapshot_cells: PackedInt64Array = PackedInt64Array()
	var snapshot_points: BigNum = null
	var snapshot_star: int = 0
	var snapshot_free: int = 0
	var snapshot_data: Variant = run["snapshot"]
	if typeof(snapshot_data) != TYPE_NIL:
		if typeof(snapshot_data) != TYPE_DICTIONARY:
			return null
		var snapshot: Dictionary = snapshot_data
		if not _has_exact_keys(snapshot, _SNAPSHOT_KEYS if format == RUN_FORMAT else _SNAPSHOT_KEYS_OLD):
			return null
		snapshot_cells = _read_board(snapshot["cells"], config.cell_count(), config.max_exponent)
		if snapshot_cells.is_empty():
			return null
		snapshot_points = _read_number(snapshot["points"], config.max_score_bits)
		if snapshot_points == null or snapshot_points.compare(BigNum.from_int(_MIN_SNAPSHOT_POINTS)) < 0:
			return null
		if format == RUN_FORMAT:
			snapshot_star = _read_whole(snapshot["star"], 0, 1)
			snapshot_free = _read_whole(snapshot["free"], 0, 1)
			if snapshot_star < 0 or snapshot_free < 0:
				return null
			if snapshot_free == 1 and snapshot_star == 0:
				return null
			if snapshot_star == 1 and (chain_stars < 1 or snapshot_points.compare(BigNum.from_int(_MIN_STAR_POINTS)) < 0):
				return null
			if snapshot_free == 1 and (chain_free < 1 or snapshot_points.compare(BigNum.from_int(_MIN_FREE_POINTS)) < 0):
				return null
	if run_highest < CoreRules.highest(cells) or run_highest < CoreRules.highest(snapshot_cells):
		return null
	var free_used: int = 0
	var best_at_start: BigNum = null
	if format >= _RUN_FORMAT_2:
		var earned: RunState = RunState.create(cells, score, snapshot_cells, snapshot_points, run_highest, config.columns, 0, null, chain_stars, chain_free)
		free_used = _read_whole(run["free_used"], 0, CoreRules.free_earned_total(earned, config))
		if free_used < 0:
			return null
		best_at_start = _read_number(run["best_at_start"], config.max_score_bits)
		if best_at_start == null:
			return null
	return RunState.create(cells, score, snapshot_cells, snapshot_points, run_highest, config.columns, free_used, best_at_start, chain_stars, chain_free, peak_score, snapshot_star, snapshot_free)


## The profile in the save format, always format 2. best_tile is 0 for no
## tile yet, else an exponent. A null list or progress writes an empty one.
## A row date that is not a real date is written as "", so the file stays plain
## ASCII; such a row never loads back anyway (the list fails its check).
static func profile_to_data(settings: Settings, records: Records, high_scores: HighScores, progress: ChallengeProgress, stop_count: int = -1) -> Dictionary:
	var source_settings: Settings = settings if settings != null else Settings.new()
	var source_records: Records = records if records != null else Records.new()
	var limits: GameConfig = GameConfig.new()
	var rows: Array = []
	if high_scores != null:
		for row: HighScoreRow in _writable_rows(high_scores, source_records, limits):
			rows.append({
				"score": _text_of(row.score),
				"tile": row.tile,
				"date": row.date,
			})
	var beaten: Array = []
	if progress != null:
		var count: int = stop_count if stop_count >= 0 else ChallengeCatalog.count()
		var stops: PackedInt32Array = progress.beaten()
		# A beaten list the loader would refuse is never written (SEC-07).
		if ChallengeProgress.is_reachable(stops, count, limits):
			for stop: int in stops:
				beaten.append(stop)
	return {
		"format": PROFILE_FORMAT,
		"settings": {
			"sound_on": source_settings.sound_on,
			"skin": String(source_settings.skin_id),
		},
		"records": {
			"best_score": _text_of(source_records.best_score),
			"best_tile": source_records.best_tile,
		},
		"high_scores": rows,
		"challenges": beaten,
	}


## The rows of the list that the loader would accept next to records (SEC-07,
## HighScores.is_valid). A tile above Best Tile is clamped to it, which loses
## nothing true because Best Tile is only ever raised from real boards. A row
## that still fails (no real date beside a tile, a score of 0 or above Best
## Score, a second seeded row) is left out. The result is sorted, highest
## first, and cut to high_score_rows. Live rows are never written.
static func _writable_rows(high_scores: HighScores, records: Records, limits: GameConfig) -> Array[HighScoreRow]:
	var kept: Array[HighScoreRow] = []
	var seeded: int = 0
	for row: HighScoreRow in high_scores.rows:
		if row == null or row.live or row.score == null:
			continue
		if row.score.is_zero() or row.score.compare(records.best_score) > 0 or row.score.bit_length() > limits.max_score_bits:
			continue
		var fixed: HighScoreRow = row.copy()
		fixed.tile = clampi(fixed.tile, 0, mini(records.best_tile, limits.max_exponent))
		if fixed.tile > 0:
			if not HighScores.is_real_date(fixed.date):
				continue
		else:
			if fixed.date != "":
				continue
			seeded += 1
			if seeded > 1:
				continue
		kept.append(fixed)
	# Stable insertion sort, highest score first.
	for index: int in range(1, kept.size()):
		var moving: HighScoreRow = kept[index]
		var at: int = index
		while at > 0 and kept[at - 1].score.compare(moving.score) < 0:
			kept[at] = kept[at - 1]
			at -= 1
		kept[at] = moving
	while kept.size() > limits.high_score_rows:
		kept.pop_back()
	return kept


## Applies every valid part of a profile and returns the problems found
## (empty when the profile is fully valid).
##
## The data must be an object with format 2 (PROFILE_FORMAT) or format 1, or
## nothing is applied. After that each part is checked on its own: the four
## fields (settings.sound_on, settings.skin, records.best_score,
## records.best_tile) one by one, a valid one applied, a missing or invalid one
## leaving the value the object already holds (the default for a fresh
## object); the high score list as a whole, checked with HighScores.is_valid
## against the records now held (so the ones just loaded); and the beaten list
## as a whole, checked with ChallengeProgress.is_reachable. A list that fails,
## or a format 1 profile with none, becomes one seeded row from Best Score (or
## none when it is 0); a beaten list that fails, or a format 1 profile with
## none, becomes nothing beaten. A format 1 profile reports no problem for
## that. Keys outside the format are reported and never read. Settings change
## through their setters, so their signals fire only for values that really
## change. The ceiling is GameConfig's: best_tile 0 to max_exponent,
## best_score below 2^max_score_bits.
##
## stop_count is the number of challenge stops for the reachability check;
## -1 (the default) means ChallengeCatalog.count().
static func data_to_profile(data: Variant, settings: Settings, records: Records, high_scores: HighScores, progress: ChallengeProgress, stop_count: int = -1) -> PackedStringArray:
	var limits: GameConfig = GameConfig.new()
	var problems: PackedStringArray = PackedStringArray()
	if typeof(data) != TYPE_DICTIONARY:
		problems.append("profile is not an object")
		return problems
	var profile: Dictionary = data
	var format: int = -1
	if profile.has("format"):
		format = _read_whole(profile["format"], _PROFILE_FORMAT_1, PROFILE_FORMAT)
	if format < 0:
		problems.append("profile format is not %d or %d" % [_PROFILE_FORMAT_1, PROFILE_FORMAT])
		return problems
	_report_unknown_keys(profile, _PROFILE_KEYS if format == PROFILE_FORMAT else _PROFILE_KEYS_FORMAT_1, "profile", problems)
	var settings_data: Dictionary = _read_part(profile, "settings", _SETTINGS_KEYS, problems)
	var records_data: Dictionary = _read_part(profile, "records", _RECORDS_KEYS, problems)

	if settings_data.has("sound_on") and typeof(settings_data["sound_on"]) == TYPE_BOOL:
		if settings != null:
			settings.set_sound_on(settings_data["sound_on"])
	else:
		problems.append("settings.sound_on is missing or invalid")

	var skin: String = ""
	if settings_data.has("skin"):
		skin = _read_skin_id(settings_data["skin"])
	if not skin.is_empty():
		if settings != null:
			settings.set_skin_id(StringName(skin))
	else:
		problems.append("settings.skin is missing or invalid")

	var best_score: BigNum = null
	if records_data.has("best_score"):
		best_score = _read_number(records_data["best_score"], limits.max_score_bits)
	if best_score != null:
		if records != null:
			records.best_score = best_score
	else:
		problems.append("records.best_score is missing or invalid")

	var best_tile: int = -1
	if records_data.has("best_tile"):
		best_tile = _read_whole(records_data["best_tile"], 0, limits.max_exponent)
	if best_tile >= 0:
		if records != null:
			records.best_tile = best_tile
	else:
		problems.append("records.best_tile is missing or invalid")

	# The list is judged against the records now in force: the ones just loaded,
	# or what the object held for a field that was missing or invalid.
	var effective: Records = records if records != null else Records.new()
	if high_scores != null:
		var rows: Array[HighScoreRow] = []
		var present: bool = format == PROFILE_FORMAT and profile.has("high_scores")
		var good: bool = false
		if present:
			var read_rows: Variant = _read_rows(profile["high_scores"], limits)
			if read_rows != null:
				rows = read_rows
				good = HighScores.is_valid(rows, effective, limits)
		if good:
			high_scores.rows = rows
		else:
			high_scores.seed_from(effective.best_score)
		if not good and (present or format == PROFILE_FORMAT):
			problems.append("high_scores is missing or invalid")
	if progress != null:
		var count: int = stop_count if stop_count >= 0 else ChallengeCatalog.count()
		var stops: PackedInt32Array = PackedInt32Array()
		var valid: bool = false
		var named: bool = format == PROFILE_FORMAT and profile.has("challenges")
		if named:
			var read: Variant = _read_stops(profile["challenges"], count)
			if read != null:
				stops = read
				valid = ChallengeProgress.is_reachable(stops, count, limits)
		if valid:
			progress.set_beaten(stops)
		else:
			progress.set_beaten(PackedInt32Array())
		if not valid and (named or format == PROFILE_FORMAT):
			problems.append("challenges is missing or invalid")
	return problems


## The high score rows in value, or null when it is not a list of at most
## high_score_rows well formed rows. A longer list is refused before any row is
## read. Whether the rows are allowed is HighScores.is_valid's.
static func _read_rows(value: Variant, limits: GameConfig) -> Variant:
	if typeof(value) != TYPE_ARRAY:
		return null
	var list: Array = value
	if list.size() > limits.high_score_rows:
		return null
	var rows: Array[HighScoreRow] = []
	for item: Variant in list:
		var row: HighScoreRow = _read_row(item, limits)
		if row == null:
			return null
		rows.append(row)
	return rows


## One row, or null when it is not an object with exactly score, tile and date
## of the right kinds.
static func _read_row(item: Variant, limits: GameConfig) -> HighScoreRow:
	if typeof(item) != TYPE_DICTIONARY:
		return null
	var data: Dictionary = item
	if not _has_exact_keys(data, _ROW_KEYS):
		return null
	var score: BigNum = _read_number(data["score"], limits.max_score_bits)
	var tile: int = _read_whole(data["tile"], 0, limits.max_exponent)
	if score == null or tile < 0 or typeof(data["date"]) != TYPE_STRING:
		return null
	var row: HighScoreRow = HighScoreRow.new()
	row.score = score
	row.tile = tile
	row.date = data["date"]
	return row


## The beaten stops as a PackedInt32Array, or null when value is not a list of
## at most count whole numbers from 1 to count. (Repeats and the open rule are
## ChallengeProgress.is_reachable's.) A longer list is refused before any of it
## is read.
static func _read_stops(value: Variant, count: int) -> Variant:
	if typeof(value) != TYPE_ARRAY:
		return null
	var list: Array = value
	if list.size() > count:
		return null
	var stops: PackedInt32Array = PackedInt32Array()
	for item: Variant in list:
		var stop: int = _read_whole(item, 1, count)
		if stop < 0:
			return null
		stops.append(stop)
	return stops


## The most decimal digits a number below 2^bits can have: the digit count of
## 2^bits, floor(bits * log10(2)) + 1 (65600 bits give 19,748). bits * log10(2)
## is never a whole number for bits above 0, and the float error at these
## sizes is far below the distance to one, so the floor is exact.
## tests/save checks it against BigNum.pow2(bits).to_decimal().
static func _max_digits(bits: int) -> int:
	if bits < 1:
		return 1
	if not _digits_for_bits.has(bits):
		_digits_for_bits[bits] = int(floor(float(bits) * _LOG10_2)) + 1
	return _digits_for_bits[bits]


## The exponents of a board as a JSON list, unchanged.
static func _list_of(values: PackedInt64Array) -> Array:
	var list: Array = []
	for value: int in values:
		list.append(value)
	return list


## A BigNum as its digit string, or null (which never loads back) for none.
static func _text_of(value: BigNum) -> Variant:
	if value == null:
		return null
	return value.to_decimal()


## A whole number from low to high (low is 0 or more), or -1 when value is not
## one. Accepts an int, or a finite float with no fraction. Rejects everything
## else, including bool, NaN, infinity and strings.
static func _read_whole(value: Variant, low: int, high: int) -> int:
	match typeof(value):
		TYPE_INT:
			var whole: int = value
			if whole >= low and whole <= high:
				return whole
		TYPE_FLOAT:
			var number: float = value
			if is_finite(number) and number == floorf(number) and number >= float(low) and number <= float(high):
				return int(number)
	return -1


## A board of exactly count exponents from 1 to max_exponent, or an empty
## array when the data is not one.
static func _read_board(value: Variant, count: int, max_exponent: int) -> PackedInt64Array:
	var cells: PackedInt64Array = PackedInt64Array()
	if typeof(value) != TYPE_ARRAY:
		return cells
	var list: Array = value
	if list.size() != count:
		return cells
	for item: Variant in list:
		var exponent: int = _read_whole(item, 1, max_exponent)
		if exponent < 0:
			return PackedInt64Array()
		cells.append(exponent)
	return cells


## A string of ASCII digits with no leading zero (unless it is "0"), at most
## _max_digits(bits) long, whose value is below 2^bits, or null when value is
## not one. BigNum.parse refuses a string that is too long before reading it,
## and refuses signs, spaces, exponents and non ASCII digits.
static func _read_number(value: Variant, bits: int) -> BigNum:
	if typeof(value) != TYPE_STRING:
		return null
	var number: BigNum = BigNum.parse(value, _max_digits(bits))
	if number == null or number.bit_length() > bits:
		return null
	return number


## A skin id of 1 to 32 characters from a to z and underscore, or "" when
## value is not one.
static func _read_skin_id(value: Variant) -> String:
	if typeof(value) != TYPE_STRING:
		return ""
	var text: String = value
	if text.is_empty() or text.length() > _SKIN_ID_MAX_LENGTH:
		return ""
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		if not ((code >= _CHAR_A and code <= _CHAR_Z) or code == _CHAR_UNDERSCORE):
			return ""
	return text


## True when every key is a String from keys and every one of keys is there.
static func _has_exact_keys(data: Dictionary, keys: Array[String]) -> bool:
	if data.size() != keys.size():
		return false
	for key: Variant in data:
		if typeof(key) != TYPE_STRING or not keys.has(key):
			return false
	return true


## The object under key in profile, or an empty one (after noting the
## problem) when it is missing or not an object. Unknown keys inside it are
## reported too.
static func _read_part(profile: Dictionary, key: String, keys: Array[String], problems: PackedStringArray) -> Dictionary:
	if not profile.has(key) or typeof(profile[key]) != TYPE_DICTIONARY:
		problems.append("%s is missing or not an object" % key)
		return {}
	var part: Dictionary = profile[key]
	_report_unknown_keys(part, keys, key, problems)
	return part


static func _report_unknown_keys(data: Dictionary, keys: Array[String], where: String, problems: PackedStringArray) -> void:
	for key: Variant in data:
		if typeof(key) != TYPE_STRING or not keys.has(key):
			problems.append("%s has an unknown key" % where)
			return
