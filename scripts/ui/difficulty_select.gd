extends Control
## New game: Classic / Cube switch and one card per level with a difficulty
## meter, clue count, best time, XP and par time (Speedster medal).

const UI := preload("res://scripts/ui/ui_kit.gd")
const Generator := preload("res://scripts/logic/generator.gd")
const Cube := preload("res://scripts/logic/cube_sudoku.gd")
const RewardsData := preload("res://scripts/game/rewards_data.gd")
const Variant := preload("res://scripts/logic/variant.gd")

const KINDS := ["classic", "cube", "killer", "diagonal", "mini"]
const KIND_LABELS := ["Classic", "Cube", "Killer", "Diagonal", "6 × 6"]
const TIPS := {
	"classic": "Beat the par time to count toward the Speedster medal. Finish with no mistakes for +30 XP.",
	"cube": "Each layer is a 4 × 4 Sudoku, and every vertical pillar holds 1 to 4 once. Drag to orbit the cube.",
	"killer": "Digits in each dashed cage add up to its small sum and never repeat. Harder levels start with almost no digits.",
	"diagonal": "Classic rules plus both long diagonals hold 1 to 9 once. The tinted tiles mark the diagonals.",
	"mini": "A quick 6 × 6 grid with 2 × 3 boxes and the digits 1 to 6. Great for a short break.",
}

const LEVEL_COLORS := [Color("4BE3A0"), Color("3EE6FF"), Color("9B8CFF"), Color("FF6FA8"), Color("FF8A3D")]

var kind := "classic"
var _list: VBoxContainer
var _tip: Label

func _ready() -> void:
	kind = Nav.params.get("kind", "cube" if Nav.params.get("cube", false) else "classic")
	var v := UI.make_screen(self, "New game", "Choose a puzzle", on_back)
	var seg := UI.segmented(KIND_LABELS, KINDS.find(kind), func(i: int) -> void:
		kind = KINDS[i]
		_fill(), 104)
	for b in seg.get_child(0).get_children():
		b.add_theme_font_size_override("font_size", 29)
	v.add_child(seg)
	_list = UI.vbox(33)
	v.add_child(_list)
	var tip_card := UI.card(40, Color(ThemeManager.palette["accent2"], 0.3))
	var sb: StyleBoxFlat = tip_card.get_theme_stylebox("panel")
	sb.bg_color = ThemeManager.tint(ThemeManager.palette["accent2"], 0.08)
	var row := UI.hbox(32)
	var ic: Control = UI.Glyph.make("hint", 56, ThemeManager.palette["accent2"])
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ic)
	_tip = UI.dim("", 35)
	_tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_tip)
	tip_card.add_child(row)
	v.add_child(tip_card)
	v.add_child(UI.spacer())
	v.add_child(UI.mono("3 lives · hints · undo · notes", 26, Color(0, 0, 0, 0), HORIZONTAL_ALIGNMENT_CENTER))
	_fill()

func _fill() -> void:
	for c in _list.get_children():
		c.queue_free()
	for d in Generator.NAMES:
		_list.add_child(_level_card(d))
	_tip.text = TIPS[kind]

func _level_card(d: int) -> Control:
	var p: Dictionary = ThemeManager.palette
	var col: Color = LEVEL_COLORS[d]
	if ThemeManager.is_glaze():
		col = ThemeManager.CHAKRA[[3, 4, 5, 6, 0][d]]   # heart, throat, third eye, crown, root
	var row := UI.hbox(40)
	# meter: four rising bars, lit up to this level
	var meter := Control.new()
	meter.custom_minimum_size = Vector2(80, 80)
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meter.draw.connect(func() -> void:
		for k in 5:
			var h := 24.0 + k * 14.0
			var c := col if k <= d else Color(ThemeManager.palette["line"], 0.22)
			meter.draw_rect(Rect2(k * 16.0, meter.size.y - h, 11.0, h), c))
	row.add_child(meter)
	var mid := UI.vbox(8)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_row := UI.hbox(22)
	name_row.add_child(UI.title_label(Generator.NAMES[d], 55))
	var cube := kind == "cube"
	var clues: int = Cube.TARGET_CLUES[d] if cube else (Variant.TARGET_CLUES[kind][d] if kind in Variant.KINDS else Generator.TARGET_CLUES[d])
	var cl := UI.mono((tr("%d of 64 clues") if cube else (tr("%d digits") if kind == "killer" else tr("%d clues"))) % clues, 25)
	cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(cl)
	mid.add_child(name_row)
	var off: int = Variant.STATS_OFFSET[kind] if kind in Variant.KINDS else (10 if cube else 0)
	var best: float = Stats.data.best_time(d + off)
	mid.add_child(UI.dim(tr("Best %s") % UI.fmt_time(best) if best >= 0.0 else "No record yet", 33))
	row.add_child(mid)
	var right := UI.vbox(10)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	var xp := (70 if cube else 60) + int(RewardsData.DIFFICULTY_BONUS[d])
	right.add_child(UI.mono(tr("+%d XP") % xp, 28, p["reward"], HORIZONTAL_ALIGNMENT_RIGHT))
	var par: String = {"cube": "4 × 4 layers", "killer": "Cages + sums", "diagonal": "+ 2 diagonals", "mini": "Quick game"}.get(kind,
		tr("Par %d min") % int(RewardsData.PAR_TIMES[d] / 60.0))
	right.add_child(UI.mono(par, 24, Color(0, 0, 0, 0), HORIZONTAL_ALIGNMENT_RIGHT))
	row.add_child(right)
	var b := UI.card_button(row, func(): Nav.start_game({"mode": "new" if kind == "classic" else kind, "difficulty": d}))
	# accent strip on the left edge
	var strip := ColorRect.new()
	strip.color = col
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.anchor_top = 0.2
	strip.anchor_bottom = 0.8
	strip.offset_left = 0
	strip.offset_right = 8
	b.add_child(strip)
	return b

func on_back() -> void:
	Nav.go("res://scenes/main_menu.tscn")
