extends Node
## Renders the Neon Lattice store art with the in-game drawing code:
##   icon_512.png            512 x 512   (Play Store / Play Games game icon)
##   feature_graphic_1024x500.png  1024 x 500, no alpha (Play Store / Play Games feature graphic)
## Run (needs a window, not --headless):
##   godot --path . res://scripts_tools/store_art/render_store_art.tscn -- <out_dir>

const Lattice := preload("res://scripts/ui/lattice.gd")
const IsoArt := preload("res://scripts/ui/iso_art.gd")

var tm: Node

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://store_art"
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	tm = ThemeManager
	tm.palette = tm.PALETTES["dark"]
	var p: Dictionary = tm.palette

	# --- Icon ---------------------------------------------------------------
	var vp := _viewport(Vector2i(512, 512))
	var bg := _lattice(vp, Vector2(512, 512))
	bg.add_glow(Vector2(0.5, 0.55), 300.0, Color(p["accent"], 0.42))
	bg.add_glow(Vector2(0.15, 0.1), 260.0, Color(p["accent2"], 0.22))
	var logo: Control = IsoArt.make("logo", 492, 360)
	logo.position = Vector2(10, 86)
	logo.size = Vector2(492, 360)
	vp.add_child(logo)
	await _save(vp, out.path_join("icon_512.png"), false)
	vp.queue_free()

	# --- Feature graphic ----------------------------------------------------
	vp = _viewport(Vector2i(1024, 500))
	bg = _lattice(vp, Vector2(1024, 500))
	bg.add_glow(Vector2(0.79, 0.55), 380.0, Color(p["accent"], 0.26))
	bg.add_glow(Vector2(0.05, 0.0), 420.0, Color(p["accent2"], 0.20))
	bg.add_glow(Vector2(0.98, 1.0), 260.0, Color(p["accent2"], 0.16))
	var art: Control = IsoArt.make("logo", 400, 294)
	art.position = Vector2(604, 108)
	art.size = Vector2(400, 294)
	vp.add_child(art)
	_text(vp, "CLASSIC  ·  CUBE  ·  DAILY", tm.font_mono, 22, p["accent"], Vector2(64, 108))
	_text(vp, "Sudoku 3D", tm.font_head, 104, p["text"], Vector2(58, 140))
	_text(vp, "Classic 9×9 and 3D Cube puzzles", tm.font_body, 32, p["text"], Vector2(64, 282))
	var x := 64.0
	for chip in ["OFFLINE", "NO ADS", "FREE"]:
		x += _chip(vp, chip, Vector2(x, 352), p) + 14.0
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

func _lattice(vp: SubViewport, sz: Vector2) -> Control:
	var l: Control = Lattice.new()
	l.size = sz
	vp.add_child(l)
	return l

func _text(vp: SubViewport, s: String, f: Font, fs: int, col: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = s
	l.position = pos
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	vp.add_child(l)
	return l

func _chip(vp: SubViewport, s: String, pos: Vector2, p: Dictionary) -> float:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(p["accent"], 0.10)
	sb.border_color = Color(p["accent"], 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(26)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)
	pc.position = pos
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font", tm.font_mono)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", p["accent"])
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
