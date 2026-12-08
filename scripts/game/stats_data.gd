extends RefCounted
## Statistics store (pure data, unit-tested): games played/won and best time per
## difficulty, plus completed daily puzzles. Persisted as JSON.

## "0".."3" (difficulty) -> {played, won, best}  (best = -1.0 when none)
var games := {}
## "YYYY-MM-DD" -> solve time in seconds
var daily := {}
## Past daily puzzles solved later from the archive (do not count for the streak).
var archive := {}
## Weekly challenges: "YYYY-Www" -> solve time in seconds
var weekly := {}

func _entry(difficulty: int) -> Dictionary:
	var k := str(difficulty)
	if not games.has(k):
		games[k] = {"played": 0, "won": 0, "best": -1.0}
	var e: Dictionary = games[k]
	for f in ["total", "timed", "streak", "best_streak"]:
		if not e.has(f):
			e[f] = 0.0 if f == "total" else 0
	return e

## Records a finished game. Returns true if it set a new best time.
func record(difficulty: int, won: bool, time: float) -> bool:
	var e := _entry(difficulty)
	e["played"] = int(e["played"]) + 1
	var new_best := false
	if won:
		e["won"] = int(e["won"]) + 1
		e["total"] = float(e["total"]) + time
		e["timed"] = int(e["timed"]) + 1   # wins since v1.5 (older saves have no times)
		e["streak"] = int(e["streak"]) + 1
		e["best_streak"] = maxi(int(e["best_streak"]), int(e["streak"]))
		if float(e["best"]) < 0.0 or time < float(e["best"]):
			e["best"] = time
			new_best = true
	else:
		e["streak"] = 0
	return new_best

## Average winning time in seconds, or -1.0 if never won.
func avg_time(difficulty: int) -> float:
	var e := _entry(difficulty)
	return float(e["total"]) / int(e["timed"]) if int(e["timed"]) > 0 else -1.0

## Current and best run of wins in a row: {streak, best}.
func win_streak(difficulty: int) -> Dictionary:
	var e := _entry(difficulty)
	return {"streak": int(e["streak"]), "best": int(e["best_streak"])}

## difficulty -1 = all difficulties.
func played(difficulty: int = -1) -> int:
	return _sum("played", difficulty)

func wins(difficulty: int = -1) -> int:
	return _sum("won", difficulty)

func win_rate(difficulty: int = -1) -> float:
	var p := played(difficulty)
	return float(wins(difficulty)) / p if p > 0 else 0.0

## Best time in seconds, or -1.0 if never won.
func best_time(difficulty: int) -> float:
	return float(_entry(difficulty)["best"])

## Combined played / won / best time over several difficulty keys (e.g. [10, 11, 12, 13] = Cube).
func summary(keys: Array) -> Dictionary:
	var played_n := 0
	var won_n := 0
	var best := -1.0
	for k in keys:
		var e := _entry(int(k))
		played_n += int(e["played"])
		won_n += int(e["won"])
		var b := float(e["best"])
		if b >= 0.0 and (best < 0.0 or b < best):
			best = b
	return {"played": played_n, "won": won_n, "best": best}

func _sum(key: String, difficulty: int) -> int:
	if difficulty >= 0:
		return int(_entry(difficulty)[key])
	var total := 0
	for k in games:
		total += int(games[k][key])
	return total

## Records a daily completion. Returns true the first time for that date.
func record_daily(date_key: String, time: float) -> bool:
	if daily.has(date_key):
		return false
	daily[date_key] = time
	return true

func daily_done(date_key: String) -> bool:
	return daily.has(date_key)

## Solved on the day or later from the archive (calendar / monthly badge).
func daily_solved_any(date_key: String) -> bool:
	return daily.has(date_key) or archive.has(date_key)

## Records a past daily solved from the archive. Returns true the first time.
func record_archive(date_key: String, time: float) -> bool:
	if daily_solved_any(date_key):
		return false
	archive[date_key] = time
	return true

## Records a weekly challenge. Returns true the first time for that week.
func record_weekly(week_key: String, time: float) -> bool:
	if weekly.has(week_key):
		return false
	weekly[week_key] = time
	return true

## Daily puzzles of month "YYYY-MM" solved (on the day or from the archive).
func month_solved(month_key: String) -> int:
	var n := 0
	for k in daily.keys() + archive.keys():
		if String(k).begins_with(month_key + "-"):
			n += 1
	return n

## Months ("YYYY-MM") where at least `need` daily puzzles were solved.
func month_badges(need: int) -> Array:
	var months := {}
	for k in daily.keys() + archive.keys():
		months[String(k).substr(0, 7)] = true
	var out := []
	for m in months:
		if month_solved(m) >= need:
			out.append(m)
	out.sort()
	return out

## Consecutive completed days ending today (or yesterday if today is not done yet).
func daily_streak(today_key: String) -> int:
	var unix := Time.get_unix_time_from_datetime_string(today_key)
	if not daily_done(today_key):
		unix -= 86400
	var n := 0
	while daily_done(Time.get_date_string_from_unix_time(int(unix))):
		n += 1
		unix -= 86400
	return n

func to_dict() -> Dictionary:
	return {"games": games, "daily": daily, "archive": archive, "weekly": weekly}

func from_dict(d: Dictionary) -> void:
	games = d.get("games", {})
	daily = d.get("daily", {})
	archive = d.get("archive", {})
	weekly = d.get("weekly", {})

func save(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict()))
	return true

## Loads from `path`; a missing or corrupt file yields empty stats.
static func load_from(path: String):
	var s = load("res://scripts/game/stats_data.gd").new()
	if FileAccess.file_exists(path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
			s.from_dict(json.data)
	return s
