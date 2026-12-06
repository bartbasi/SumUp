class_name HighScores extends RefCounted
## The high score list (GDD D-51, section 11.9, TH27). The best runs of the
## standard game on this phone, best first. No files and no clock: the caller
## passes the date as "YYYY-MM-DD". Challenges never touch it.
##
## Order and ties: sorted by score, highest first. A run that ties a row goes
## below it, so the one that reached the score first stays higher.

const MIN_YEAR: int = 2000   # DATE_MIN_YEAR
const MAX_YEAR: int = 9999   # DATE_MAX_YEAR

var rows: Array[HighScoreRow] = []   # stored rows, best first


## A run enters the list. Returns its place (1 to high_score_rows) or 0 when it did not enter.
## A peak equal to the seeded row's score replaces that row. A peak below 1 never enters.
## A run enters when the list has room or its peak is higher than the last row's score.
func submit(peak_score: BigNum, tile: int, date: String, config: GameConfig) -> int:
	if peak_score == null or peak_score.is_zero() or config.high_score_rows < 1:
		return 0
	var replaced: int = -1
	for index: int in rows.size():
		if rows[index].is_seeded() and rows[index].score.equals(peak_score):
			replaced = index
			break
	if replaced < 0 and rows.size() >= config.high_score_rows and peak_score.compare(rows[rows.size() - 1].score) <= 0:
		return 0
	if replaced >= 0:
		rows.remove_at(replaced)
	var row: HighScoreRow = HighScoreRow.new()
	row.score = peak_score
	row.tile = tile
	row.date = date
	var place: int = _place_for(rows, peak_score)
	rows.insert(place, row)
	while rows.size() > config.high_score_rows:
		rows.pop_back()
	return place + 1


## A profile with no list: one seeded row holding Best Score, or none when Best Score is 0.
func seed_from(best_score: BigNum) -> void:
	rows = []
	if best_score != null and not best_score.is_zero():
		var row: HighScoreRow = HighScoreRow.new()
		row.score = best_score
		rows.append(row)


## The rows the list screen shows: the stored rows plus, when live is not null,
## its "Now playing" row at its rank (below any stored row with an equal score),
## cut to high_score_rows. The live row holds the run's peak score and run
## highest tile and no date. A run whose peak is 0 has no live row. Stored
## rows are copied, so the caller may keep the result.
func shown_rows(live: RunState, config: GameConfig) -> Array[HighScoreRow]:
	var shown: Array[HighScoreRow] = []
	for row: HighScoreRow in rows:
		shown.append(row.copy())
	if live != null:
		var peak: BigNum = live.peak_score if live.peak_score != null else live.score
		if live.score.compare(peak) > 0:
			peak = live.score
		if not peak.is_zero():
			var now: HighScoreRow = HighScoreRow.new()
			now.score = peak
			now.tile = live.run_highest
			now.live = true
			shown.insert(_place_for(shown, peak), now)
	while shown.size() > config.high_score_rows:
		shown.pop_back()
	return shown


func copy() -> HighScores:
	var other: HighScores = HighScores.new()
	for row: HighScoreRow in rows:
		other.rows.append(row.copy())
	return other


func equals(other: HighScores) -> bool:
	if other == null or rows.size() != other.rows.size():
		return false
	for index: int in rows.size():
		if not rows[index].equals(other.rows[index]):
			return false
	return true


## The save check of GDD 15.1 for a whole list, given the loaded records. False drops the list.
## At most high_score_rows rows. Each has a score from 1 up to Best Score and below
## 2^max_score_bits, a tile of 0 or from 1 up to the Best Tile exponent (at most
## max_exponent), and a date that is empty or real. A row has a tile if and only
## if it has a date. At most one row has neither. Sorted, highest first. No live rows.
static func is_valid(rows: Array[HighScoreRow], records: Records, config: GameConfig) -> bool:
	if records == null or rows.size() > config.high_score_rows:
		return false
	var seeded: int = 0
	var previous: BigNum = null
	for row: HighScoreRow in rows:
		if row == null or row.live or row.score == null:
			return false
		if row.score.is_zero() or row.score.compare(records.best_score) > 0 or row.score.bit_length() > config.max_score_bits:
			return false
		if row.tile < 0 or row.tile > records.best_tile or row.tile > config.max_exponent:
			return false
		if row.date != "" and not is_real_date(row.date):
			return false
		if (row.tile > 0) != (row.date != ""):
			return false
		if row.tile == 0:
			seeded += 1
			if seeded > 1:
				return false
		if previous != null and row.score.compare(previous) > 0:
			return false
		previous = row.score
	return true


## "YYYY-MM-DD" exactly, year 2000 to 9999, a real month and day (leap years counted).
static func is_real_date(text: String) -> bool:
	if text.length() != 10 or text.unicode_at(4) != 45 or text.unicode_at(7) != 45:
		return false
	for position: int in 10:
		if position == 4 or position == 7:
			continue
		var code: int = text.unicode_at(position)
		if code < 48 or code > 57:
			return false
	var year: int = text.substr(0, 4).to_int()
	var month: int = text.substr(5, 2).to_int()
	var day: int = text.substr(8, 2).to_int()
	if year < MIN_YEAR or year > MAX_YEAR or month < 1 or month > 12 or day < 1:
		return false
	return day <= _days_in_month(year, month)


static func _days_in_month(year: int, month: int) -> int:
	if month == 2:
		var leap: bool = year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
		return 29 if leap else 28
	if month == 4 or month == 6 or month == 9 or month == 11:
		return 30
	return 31


## The index a new score takes in rows: after every row with a score at least as high.
static func _place_for(list: Array[HighScoreRow], score: BigNum) -> int:
	var place: int = 0
	while place < list.size() and list[place].score.compare(score) >= 0:
		place += 1
	return place
