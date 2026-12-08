extends Control
## Daily archive: a month calendar of daily puzzles. Past days can be played
## any time (they count for the calendar and the monthly badge, not the streak).
## Also shows this month's badge progress and the weekly challenge.

const UI := preload("res://scripts/ui/ui_kit.gd")
const Glyph := preload("res://scripts/ui/glyph_icon.gd")
const Daily := preload("res://scripts/logic/daily.gd")

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
## Oldest month the archive goes back to.
const FIRST_MONTH := Vector2i(2026, 1)

var year := 0
var month := 0
var _body: VBoxContainer

func _ready() -> void:
	var d := Time.get_date_dict_from_system()
	year = d["year"]
	month = d["month"]
	var v := UI.make_screen(self, "Daily archive", "Calendar", on_back)
	_body = UI.vbox(30)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_body)
	_fill()

func _fill() -> void:
	for c in _body.get_children():
		c.queue_free()
	var p: Dictionary = ThemeManager.palette
	var today := Time.get_date_dict_from_system()
	var now := Vector2i(today["year"], today["month"])

	# month switcher
	var nav := UI.hbox(20)
	var prev := UI.square_button("back", _shift.bind(-1), 110)
	prev.disabled = Vector2i(year, month) <= FIRST_MONTH
	nav.add_child(prev)
	var t := UI.title_label("%s %d" % [tr(MONTHS[month - 1]), year], 56, HORIZONTAL_ALIGNMENT_CENTER)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav.add_child(t)
	var nxt := UI.square_button("play", _shift.bind(1), 110)
	nxt.disabled = Vector2i(year, month) >= now
	nav.add_child(nxt)
	_body.add_child(nav)

	# calendar
	var card := UI.card(34)
	var cv := UI.vbox(14)
	card.add_child(cv)
	var heads := GridContainer.new()
	heads.columns = 7
	for w in ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]:
		var l := UI.mono(w, 24, Color(0, 0, 0, 0), HORIZONTAL_ALIGNMENT_CENTER)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heads.add_child(l)
	cv.add_child(heads)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	cv.add_child(grid)
	var first := Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": 1, "hour": 12, "minute": 0, "second": 0})
	var wd: int = Time.get_datetime_dict_from_unix_time(first)["weekday"]   # 0 = Sunday
	var lead := (wd + 6) % 7
	for i in lead:
		var e := Control.new()
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(e)
	var today_key := UI.today_key()
	var days := _days_in_month(year, month)
	for day in range(1, days + 1):
		var key := "%04d-%02d-%02d" % [year, month, day]
		grid.add_child(_day_button(day, key, today_key))
	_body.add_child(card)

	# legend
	var legend := UI.hbox(30)
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	legend.add_child(_legend_dot(ThemeManager.action_color(), "Solved"))
	legend.add_child(_legend_dot(p["sel"], "Today"))
	legend.add_child(_legend_dot(p["panel"], "Open"))
	_body.add_child(legend)

	_body.add_child(_badge_card())
	_body.add_child(UI.spacer())

func _day_button(day: int, key: String, today_key: String) -> Button:
	var p: Dictionary = ThemeManager.palette
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 104)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var solved: bool = Stats.data.daily_solved_any(key)
	var is_today := key == today_key
	var future := key > today_key
	var fill: Color = p["panel"]
	var ink: Color = p["text"]
	if solved:
		fill = ThemeManager.action_color()
		ink = ThemeManager.action_ink()
	elif is_today:
		fill = p["sel"]
		ink = p["tile"] if ThemeManager.is_pop() else p["text"]
	var sb := ThemeManager.fill(fill, 26, 0, false)
	if ThemeManager.is_pop():
		sb.set_border_width_all(4 if not future else 2)
		sb.border_color = Color(p["line"], 1.0 if not future else 0.3)
	if future:
		sb.bg_color = Color(p["panel"], 0.4)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	var l := UI.title_label(str(day), 40, HORIZONTAL_ALIGNMENT_CENTER, ink if not future else Color(p["dim"], 0.5))
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.disabled = future
	b.pressed.connect(func() -> void:
		Audio.play("click")
		Nav.start_game({"mode": "daily", "date": key}))
	return b

func _legend_dot(col: Color, text: String) -> Control:
	var r := UI.hbox(12)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(30, 30)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := ThemeManager.fill(col, 9, 0, false)
	sb.set_border_width_all(3)
	sb.border_color = ThemeManager.palette["line"]
	dot.add_theme_stylebox_override("panel", sb)
	r.add_child(dot)
	r.add_child(UI.mono(text, 24))
	return r

## This month's badge progress plus the months already earned.
func _badge_card() -> Control:
	var p: Dictionary = ThemeManager.palette
	var key := "%04d-%02d" % [year, month]
	var need := Daily.MONTH_BADGE_DAYS
	var n: int = Stats.data.month_solved(key)
	var card := UI.card(40)
	var v := UI.vbox(20)
	card.add_child(v)
	var row := UI.hbox(30)
	var medal: Control = Glyph.make_medal("calendar", 3 if n >= need else 0, 130)
	row.add_child(medal)
	var col := UI.vbox(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(UI.mono("Monthly badge", 24, p["accent"]))
	col.add_child(UI.title_label(tr("%s badge") % tr(MONTHS[month - 1]), 46))
	col.add_child(UI.dim("Earned" if n >= need else tr("Solve %d daily puzzles this month") % need, 32))
	row.add_child(col)
	v.add_child(row)
	var bar_row := UI.hbox(24)
	var bar: Control = UI.bar(minf(1.0, float(n) / need), p["reward"], 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(bar)
	bar_row.add_child(UI.mono("%d / %d" % [mini(n, need), need], 26))
	v.add_child(bar_row)
	var earned: Array = Stats.data.month_badges(need)
	if not earned.is_empty():
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 14)
		chips.add_theme_constant_override("v_separation", 14)
		for m in earned:
			var mi := int(String(m).substr(5, 2))
			chips.add_child(UI.chip("%s %s" % [tr(MONTHS[mi - 1]).substr(0, 3), String(m).substr(0, 4)], p["text"], ThemeManager.action_color() if ThemeManager.is_pop() else Color(p["reward"], 0.2), p["line"]))
		v.add_child(chips)
	return card

func _shift(delta: int) -> void:
	month += delta
	if month < 1:
		month = 12
		year -= 1
	elif month > 12:
		month = 1
		year += 1
	_fill()

static func _days_in_month(y: int, m: int) -> int:
	if m == 2:
		return 29 if (y % 4 == 0 and y % 100 != 0) or y % 400 == 0 else 28
	return 30 if m in [4, 6, 9, 11] else 31

func on_back() -> void:
	Nav.go("res://scenes/main_menu.tscn")
