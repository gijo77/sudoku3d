extends RefCounted
## Game state and rules for one Sudoku game: placing, pencil notes, erase,
## undo/redo, hints, mistakes, timer, win/lose. No scene nodes, so it is fully
## unit-testable and shared by the 2D and 3D views.

const Generator := preload("res://scripts/logic/generator.gd")
const Rules9 := preload("res://scripts/logic/rules_sudoku9.gd")

const MAX_MISTAKES := 3

enum Result { IGNORED, PLACED_OK, PLACED_WRONG, NOTE_TOGGLED, ERASED }
enum Status { PLAYING, WON, LOST }

## Puzzle geometry ("rules"): classic 9x9 by default, or the 4x4x4 cube.
var rules
var cells := 81
var digits := 9
var givens := PackedInt32Array()
var solution := PackedInt32Array()
var grid := PackedInt32Array()
## Pencil notes: per-cell bit mask (bit 0 = digit 1).
var notes := PackedInt32Array()
var mistakes := 0
## Mistakes that end the game; 0 = unlimited (Settings: mistake limit off).
var max_mistakes := MAX_MISTAKES
var hints_used := 0
var elapsed := 0.0
var difficulty := Generator.Difficulty.MEDIUM
var seed_value := 0
var status := Status.PLAYING
## Variant description (killer cages etc.), saved with the game. {} for Classic / Cube.
var extra := {}

var _undo: Array = []
var _redo: Array = []

func _init(r = null) -> void:
	rules = r if r != null else Rules9
	cells = rules.CELLS
	digits = rules.DIGITS
	for a in [givens, solution, grid, notes]:
		a.resize(cells)

## Starts a game from generator output ({puzzle, solution, difficulty, seed}).
func start(data: Dictionary) -> void:
	givens = data["puzzle"].duplicate()
	solution = data["solution"].duplicate()
	grid = givens.duplicate()
	notes = PackedInt32Array()
	notes.resize(cells)
	difficulty = data.get("difficulty", Generator.Difficulty.MEDIUM)
	seed_value = data.get("seed", 0)
	extra = data.get("variant", {})
	mistakes = 0
	hints_used = 0
	elapsed = 0.0
	status = Status.PLAYING
	_undo.clear()
	_redo.clear()

func tick(delta: float) -> void:
	if status == Status.PLAYING:
		elapsed += delta

func is_given(idx: int) -> bool:
	return givens[idx] != 0

## True when the cell holds the correct digit (givens included).
func is_correct(idx: int) -> bool:
	return grid[idx] != 0 and grid[idx] == solution[idx]

func is_wrong(idx: int) -> bool:
	return grid[idx] != 0 and grid[idx] != solution[idx]

## Cells the player may still change (empty or holding a wrong digit).
func is_editable(idx: int) -> bool:
	return status == Status.PLAYING and not is_correct(idx)

## How many of digit `d` are still to be placed correctly (for number pad badges).
@warning_ignore("integer_division")
func remaining(d: int) -> int:
	var placed := 0
	for i in cells:
		if grid[i] == d and solution[i] == d:
			placed += 1
	return cells / digits - placed

## Row / column / box (as cell-index arrays) that contain `idx` and are now
## completely and correctly filled. Used to trigger completion animations.
func completed_units_at(idx: int) -> Array:
	var out := []
	for unit in rules.units_at(idx):
		var full := true
		for i in unit:
			if not is_correct(i):
				full = false
				break
		if full:
			out.append(unit)
	return out

func can_undo() -> bool:
	return status == Status.PLAYING and not _undo.is_empty()

func can_redo() -> bool:
	return status == Status.PLAYING and not _redo.is_empty()

## Enter digit `v` in cell `idx`. Wrong digits are placed (shown red) and cost a mistake.
func place(idx: int, v: int) -> int:
	if not is_editable(idx) or grid[idx] == v or v < 1 or v > digits:
		return Result.IGNORED
	return _set_value(idx, v, true)

func toggle_note(idx: int, v: int) -> int:
	if not is_editable(idx) or grid[idx] != 0 or v < 1 or v > digits:
		return Result.IGNORED
	var change := [idx, grid[idx], notes[idx], grid[idx], notes[idx] ^ (1 << (v - 1))]
	_commit([change], 0)
	return Result.NOTE_TOGGLED

func erase(idx: int) -> int:
	if not is_editable(idx) or (grid[idx] == 0 and notes[idx] == 0):
		return Result.IGNORED
	_commit([[idx, grid[idx], notes[idx], 0, 0]], 0)
	return Result.ERASED

## Digits still possible in `idx` (bit mask, bit 0 = digit 1): every digit not
## already placed in a peer cell. Works for any rules adapter.
func candidates(idx: int) -> int:
	var used := 0
	for i in cells:
		if i != idx and grid[i] != 0 and rules.is_peer(i, idx):
			used |= 1 << (grid[i] - 1)
	return ((1 << digits) - 1) & ~used

## Fills pencil notes with every candidate in each empty cell (one undo step).
## Returns how many cells changed.
func auto_notes() -> int:
	if status != Status.PLAYING:
		return 0
	var changes := []
	for i in cells:
		if grid[i] == 0:
			var m := candidates(i)
			if m != notes[i]:
				changes.append([i, grid[i], notes[i], grid[i], m])
	if changes.is_empty():
		return 0
	_commit(changes, 0)
	return changes.size()

## Works out the next hint and why, without changing the grid.
## Looks at `idx` if it is an editable cell, otherwise the whole board.
## Returns {index, value, technique: "naked_single" | "hidden_single" | "reveal",
## unit: "row" | "column" | "box" | ...} or {} when nothing is left.
func hint_info(idx: int = -1) -> Dictionary:
	if status != Status.PLAYING:
		return {}
	# Only correct digits count, so a wrong entry never misleads the hint.
	var clean := givens.duplicate()
	for i in cells:
		if is_correct(i):
			clean[i] = grid[i]
	var cand := PackedInt32Array()
	cand.resize(cells)
	for i in cells:
		if clean[i] == 0:
			var used := 0
			for j in cells:
				if clean[j] != 0 and j != i and rules.is_peer(i, j):
					used |= 1 << (clean[j] - 1)
			cand[i] = ((1 << digits) - 1) & ~used
	var targets := []
	if idx >= 0 and is_editable(idx):
		targets.append(idx)
	else:
		for i in cells:
			if clean[i] == 0:
				targets.append(i)
	if targets.is_empty():
		return {}
	for i in targets:
		var m: int = cand[i]
		if m != 0 and (m & (m - 1)) == 0:
			return {"index": i, "value": solution[i], "technique": "naked_single", "unit": ""}
	for i in targets:
		var bit := 1 << (solution[i] - 1)
		for unit in rules.units_at(i):
			var only := true
			for j in unit:
				if j != i and clean[j] == 0 and (cand[j] & bit) != 0:
					only = false
					break
			if only:
				return {"index": i, "value": solution[i], "technique": "hidden_single", "unit": rules.unit_name(unit)}
	var t: int = targets[0]
	return {"index": t, "value": solution[t], "technique": "reveal", "unit": ""}

## Reveals a correct digit (see hint_info). Returns the cell index, or -1.
func hint(idx: int = -1) -> int:
	var h := hint_info(idx)
	if h.is_empty():
		return -1
	hints_used += 1
	_set_value(h["index"], h["value"], false)
	return h["index"]

func undo() -> bool:
	if not can_undo():
		return false
	var rec: Dictionary = _undo.pop_back()
	_apply(rec["changes"], false)
	_redo.append(rec)
	return true

func redo() -> bool:
	if not can_redo():
		return false
	var rec: Dictionary = _redo.pop_back()
	_apply(rec["changes"], true)
	_undo.append(rec)
	return true

## Mistakes are never refunded by undo.
func _set_value(idx: int, v: int, count_mistake: bool) -> int:
	var changes := [[idx, grid[idx], notes[idx], v, 0]]
	var correct := v == solution[idx]
	if correct:
		# Placing a correct digit removes that note from every peer cell.
		var bit := 1 << (v - 1)
		for i in cells:
			if i != idx and (notes[i] & bit) != 0 and rules.is_peer(i, idx):
				changes.append([i, grid[i], notes[i], grid[i], notes[i] & ~bit])
	var miss := 0
	if not correct and count_mistake:
		miss = 1
	_commit(changes, miss)
	return Result.PLACED_OK if correct else Result.PLACED_WRONG

func _commit(changes: Array, miss: int) -> void:
	_apply(changes, true)
	_undo.append({"changes": changes})
	_redo.clear()
	mistakes += miss
	_update_status()

## change = [idx, old_value, old_notes, new_value, new_notes]
func _apply(changes: Array, forward: bool) -> void:
	for c in changes:
		grid[c[0]] = c[3] if forward else c[1]
		notes[c[0]] = c[4] if forward else c[2]

func _update_status() -> void:
	if max_mistakes > 0 and mistakes >= max_mistakes:
		status = Status.LOST
	elif grid == solution:
		status = Status.WON

func to_dict() -> Dictionary:
	return {
		"givens": Array(givens), "solution": Array(solution), "grid": Array(grid),
		"notes": Array(notes), "mistakes": mistakes, "hints_used": hints_used,
		"elapsed": elapsed, "difficulty": difficulty, "seed": seed_value,
		"max_mistakes": max_mistakes, "variant": extra,
	}

func from_dict(d: Dictionary) -> void:
	givens = PackedInt32Array(d["givens"])
	solution = PackedInt32Array(d["solution"])
	grid = PackedInt32Array(d["grid"])
	notes = PackedInt32Array(d["notes"])
	mistakes = int(d["mistakes"])
	hints_used = int(d["hints_used"])
	elapsed = float(d["elapsed"])
	difficulty = int(d["difficulty"])
	seed_value = int(d["seed"])
	max_mistakes = int(d.get("max_mistakes", MAX_MISTAKES))
	extra = d.get("variant", {})
	status = Status.PLAYING
	_undo.clear()
	_redo.clear()
	_update_status()
