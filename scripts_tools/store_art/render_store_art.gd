extends Node
## Renders the Butter Pop store art (matches the in-game look, v1.4.0):
##   icon_512.png                  512 x 512, RGBA (Play Store / Play Games game icon)
##   feature_graphic_1024x500.png  1024 x 500, no alpha (Play Store / Play Games feature graphic)
## Run (needs a window, not --headless):
##   godot --path . res://scripts_tools/store_art/render_store_art.tscn -- <out_dir>

const INK := Color("111111")
const BUTTER := Color("FFF1CC")
const SKY := Color("8FD3FF")
const LIME := Color("C6F36B")
const TOMATO := Color("FF6B4A")
const LILAC := Color("CDB8FF")

## Isometric 3 x 3 x 3 cube with ink outlines and a hard drop shadow, drawn in a
## 200 x 200 design box scaled to the control size.
class PopCube extends Control:
	var shadow := Vector2(10, 10)
	func _p(x: float, y: float) -> Vector2:
		return Vector2(x, y) * (size.x / 200.0)
	func _poly(pts: Array, col: Color) -> void:
		var a := PackedVector2Array()
		for q in pts:
			a.append(_p(q[0], q[1]))
		draw_colored_polygon(a, col)
	func _line(x1: float, y1: float, x2: float, y2: float, w: float) -> void:
		draw_line(_p(x1, y1), _p(x2, y2), INK, w * size.x / 200.0, true)
	## Digits for one face: `corner` + `u`, `v` span the face; `xa`, `ya` orient the glyphs.
	func _face(corner: Vector2, u: Vector2, v: Vector2, xa: Vector2, ya: Vector2, digits: Array, hot: int) -> void:
		var f: Font = ThemeManager.font_head
		var k := size.x / 200.0
		var fs := int(19.0 * k)
		for idx in 9:
			var ch: String = digits[idx]
			if ch == "":
				continue
			var i := idx % 3
			var j := idx / 3
			var c := corner + u * (i + 0.5) / 3.0 + v * (j + 0.5) / 3.0
			draw_set_transform_matrix(Transform2D(xa.normalized(), ya if ya.x == 0.0 and ya.y < 1.0 else ya.normalized(), _p(c.x, c.y)))
			var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2(-w / 2.0, fs * 0.36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LIME if idx == hot else INK)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	func _draw() -> void:
		var hexa := [[100, 20], [170, 60], [170, 140], [100, 180], [30, 140], [30, 60]]
		var sh := []
		for q in hexa:
			sh.append([q[0] + shadow.x, q[1] + shadow.y])
		_poly(sh, INK)
		_poly([[100, 20], [170, 60], [100, 100], [30, 60]], Color.WHITE)
		_poly([[30, 60], [100, 100], [100, 180], [30, 140]], LIME)
		_poly([[100, 100], [170, 60], [170, 140], [100, 180]], TOMATO)
		_poly([[100, 73.33], [123.33, 60], [100, 46.67], [76.67, 60]], INK)
		# sudoku digits on each face, mapped onto the face so they look printed on it
		var va := Vector2(70, -40)
		var vb := Vector2(-70, -40)
		var vd := Vector2(0, 80)
		_face(Vector2(100, 100), va, vb, Vector2(1, 0), Vector2(0, 0.72), ["5", "", "3", "", "7", "", "9", "", "1"], 4)
		_face(Vector2(30, 60), -vb, vd, -vb, vd, ["4", "", "8", "", "2", "", "6", "1", ""], -1)
		_face(Vector2(100, 100), va, vd, va, vd, ["", "9", "", "3", "", "5", "", "", "2"], -1)
		for l in [[123.33, 86.67, 53.33, 46.67], [146.67, 73.33, 76.67, 33.33], [76.67, 86.67, 146.67, 46.67], [53.33, 73.33, 123.33, 33.33],
				[76.67, 86.67, 76.67, 166.67], [53.33, 73.33, 53.33, 153.33], [100, 126.67, 30, 86.67], [100, 153.33, 30, 113.33],
				[123.33, 86.67, 123.33, 166.67], [146.67, 73.33, 146.67, 153.33], [100, 126.67, 170, 86.67], [100, 153.33, 170, 113.33]]:
			_line(l[0], l[1], l[2], l[3], 2.6)
		for i in hexa.size():
			var a: Array = hexa[i]
			var b: Array = hexa[(i + 1) % hexa.size()]
			_line(a[0], a[1], b[0], b[1], 5.5)
		_line(30, 60, 100, 100, 5.5)
		_line(100, 100, 170, 60, 5.5)
		_line(100, 100, 100, 180, 5.5)
		for q in hexa + [[100, 100]]:
			draw_circle(_p(q[0], q[1]), 2.75 * size.x / 200.0, INK)

var tm: Node

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://store_art"
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	tm = ThemeManager
	tm.palette = tm.PALETTES["pop"]
	tm._apply_fonts()

	# --- Icon: full-bleed sky ground (Play rounds the corners), one bold cube ---
	var vp := _viewport(Vector2i(512, 512))
	_rect(vp, Vector2.ZERO, Vector2(512, 512), SKY)
	var cube := PopCube.new()
	cube.position = Vector2(46, 40)
	cube.size = Vector2(410, 410)
	vp.add_child(cube)
	await _save(vp, out.path_join("icon_512.png"), false)
	vp.queue_free()

	# --- Feature graphic --------------------------------------------------------
	vp = _viewport(Vector2i(1024, 500))
	_rect(vp, Vector2.ZERO, Vector2(1024, 500), BUTTER)
	# sky card on the right holding the cube, with a hard shadow
	var card := _box(vp, Vector2(664, 64), Vector2(316, 372), SKY, 34, 8, Vector2(14, 14))
	card.rotation_degrees = 3.0
	var art := PopCube.new()
	art.position = Vector2(676, 100)
	art.size = Vector2(292, 292)
	art.rotation_degrees = 3.0
	vp.add_child(art)
	_tag(vp, "CLASSIC  ·  CUBE  ·  DAILY", Vector2(64, 88), Color.WHITE, 18)
	var title := _text(vp, "SUDOKU", tm.font_head, 100, INK, Vector2(56, 134))
	var tw: float = tm.font_head.get_string_size("SUDOKU", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	var block := _box(vp, Vector2(56 + tw + 16, 152), Vector2(118, 94), INK, 16, 0, Vector2.ZERO)
	block.rotation_degrees = -4.0
	var d3 := _text(vp, "3D", tm.font_head, 82, LIME, Vector2(56 + tw + 27, 146))
	d3.rotation_degrees = -4.0
	title.z_index = 1
	_text(vp, "Classic 9×9 and 3D Cube puzzles", tm.font_body, 32, INK, Vector2(64, 284))
	var x := 64.0
	for c in [["OFFLINE", LIME], ["NO ADS", SKY], ["FREE", LILAC]]:
		x += _tag(vp, c[0], Vector2(x, 352), c[1], 22, Vector2(5, 5)) + 22.0
	await _save(vp, out.path_join("feature_graphic_1024x500.png"), true)
	print("wrote store art to %s" % out)
	get_tree().quit()

func _viewport(sz: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = sz
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp

func _rect(vp: SubViewport, pos: Vector2, sz: Vector2, col: Color) -> void:
	var r := ColorRect.new()
	r.color = col
	r.position = pos
	r.size = sz
	vp.add_child(r)

## Outlined pop box with an optional hard shadow.
func _box(vp: SubViewport, pos: Vector2, sz: Vector2, col: Color, radius: int, border: int, shadow: Vector2) -> Panel:
	var pn := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	if border > 0:
		sb.set_border_width_all(border)
		sb.border_color = INK
	if shadow != Vector2.ZERO:
		sb.shadow_color = INK
		sb.shadow_size = 1
		sb.shadow_offset = shadow
	pn.add_theme_stylebox_override("panel", sb)
	pn.position = pos
	pn.size = sz
	pn.pivot_offset = sz / 2.0
	vp.add_child(pn)
	return pn

func _text(vp: SubViewport, s: String, f: Font, fs: int, col: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = s
	l.position = pos
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	vp.add_child(l)
	return l

## Outlined tag; returns its width.
func _tag(vp: SubViewport, s: String, pos: Vector2, col: Color, fs: int, shadow: Vector2 = Vector2.ZERO) -> float:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = INK
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(14)
	sb.anti_aliasing = true
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	if shadow != Vector2.ZERO:
		sb.shadow_color = INK
		sb.shadow_size = 1
		sb.shadow_offset = shadow
	pc.add_theme_stylebox_override("panel", sb)
	pc.position = pos
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font", tm.font_mono)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", INK)
	pc.add_child(l)
	vp.add_child(pc)
	return pc.get_combined_minimum_size().x

func _save(vp: SubViewport, path: String, opaque: bool) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8 if opaque else Image.FORMAT_RGBA8)
	img.save_png(path)
