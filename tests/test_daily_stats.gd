extends "res://tests/test_case.gd"

const Daily := preload("res://scripts/logic/daily.gd")
const StatsData := preload("res://scripts/game/stats_data.gd")
const Generator := preload("res://scripts/logic/generator.gd")

func test_week_keys() -> void:
	assert_eq(Daily.week_key(2026, 12, 8), "2026-W50", "Tue 8 Dec 2026")
	assert_eq(Daily.week_key(2026, 1, 1), "2026-W01", "Thu 1 Jan 2026")
	assert_eq(Daily.week_key(2027, 1, 1), "2026-W53", "Fri 1 Jan 2027 belongs to 2026")
	assert_eq(Daily.week_key(2026, 12, 7), Daily.week_key(2026, 12, 13), "Mon..Sun same week")

func test_weekly_puzzle_is_stable() -> void:
	var a := Daily.weekly_puzzle("2026-W50")
	var b := Daily.weekly_puzzle("2026-W50")
	assert_eq(a["puzzle"], b["puzzle"], "same puzzle for everyone")
	assert_eq(a["difficulty"], Generator.Difficulty.EXPERT, "expert")

func test_archive_does_not_extend_streak() -> void:
	var s = StatsData.new()
	s.record_daily("2026-12-08", 100.0)
	assert_true(s.record_archive("2026-12-07", 200.0), "archive solve recorded")
	assert_true(not s.record_archive("2026-12-08", 50.0), "already solved on the day")
	assert_eq(s.daily_streak("2026-12-08"), 1, "archive does not count for the streak")
	assert_true(s.daily_solved_any("2026-12-07"), "calendar shows it solved")
	assert_eq(s.month_solved("2026-12"), 2, "month count includes archive")

func test_month_badges() -> void:
	var s = StatsData.new()
	for d in range(1, 21):
		s.record_daily("2026-11-%02d" % d, 60.0)
	s.record_daily("2026-12-01", 60.0)
	assert_eq(s.month_badges(20), ["2026-11"], "only November earned")

func test_avg_time_and_win_streak() -> void:
	var s = StatsData.new()
	s.record(1, true, 100.0)
	s.record(1, true, 200.0)
	assert_eq(s.avg_time(1), 150.0, "average of wins")
	assert_eq(s.win_streak(1), {"streak": 2, "best": 2}, "two in a row")
	s.record(1, false, 50.0)
	assert_eq(s.win_streak(1), {"streak": 0, "best": 2}, "loss resets streak")
	assert_eq(s.avg_time(2), -1.0, "no wins yet")

func test_extreme_generates_unique() -> void:
	var g := Generator.generate(Generator.Difficulty.EXTREME, 7)
	assert_true(g["clues"] <= 26, "few clues")
	assert_eq(preload("res://scripts/logic/solver.gd").count_solutions(g["puzzle"], 2), 1, "unique")
