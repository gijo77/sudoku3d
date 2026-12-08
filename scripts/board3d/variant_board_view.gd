extends "res://scripts/board3d/board_view_3d.gd"
## 3D board for the Sudoku variants (scripts/logic/variant.gd): any N x N grid
## with BW x BH boxes, tinted diagonals for Diagonal Sudoku and dashed cages
## with sums for Killer Sudoku. Set `rules` before adding to the tree.

var rules   # Variant instance

const DASH := 0.085
const DASH_GAP := 0.055
const LINE_W := 0.028
const INSET := 0.4

func ax(c: int) -> float:
	return (c - (rules.N - 1) / 2.0) * Layout.PITCH + (c / rules.BW - (rules.N / rules.BW - 1) / 2.0) * Layout.BOX_GAP

func az(r: int) -> float:
	return (r - (rules.N - 1) / 2.0) * Layout.PITCH + (r / rules.BH - (rules.N / rules.BH - 1) / 2.0) * Layout.BOX_GAP

func _cell_pos(i: int) -> Vector3:
	return Vector3(ax(i % rules.N), 0, az(i / rules.N))

func _build_tiles() -> void:
	var n: int = rules.N
	var wx := ax(n - 1) - ax(0) + Layout.TILE + 2.0 * Layout.GAP
	var wz := az(n - 1) - az(0) + Layout.TILE + 2.0 * Layout.GAP
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(wx, 0.3, wz)
	plate.mesh = pm
	plate.position.y = -Layout.TILE_H / 2.0 - 0.1
	var m := StandardMaterial3D.new()
	m.albedo_color = ThemeManager.palette["plate"]
	m.roughness = 0.7
	plate.material_override = m
	add_child(plate)
	var mat: StandardMaterial3D = assets.line_mat()
	var y := -Layout.TILE_H / 2.0 + 0.03
	for k in range(1, n / rules.BW):
		var c := (ax(k * rules.BW - 1) + ax(k * rules.BW)) / 2.0
		_bar(Vector3(c, y, 0), Vector3(0.045, 0.03, wz - 0.1), mat)
	for k in range(1, n / rules.BH):
		var c := (az(k * rules.BH - 1) + az(k * rules.BH)) / 2.0
		_bar(Vector3(0, y, c), Vector3(wx - 0.1, 0.03, 0.045), mat)
	for sgn in [-1.0, 1.0]:
		_bar(Vector3(sgn * wx / 2.0, y - 0.05, 0), Vector3(0.05, 0.05, wz + 0.05), mat)
		_bar(Vector3(0, y - 0.05, sgn * wz / 2.0), Vector3(wx + 0.05, 0.05, 0.05), mat)
	for i in rules.CELLS:
		_add_tile(i)
		var t = tiles[i]
		t.ndig = rules.DIGITS
		if rules.kind == "killer":
			t.note_scale = 0.8
			t.note_shift = Vector3(0.05, 0, 0.07)   # keep the cage sum corner clear
	if rules.kind == "killer":
		_build_cages()

func _normal_bg(i: int) -> int:
	return Assets.Bg.DIAG if rules.on_diagonal(i) else Assets.Bg.NORMAL

## Dashed outline inside each cage (one mesh per tile) plus the sum label in
## the cage's top-left cell.
func _build_cages() -> void:
	var n: int = rules.N
	var top := Layout.TOP_Y + 0.004
	for i in rules.CELLS:
		var ci: int = rules.cage_of[i]
		if ci < 0:
			continue
		var r: int = i / n
		var c: int = i % n
		var same := func(rr: int, cc: int) -> bool:
			return rr >= 0 and rr < n and cc >= 0 and cc < n and rules.cage_of[rr * n + cc] == ci
		var up: bool = same.call(r - 1, c)
		var down: bool = same.call(r + 1, c)
		var left: bool = same.call(r, c - 1)
		var right: bool = same.call(r, c + 1)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ext := 0.5 + Layout.GAP   # reach into the gap to meet the neighbour's line
		# side lines: inset from the edge; run on into the gap where the cage continues
		if not up:
			_dashes(st, Vector2(-INSET if not left else -ext, -INSET), Vector2(INSET if not right else ext, -INSET), top)
		if not down:
			_dashes(st, Vector2(-INSET if not left else -ext, INSET), Vector2(INSET if not right else ext, INSET), top)
		if not left:
			_dashes(st, Vector2(-INSET, -INSET if not up else -ext), Vector2(-INSET, INSET if not down else ext), top)
		if not right:
			_dashes(st, Vector2(INSET, -INSET if not up else -ext), Vector2(INSET, INSET if not down else ext), top)
		# inner corners: the cage turns here, so draw the short corner pieces
		for d in [[-1, -1, up, left], [-1, 1, up, right], [1, -1, down, left], [1, 1, down, right]]:
			var dr: int = d[0]
			var dc: int = d[1]
			if d[2] and d[3] and not same.call(r + dr, c + dc):
				var cx := dc * INSET
				var cz := dr * INSET
				_quad(st, Vector2(cx, cz), Vector2(dc * ext, cz), top)
				_quad(st, Vector2(cx, cz), Vector2(cx, dr * ext), top)
		var mesh := st.commit()
		if mesh.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = assets.cage_mat()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tiles[i].decor.add_child(mi)
	for ci in rules.cages.size():
		var first: int = rules.cages[ci][0]   # cells are sorted, so this is the top-left one
		var lbl := MeshInstance3D.new()
		lbl.mesh = assets.sum_mesh(rules.cage_sums[ci])
		lbl.material_override = assets.cage_mat()
		lbl.rotation_degrees = Vector3(-90, 0, 0)
		var w: float = lbl.mesh.get_aabb().size.x
		lbl.position = Vector3(-0.37 + w / 2.0, top + 0.006, -0.3)
		tiles[first].decor.add_child(lbl)

func _dashes(st: SurfaceTool, a: Vector2, b: Vector2, y: float) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / length
	var t := 0.0
	while t < length:
		var e := minf(t + DASH, length)
		_quad(st, a + dir * t, a + dir * e, y)
		t = e + DASH_GAP

func _quad(st: SurfaceTool, a: Vector2, b: Vector2, y: float) -> void:
	var d := (b - a).normalized()
	var nrm := Vector2(-d.y, d.x) * LINE_W / 2.0
	a -= d * LINE_W / 2.0
	b += d * LINE_W / 2.0
	var p := [a + nrm, b + nrm, b - nrm, a - nrm]
	var v := []
	for q in p:
		v.append(Vector3(q.x, y, q.y))
	st.set_normal(Vector3.UP)
	for k in [0, 2, 1, 0, 3, 2]:
		st.add_vertex(v[k])

func pick(camera: Camera3D, screen_pos: Vector2) -> int:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var plane := Plane(Vector3.UP, to_global(Vector3(0, Layout.TOP_Y, 0)).y)
	var hit = plane.intersects_ray(from, dir)
	if hit == null:
		return -1
	var local := to_local(hit)
	var c := _nearest(local.x, true)
	var r := _nearest(local.z, false)
	return -1 if c < 0 or r < 0 else r * rules.N + c

func _nearest(v: float, x_axis: bool) -> int:
	var best := -1
	var best_d := INF
	for i in rules.N:
		var d := absf(v - (ax(i) if x_axis else az(i)))
		if d < best_d:
			best_d = d
			best = i
	return best if best_d <= Layout.TILE / 2.0 + Layout.GAP else -1
