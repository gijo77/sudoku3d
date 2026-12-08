extends RefCounted
## Rules, solver and generator for the Sudoku variants (an instance is the
## "rules" adapter used by GameModel, like rules_sudoku9.gd and cube_sudoku.gd):
##   "killer"   - 9 x 9 with dashed cages; digits in a cage add up to its sum and never repeat
##   "diagonal" - 9 x 9 where both long diagonals also hold 1..9
##   "mini"     - 6 x 6 with 2 x 3 boxes, digits 1..6
## Build with Variant.make(kind[, cages]) or Variant.from_data(data["variant"]).

const KINDS := ["killer", "diagonal", "mini"]
const NAMES := {"killer": "Killer", "diagonal": "Diagonal", "mini": "6 × 6"}
## Givens left per difficulty (Easy .. Extreme). Removal stops early if a
## removal would allow a second solution.
const TARGET_CLUES := {
	"killer": [30, 22, 14, 6, 0],
	"diagonal": [38, 32, 27, 23, 19],
	"mini": [20, 16, 13, 11, 9],
}
## Stats keys are difficulty + this offset (Classic 0, Cube 10).
const STATS_OFFSET := {"killer": 20, "diagonal": 30, "mini": 40}

var kind := "diagonal"
var N := 9
var BW := 3   # box width (columns)
var BH := 3   # box height (rows)
var CELLS := 81
var DIGITS := 9
var ALL := 0x1FF
var units: Array = []          # complete units (each holds 1..N once), PackedInt32Array
var unit_names: Array = []     # "row" | "column" | "box" | "diagonal"
var cell_units: Array = []     # per cell: indices into `units`
var cages: Array = []          # killer: PackedInt32Array per cage
var cage_sums := PackedInt32Array()
var cage_of := PackedInt32Array()   # per cell: cage index or -1
var _peer := PackedByteArray()      # CELLS * CELLS, 1 = same unit or same cage

static func make(k: String, cage_list: Array = [], sums: Array = []):
	var v = load("res://scripts/logic/variant.gd").new()
	v._setup(k, cage_list, sums)
	return v

static func from_data(d: Dictionary):
	return make(d.get("kind", "diagonal"), d.get("cages", []), d.get("sums", []))

## Serialisable description (saved with the game; see GameModel.extra).
func to_data() -> Dictionary:
	var cl := []
	for c in cages:
		cl.append(Array(c))
	return {"kind": kind, "cages": cl, "sums": Array(cage_sums)}

func _setup(k: String, cage_list: Array, sums: Array) -> void:
	kind = k
	N = 6 if k == "mini" else 9
	BW = 3
	BH = 2 if k == "mini" else 3
	CELLS = N * N
	DIGITS = N
	ALL = (1 << N) - 1
	units.clear()
	unit_names.clear()
	for r in N:
		var row := PackedInt32Array()
		var col := PackedInt32Array()
		for c in N:
			row.append(r * N + c)
			col.append(c * N + r)
		units.append(row)
		unit_names.append("row")
		units.append(col)
		unit_names.append("column")
	for b in N:
		var box := PackedInt32Array()
		var br := (b / (N / BW)) * BH
		var bc := (b % (N / BW)) * BW
		for i in BH:
			for j in BW:
				box.append((br + i) * N + bc + j)
		units.append(box)
		unit_names.append("box")
	if k == "diagonal":
		var d1 := PackedInt32Array()
		var d2 := PackedInt32Array()
		for i in N:
			d1.append(i * N + i)
			d2.append(i * N + N - 1 - i)
		units.append(d1)
		unit_names.append("diagonal")
		units.append(d2)
		unit_names.append("diagonal")
	cell_units.clear()
	for i in CELLS:
		cell_units.append(PackedInt32Array())
	for u in units.size():
		for i in units[u]:
			cell_units[i].append(u)
	set_cages(cage_list, sums)

## Replaces the killer cages (lists of cell indices) and their sums.
func set_cages(cage_list: Array, sums: Array) -> void:
	cages.clear()
	cage_of = PackedInt32Array()
	cage_of.resize(CELLS)
	cage_of.fill(-1)
	for ci in cage_list.size():
		var c := PackedInt32Array(cage_list[ci])
		cages.append(c)
		for i in c:
			cage_of[i] = ci
	cage_sums = PackedInt32Array(sums)
	_peer = PackedByteArray()
	_peer.resize(CELLS * CELLS)
	for u in units:
		for a in u:
			for b in u:
				_peer[a * CELLS + b] = 1
	for c in cages:
		for a in c:
			for b in c:
				_peer[a * CELLS + b] = 1
	for i in CELLS:
		_peer[i * CELLS + i] = 0

# --- rules adapter interface (GameModel) -------------------------------------

func is_peer(a: int, b: int) -> bool:
	return _peer[a * CELLS + b] == 1

## Complete units containing idx (cages are not complete units).
func units_at(idx: int) -> Array:
	var out := []
	for u in cell_units[idx]:
		out.append(Array(units[u]))
	return out

func unit_name(unit: Array) -> String:
	for u in units.size():
		if Array(units[u]) == unit:
			return unit_names[u]
	return "group"

func on_diagonal(idx: int) -> bool:
	if kind != "diagonal":
		return false
	var r := idx / N
	var c := idx % N
	return r == c or r + c == N - 1

## Not used by GameModel (it explains hints itself); kept for interface parity.
func find_hint(_g: PackedInt32Array, _solution: PackedInt32Array) -> Dictionary:
	return {}

# --- solver --------------------------------------------------------------------

static func popcount(m: int) -> int:
	var n := 0
	while m != 0:
		m &= m - 1
		n += 1
	return n

## True when every filled cell is consistent with the units and cages.
func is_consistent(g: PackedInt32Array) -> bool:
	for u in units:
		var seen := 0
		for i in u:
			if g[i] != 0:
				var bit: int = 1 << (g[i] - 1)
				if seen & bit:
					return false
				seen |= bit
	for ci in cages.size():
		var seen := 0
		var total := 0
		var full := true
		for i in cages[ci]:
			if g[i] == 0:
				full = false
				continue
			var bit: int = 1 << (g[i] - 1)
			if seen & bit:
				return false
			seen |= bit
			total += g[i]
		if total > cage_sums[ci] or (full and total != cage_sums[ci]):
			return false
	return true

func count_solutions(g: PackedInt32Array, limit: int = 2) -> int:
	return _search(g, limit, [])

func solve(g: PackedInt32Array) -> PackedInt32Array:
	var found := []
	_search(g, 1, found)
	return found[0] if not found.is_empty() else PackedInt32Array()

func _search(g: PackedInt32Array, limit: int, found: Array) -> int:
	if g.size() != CELLS or not is_consistent(g):
		return 0
	var work := g.duplicate()
	var um := PackedInt32Array()
	um.resize(units.size())
	var cm := PackedInt32Array()
	cm.resize(cages.size())
	var left := cage_sums.duplicate()
	var empty := PackedInt32Array()
	empty.resize(cages.size())
	for ci in cages.size():
		empty[ci] = cages[ci].size()
	for i in CELLS:
		if work[i] != 0:
			_mark(i, work[i], um, cm, left, empty, true)
	return _count(work, um, cm, left, empty, limit, found)

func _mark(i: int, d: int, um: PackedInt32Array, cm: PackedInt32Array, left: PackedInt32Array, empty: PackedInt32Array, on: bool) -> void:
	var bit: int = 1 << (d - 1)
	for u in cell_units[i]:
		if on:
			um[u] |= bit
		else:
			um[u] &= ~bit
	var ci := cage_of[i]
	if ci >= 0:
		if on:
			cm[ci] |= bit
			left[ci] -= d
			empty[ci] -= 1
		else:
			cm[ci] &= ~bit
			left[ci] += d
			empty[ci] += 1

## Candidate mask for cell i, including the killer cage-sum check.
func _cands(i: int, um: PackedInt32Array, cm: PackedInt32Array, left: PackedInt32Array, empty: PackedInt32Array) -> int:
	var used := 0
	for u in cell_units[i]:
		used |= um[u]
	var ci := cage_of[i]
	if ci < 0:
		return ALL & ~used
	used |= cm[ci]
	var m := ALL & ~used
	var k := empty[ci] - 1            # cells still empty after placing here
	var out := 0
	var mm := m
	while mm != 0:
		var bit: int = mm & -mm
		mm ^= bit
		var d := _digit(bit)
		var rem := left[ci] - d
		if k == 0:
			if rem == 0:
				out |= bit
			continue
		var avail := ALL & ~(cm[ci] | bit)
		var lo := 0
		var hi := 0
		var n := 0
		for x in range(1, N + 1):
			if n == k:
				break
			if avail & (1 << (x - 1)):
				lo += x
				n += 1
		if n < k:
			continue
		n = 0
		for x in range(N, 0, -1):
			if n == k:
				break
			if avail & (1 << (x - 1)):
				hi += x
				n += 1
		if rem >= lo and rem <= hi:
			out |= bit
	return out

static func _digit(bit: int) -> int:
	var d := 1
	while bit > 1:
		bit >>= 1
		d += 1
	return d

func _count(g: PackedInt32Array, um: PackedInt32Array, cm: PackedInt32Array, left: PackedInt32Array,
		empty: PackedInt32Array, limit: int, found: Array) -> int:
	var best := -1
	var best_mask := 0
	var best_n := 99
	for i in CELLS:
		if g[i] != 0:
			continue
		var m := _cands(i, um, cm, left, empty)
		var n := popcount(m)
		if n == 0:
			return 0
		if n < best_n:
			best = i
			best_mask = m
			best_n = n
			if n == 1:
				break
	if best == -1:
		if found.is_empty():
			found.append(g.duplicate())
		return 1
	var total := 0
	var m := best_mask
	while m != 0:
		var bit: int = m & -m
		m ^= bit
		var d := _digit(bit)
		g[best] = d
		_mark(best, d, um, cm, left, empty, true)
		total += _count(g, um, cm, left, empty, limit - total, found)
		_mark(best, d, um, cm, left, empty, false)
		g[best] = 0
		if total >= limit:
			return total
	return total

# --- generator -------------------------------------------------------------------

## Returns {puzzle, solution, difficulty, seed, clues, variant: to_data()}.
## `budget_ms` caps the time spent removing clues (keeps a few more clues on slow devices).
static func generate(k: String, difficulty: int, seed_value: int = -1, budget_ms: int = 2500) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if seed_value < 0:
		rng.randomize()
		seed_value = int(rng.randi())
	rng.seed = seed_value
	var v = make(k)
	var solution: PackedInt32Array = v._random_solution(rng)
	if k == "killer":
		var cs: Array = v._make_cages(solution, rng)
		v.set_cages(cs[0], cs[1])
	var puzzle := solution.duplicate()
	var order := range(v.CELLS)
	_shuffle(order, rng)
	var clues: int = v.CELLS
	var target: int = TARGET_CLUES[k][clampi(difficulty, 0, 4)]
	var start := Time.get_ticks_msec()
	for idx in order:
		if clues <= target or Time.get_ticks_msec() - start > budget_ms:
			break
		var kept: int = puzzle[idx]
		puzzle[idx] = 0
		if v.count_solutions(puzzle, 2) == 1:
			clues -= 1
		else:
			puzzle[idx] = kept
	return {"puzzle": puzzle, "solution": solution, "difficulty": difficulty, "seed": seed_value,
		"clues": clues, "variant": v.to_data()}

func _random_solution(rng: RandomNumberGenerator) -> PackedInt32Array:
	var g := PackedInt32Array()
	g.resize(CELLS)
	var um := PackedInt32Array()
	um.resize(units.size())
	_fill(g, um, rng)
	return g

func _fill(g: PackedInt32Array, um: PackedInt32Array, rng: RandomNumberGenerator) -> bool:
	var best := -1
	var best_mask := 0
	var best_n := 99
	for i in CELLS:
		if g[i] != 0:
			continue
		var used := 0
		for u in cell_units[i]:
			used |= um[u]
		var m := ALL & ~used
		var n := popcount(m)
		if n == 0:
			return false
		if n < best_n:
			best = i
			best_mask = m
			best_n = n
	if best == -1:
		return true
	var ds := []
	for d in range(1, N + 1):
		if best_mask & (1 << (d - 1)):
			ds.append(d)
	_shuffle(ds, rng)
	for d in ds:
		var bit: int = 1 << (d - 1)
		g[best] = d
		for u in cell_units[best]:
			um[u] |= bit
		if _fill(g, um, rng):
			return true
		for u in cell_units[best]:
			um[u] &= ~bit
	g[best] = 0
	return false

## Random killer cages (sizes mostly 2..4, no repeated digit inside a cage).
## Returns [cage cell lists, sums].
func _make_cages(solution: PackedInt32Array, rng: RandomNumberGenerator) -> Array:
	var owner := PackedInt32Array()
	owner.resize(CELLS)
	owner.fill(-1)
	var list: Array = []
	var order := range(CELLS)
	_shuffle(order, rng)
	for start in order:
		if owner[start] >= 0:
			continue
		var r := rng.randf()
		var want := 2 if r < 0.4 else (3 if r < 0.75 else (4 if r < 0.95 else 5))
		var cage := [start]
		var used := 1 << (solution[start] - 1)
		owner[start] = list.size()
		while cage.size() < want:
			var options := []
			for c in cage:
				for nb in _neighbours(c):
					if owner[nb] < 0 and not (used & (1 << (solution[nb] - 1))) and not (nb in options):
						options.append(nb)
			if options.is_empty():
				break
			var pick: int = options[rng.randi_range(0, options.size() - 1)]
			cage.append(pick)
			owner[pick] = list.size()
			used |= 1 << (solution[pick] - 1)
		list.append(cage)
	# fold single-cell cages into a neighbouring cage when no digit repeats
	for ci in list.size():
		if list[ci].size() != 1:
			continue
		var c: int = list[ci][0]
		for nb in _neighbours(c):
			var other: int = owner[nb]
			if other == ci or list[other].size() >= 5:
				continue
			var clash := false
			for x in list[other]:
				if solution[x] == solution[c]:
					clash = true
			if not clash:
				list[other].append(c)
				owner[c] = other
				list[ci] = []
				break
	var cl := []
	var sums := []
	for cage in list:
		if cage.is_empty():
			continue
		cage.sort()
		var s := 0
		for i in cage:
			s += solution[i]
		cl.append(cage)
		sums.append(s)
	return [cl, sums]

func _neighbours(i: int) -> Array:
	var out := []
	var r := i / N
	var c := i % N
	if r > 0: out.append(i - N)
	if r < N - 1: out.append(i + N)
	if c > 0: out.append(i - 1)
	if c < N - 1: out.append(i + 1)
	return out

static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
