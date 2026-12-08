extends "res://tests/test_case.gd"

const Variant := preload("res://scripts/logic/variant.gd")
const Model := preload("res://scripts/game/game_model.gd")

func _check(kind: String, diff: int, seed_value: int) -> Dictionary:
	var t := Time.get_ticks_msec()
	var g := Variant.generate(kind, diff, seed_value)
	var ms := Time.get_ticks_msec() - t
	print("        %s d%d: %d clues in %d ms" % [kind, diff, g["clues"], ms])
	var v = Variant.from_data(g["variant"])
	assert_true(v.is_consistent(g["solution"]), kind + " solution valid")
	for i in v.CELLS:
		assert_true(g["solution"][i] >= 1 and g["solution"][i] <= v.N, "digits in range")
		if g["puzzle"][i] != 0:
			assert_eq(g["puzzle"][i], g["solution"][i], "givens match solution")
	assert_eq(v.count_solutions(g["puzzle"], 2), 1, kind + " unique")
	return g

func test_mini_6x6() -> void:
	var g := _check("mini", 2, 11)
	assert_eq(g["solution"].size(), 36, "36 cells")
	var v = Variant.make("mini")
	assert_eq(v.units.size(), 18, "6 rows, 6 cols, 6 boxes")
	assert_true(v.is_peer(0, 8), "same 2x3 box")
	assert_true(not v.is_peer(0, 15), "different box/row/col")

func test_diagonal() -> void:
	var g := _check("diagonal", 3, 5)
	var s: PackedInt32Array = g["solution"]
	var seen := {}
	for i in 9:
		seen[s[i * 9 + i]] = true
	assert_eq(seen.size(), 9, "main diagonal holds 1..9")

func test_killer_cages() -> void:
	var g := _check("killer", 2, 3)
	var v = Variant.from_data(g["variant"])
	var covered := 0
	for ci in v.cages.size():
		var c: PackedInt32Array = v.cages[ci]
		covered += c.size()
		var s := 0
		for i in c:
			s += g["solution"][i]
		assert_eq(s, v.cage_sums[ci], "cage sum matches")
	assert_eq(covered, 81, "cages cover the grid")

func test_killer_extreme_no_givens_is_unique() -> void:
	_check("killer", 4, 21)

func test_model_with_variant() -> void:
	var g := Variant.generate("mini", 0, 2)
	var v = Variant.from_data(g["variant"])
	var m = Model.new(v)
	m.start(g)
	assert_eq(m.digits, 6, "6 digits")
	assert_true(m.auto_notes() > 0, "auto notes work")
	var h: Dictionary = m.hint_info()
	assert_eq(h["value"], m.solution[h["index"]], "hint ok")
	for i in m.cells:
		if m.grid[i] == 0:
			m.place(i, m.solution[i])
	assert_eq(m.status, Model.Status.WON, "solvable to a win")
	var d: Dictionary = m.to_dict()
	assert_eq(d["variant"]["kind"], "mini", "variant saved")
