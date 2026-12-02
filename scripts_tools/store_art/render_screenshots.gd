extends Node
## Composes the Butter Pop Play Store phone screenshots (1080 x 1920, no alpha):
## a bold caption on a coloured ground above a framed in-game render.
## Raw renders (1080 x 1920) come from the game's demo flags, see store/SCREENSHOTS.md.
## Run (needs a window, not --headless):
##   godot --path . res://scripts_tools/store_art/render_screenshots.tscn -- <raw_dir> <out_dir>

const INK := Color("111111")
const CREAM := Color("F5EEDC")
const SLIDES := [
	["game.png", "01_turn_in_3d.png", "Sudoku you can\nturn in 3D", Color("8FD3FF"), INK],
	["cube.png", "02_cube_sudoku.png", "Cube Sudoku:\nsolve every layer", Color("C6F36B"), INK],
	["menu.png", "03_daily_puzzle.png", "A fresh puzzle\nevery day", Color("CDB8FF"), INK],
	["win.png", "04_earn_xp.png", "Earn XP and\nrank up", Color("FF6B4A"), INK],
	["rewards.png", "05_medals.png", "Collect 18\nmedals", Color("FFF1CC"), INK],
	["dark.png", "06_midnight_pop.png", "Midnight Pop\ndark theme", Color("121212"), CREAM],
]
const W := 1080
const H := 1920
const SCALE := 0.74

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var raw_dir: String = args[0]
	var out_dir: String = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	ThemeManager.palette = ThemeManager.PALETTES["pop"]
	ThemeManager._apply_fonts()
	for s in SLIDES:
		var img := Image.load_from_file(raw_dir.path_join(s[0]))
		if img == null:
			push_error("missing " + s[0])
			continue
		var vp := _compose(ImageTexture.create_from_image(img), s[2], s[3], s[4])
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var out := vp.get_texture().get_image()
		out.convert(Image.FORMAT_RGB8)
		out.save_png(out_dir.path_join(s[1]))
		vp.queue_free()
	print("wrote %d screenshots to %s" % [SLIDES.size(), out_dir])
	get_tree().quit()

func _compose(tex: Texture2D, caption: String, ground: Color, text_col: Color) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = ground
	bg.size = Vector2(W, H)
	vp.add_child(bg)

	var l := Label.new()
	l.text = caption
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", ThemeManager.font_head)
	l.add_theme_font_size_override("font_size", 92)
	l.add_theme_constant_override("line_spacing", -8)
	l.add_theme_color_override("font_color", text_col)
	l.position = Vector2(0, 92)
	l.size = Vector2(W, 300)
	vp.add_child(l)

	var sz := Vector2(W, H) * SCALE
	var pos := Vector2((W - sz.x) / 2.0, 430)
	var edge: Color = CREAM if text_col == CREAM else INK
	# hard shadow
	vp.add_child(_panel(pos + Vector2(20, 20), sz, edge, 0, edge))
	# screen, clipped to the rounded frame
	var clip := _panel(pos, sz, Color.WHITE, 0, Color.WHITE)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	vp.add_child(clip)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.size = sz
	clip.add_child(tr)
	# outline on top
	vp.add_child(_panel(pos, sz, Color(0, 0, 0, 0), 11, edge))
	return vp

func _panel(pos: Vector2, sz: Vector2, fill: Color, border: int, border_col: Color) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(58)
	sb.anti_aliasing = true
	if border > 0:
		sb.set_border_width_all(border)
		sb.border_color = border_col
		sb.draw_center = false
	p.add_theme_stylebox_override("panel", sb)
	p.position = pos
	p.size = sz
	return p
