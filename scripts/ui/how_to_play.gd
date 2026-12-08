extends Control
## "How to play" overlay: a short step-through guide per mode with a small
## drawn diagram on each page. Shown automatically the first time a mode is
## played (Settings.first_time) and on demand from Pause and Settings.
##   HowToPlay.open(parent, "classic", on_close, show_tabs)

const UI := preload("res://scripts/ui/ui_kit.gd")

const TOPICS := ["classic", "cube", "killer", "diagonal", "mini"]
const TOPIC_NAMES := {"classic": "Classic", "cube": "Cube", "killer": "Killer", "diagonal": "Diagonal", "mini": "6 × 6"}

## topic -> pages of [title, body, diagram id]
const PAGES := {
	"classic": [
		["Fill the grid", "Every row, column and 3 × 3 box must hold the digits 1 to 9 exactly once.", "box"],
		["Tap a tile, then a number", "Pick a cell on the board, then a digit below. Drag the board to tilt it, pinch to zoom.", "pad"],
		["Notes and Auto", "Notes pencils in small candidates. Auto fills every possible candidate at once. Placing a digit clears it from nearby notes.", "notes"],
		["Lock a digit", "Long-press a number to lock it, then tap cells to fill that digit fast. Long-press again to unlock.", "lock"],
		["Hints and lives", "A hint explains why a digit fits. Three wrong digits end the game. Turn the mistake limit off in Settings for relaxed play.", "lives"],
	],
	"cube": [
		["Four layers", "The cube has 4 layers. Each layer is a 4 × 4 Sudoku: every row, column and 2 × 2 box holds 1 to 4 once.", "layers"],
		["Pillars", "Each vertical pillar of 4 tiles through the layers also holds 1 to 4 once.", "pillar"],
		["Turn the cube", "Drag to orbit the cube and tap any tile to select it. Notes, Auto and hints work just like Classic.", "pad"],
	],
	"killer": [
		["Cages", "Dashed cages group cells. The small number is the sum of the digits inside the cage.", "cage"],
		["No repeats", "A digit cannot repeat inside a cage, and the usual row, column and box rules still apply.", "box"],
		["Start small", "Cages of two cells with a very small or large sum have few options. 3 in two cells must be 1 and 2.", "cage2"],
	],
	"diagonal": [
		["Two diagonals", "Classic rules, plus both long diagonals must also hold 1 to 9 once. Diagonal cells are tinted.", "diag"],
	],
	"mini": [
		["Six by six", "A smaller grid for a quick game: every row, column and 2 × 3 box holds 1 to 6 once.", "mini"],
	],
}

var topic := "classic"
var page := 0
var show_tabs := false
var on_close := Callable()
var _body: VBoxContainer

static func open(parent: Node, t: String, closed: Callable = Callable(), tabs: bool = false) -> Control:
	var h = load("res://scripts/ui/how_to_play.gd").new()
	h.topic = t if PAGES.has(t) else "classic"
	h.on_close = closed
	h.show_tabs = tabs
	parent.add_child(h)
	return h

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	for c in get_children():
		c.queue_free()
	var v := UI.make_screen(self, "How to play", TOPIC_NAMES[topic], _close)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if show_tabs:
		var names := []
		for t in TOPICS:
			names.append(TOPIC_NAMES[t])
		var seg := UI.segmented(names, TOPICS.find(topic), func(i: int) -> void:
			topic = TOPICS[i]
			page = 0
			_build(), 108)
		for b in seg.get_child(0).get_children():
			b.add_theme_font_size_override("font_size", 30)
		v.add_child(seg)
	var pages: Array = PAGES[topic]
	var pg: Array = pages[page]
	var card := UI.card(50)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(card)
	_body = UI.vbox(40)
	card.add_child(_body)
	var art := Diagram.new()
	art.kind = pg[2]
	art.custom_minimum_size = Vector2(0, 560)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(art)
	_body.add_child(UI.mono(tr("Step %d of %d") % [page + 1, pages.size()], 26, ThemeManager.palette["accent"]))
	_body.add_child(UI.title_label(pg[0], 66))
	var txt := UI.dim(pg[1], 38)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(txt)
	# page dots
	var dots := UI.hbox(14)
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in pages.size():
		var d := Panel.new()
		d.custom_minimum_size = Vector2(44 if i == page else 18, 18)
		var sb := ThemeManager.fill(ThemeManager.action_color() if i == page else ThemeManager.palette["line"], 9, 0, false)
		if ThemeManager.is_pop():
			sb.set_border_width_all(3)
			sb.border_color = ThemeManager.palette["line"]
		d.add_theme_stylebox_override("panel", sb)
		dots.add_child(d)
	v.add_child(dots)
	var row := UI.hbox(26)
	if page > 0:
		var back := UI.button("Back", func() -> void:
			page -= 1
			_build())
		back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(back)
	var last := page == pages.size() - 1
	var nxt := UI.primary("Got it" if last else "Next", func() -> void:
		if last:
			_close()
		else:
			page += 1
			_build(), 154, "play" if not last else "")
	nxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(nxt)
	v.add_child(row)

func _close() -> void:
	queue_free()
	if on_close.is_valid():
		on_close.call()

## Android back / Escape while open.
func on_back() -> void:
	_close()

## Small flat diagrams in the Butter Pop style (ink outlines, palette fills).
class Diagram extends Control:
	var kind := "box"

	func _draw() -> void:
		var p: Dictionary = ThemeManager.palette
		var ink: Color = p["line"]
		var c := size / 2.0
		match kind:
			"box":
				_grid(c, 3, 190.0, ["5", "3", "", "6", "", "9", "", "8", "1"], {4: p["sel"]}, ink)
				_text(c + Vector2(0, 8), "?", 86, p["plate"] if ThemeManager.is_pop() else p["accent"], ThemeManager.action_color() if ThemeManager.is_pop() else Color(0, 0, 0, 0))
			"mini":
				_grid(c, 6, 74.0, ["1", "", "3", "", "5", "", "", "5", "", "1", "", "3"], {}, ink, 3, 2)
			"diag":
				var cells := {}
				for i in 5:
					cells[i * 5 + i] = p["same"]
					cells[i * 5 + 4 - i] = p["same"]
				_grid(c, 5, 92.0, [], cells, ink, 0, 0)
			"notes":
				_cell(c + Vector2(-130, 0), 210.0, p["tile"], ink)
				for d in [1, 3, 7]:
					var k: int = d - 1
					_text(c + Vector2(-130 + (k % 3 - 1) * 62, (k / 3 - 1) * 62 + 6), str(d), 46, p["note"])
				_cell(c + Vector2(130, 0), 210.0, p["tile"], ink)
				_text(c + Vector2(130, 10), "7", 140, p["player"])
			"pad", "lock":
				for i in 5:
					var pos := c + Vector2((i - 2) * 150, 40)
					var on := kind == "lock" and i == 2
					_cell(pos, 128.0, ThemeManager.action_color() if on else p["panel"], ink, 30.0)
					_text(pos + Vector2(0, 8), str(i + 3), 76, p["text"])
				if kind == "pad":
					_cell(c + Vector2(0, -170), 150.0, p["sel"], ink)
					_text(c + Vector2(0, -160), "5", 96, p["tile"] if ThemeManager.is_pop() else p["text"])
				else:
					_text(c + Vector2(0, -130), "hold", 54, p["text"])
			"lives":
				for i in 3:
					_heart(c + Vector2((i - 1) * 170, 0), 70.0, p["wrong"] if i < 2 else Color(ink, 0.3))
			"layers":
				for z in 4:
					var o := Vector2(-90 + z * 60, -90 + z * 60)
					_rhombus(c + o * Vector2(1, 0.6) + Vector2(0, -60), 300.0, p["tile"] if z < 3 else p["same"], ink)
			"pillar":
				for z in 4:
					var pos := c + Vector2(0, (z - 1.5) * 120)
					_rhombus(pos, 260.0, p["tile"], ink)
					_cell(pos, 58.0, p["sel"], ink, 10.0)
					_text(pos + Vector2(0, 6), str([2, 4, 1, 3][z]), 40, p["tile"] if ThemeManager.is_pop() else p["text"])
			"cage", "cage2":
				var s := 150.0
				var o := c - Vector2(s, s * 0.5)
				for i in 2:
					_cell(o + Vector2(i * s + s / 2.0, s / 2.0), s, p["tile"], ink, 8.0)
				_dash_rect(Rect2(o + Vector2(10, 10), Vector2(2 * s - 20, s - 20)), ink)
				_text(o + Vector2(34, 46), "3" if kind == "cage2" else "11", 34, ink)
				if kind == "cage2":
					_text(o + Vector2(s / 2.0, s / 2.0 + 14), "1", 80, p["player"])
					_text(o + Vector2(s * 1.5, s / 2.0 + 14), "2", 80, p["player"])
				else:
					_text(o + Vector2(s / 2.0, s / 2.0 + 14), "5", 80, p["player"])
					_text(o + Vector2(s * 1.5, s / 2.0 + 14), "6", 80, p["player"])

	func _grid(center: Vector2, n: int, cs: float, digits: Array, fills: Dictionary, ink: Color, bw: int = 3, bh: int = 3) -> void:
		var p: Dictionary = ThemeManager.palette
		var o := center - Vector2(n, n) * cs / 2.0
		for i in n * n:
			var r := Rect2(o + Vector2(i % n, i / n) * cs, Vector2(cs, cs))
			draw_rect(r, fills.get(i, p["tile"]))
			draw_rect(r, Color(ink, 0.35), false, 2.0)
			if i < digits.size() and digits[i] != "":
				_text(r.get_center() + Vector2(0, cs * 0.06), digits[i], int(cs * 0.55), p["given"])
		if bw > 0:
			for k in range(0, n + 1):
				if k % bw == 0:
					draw_line(o + Vector2(k * cs, 0), o + Vector2(k * cs, n * cs), ink, 6.0)
				if k % bh == 0:
					draw_line(o + Vector2(0, k * cs), o + Vector2(n * cs, k * cs), ink, 6.0)
		else:
			draw_rect(Rect2(o, Vector2(n, n) * cs), ink, false, 6.0)

	func _cell(center: Vector2, s: float, fill: Color, ink: Color, r: float = 24.0) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.set_corner_radius_all(int(r))
		sb.set_border_width_all(5)
		sb.border_color = ink
		if ThemeManager.is_pop():
			sb.shadow_color = ink
			sb.shadow_size = 1
			sb.shadow_offset = Vector2(6, 6)
		draw_style_box(sb, Rect2(center - Vector2(s, s) / 2.0, Vector2(s, s)))

	func _rhombus(center: Vector2, w: float, fill: Color, ink: Color) -> void:
		var pts := PackedVector2Array([center + Vector2(0, -w * 0.3), center + Vector2(w / 2.0, 0), center + Vector2(0, w * 0.3), center + Vector2(-w / 2.0, 0)])
		draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, ink, 5.0, true)

	func _heart(center: Vector2, s: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for q in [[12, 20], [6, 14], [4, 10], [6, 6], [9, 5], [12, 8], [15, 5], [18, 6], [20, 10], [18, 14]]:
			pts.append(center + (Vector2(q[0], q[1]) - Vector2(12, 12)) * s / 10.0)
		draw_colored_polygon(pts, col)

	func _dash_rect(r: Rect2, ink: Color) -> void:
		var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
		for i in 4:
			draw_dashed_line(corners[i], corners[i + 1], ink, 4.0, 14.0)

	func _text(center: Vector2, s: String, fs: int, col: Color, bg: Color = Color(0, 0, 0, 0)) -> void:
		var f: Font = ThemeManager.font_head
		var sz := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		if bg.a > 0.0:
			draw_circle(center - Vector2(0, fs * 0.08), fs * 0.62, bg)
		draw_string(f, center + Vector2(-sz.x / 2.0, fs * 0.32), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
