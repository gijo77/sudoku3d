extends Control
## Play Store promo video (about 20 s, portrait). Plays real game scenes with
## auto-solving tiles and a slowly orbiting board, with Butter Pop captions.
## Record (needs a window; writes MJPEG AVI that YouTube accepts):
##   scripts_tools/make_promo_video.sh            -> build/promo_sudoku3d.avi
## or directly:
##   godot --path . --resolution 540x960 --write-movie build/promo.avi --fixed-fps 30 \
##     res://scripts_tools/store_art/promo.tscn -- --promo

const INK := Color("111111")
const LIME := Color("C6F36B")
const BUTTER := Color("FFF1CC")

## [Nav params, caption, seconds]
const SEGMENTS := [
	[{"mode": "new", "difficulty": 1}, "Sudoku you can\nturn in 3D", 6.5],
	[{"mode": "killer", "difficulty": 1}, "Killer, Diagonal\nand 6 × 6", 4.5],
	[{"mode": "cube", "difficulty": 0}, "Cube Sudoku:\nsolve every layer", 5.0],
]
const END_SECONDS := 3.5

var _game: Node
var _caption: Label
var _caption_box: PanelContainer
var _t := 0.0
var _next_place := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# no tutorials or saved settings changes during the recording
	Settings.tutorials_seen = ["classic", "cube", "killer", "diagonal", "mini"]
	Settings.mistake_limit = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_caption_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = LIME
	sb.set_corner_radius_all(40)
	sb.set_border_width_all(8)
	sb.border_color = INK
	sb.shadow_color = INK
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(12, 12)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 22
	sb.content_margin_bottom = 26
	_caption_box.add_theme_stylebox_override("panel", sb)
	_caption_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override("font", ThemeManager.font_head)
	_caption.add_theme_font_size_override("font_size", 74)
	_caption.add_theme_color_override("font_color", INK)
	_caption_box.add_child(_caption)
	layer.add_child(_caption_box)
	_run()

func _run() -> void:
	for seg in SEGMENTS:
		_show_game(seg[0], seg[1])
		await get_tree().create_timer(seg[2]).timeout
	_end_card()
	await get_tree().create_timer(END_SECONDS).timeout
	get_tree().quit()

func _show_game(params: Dictionary, caption: String) -> void:
	if _game:
		_game.queue_free()
	Nav.params = params
	_game = load("res://scenes/game_3d.tscn").instantiate()
	add_child(_game)
	move_child(_game, 0)
	_set_caption(caption)
	_next_place = 0.9

func _set_caption(text: String) -> void:
	_caption.text = text
	_caption_box.reset_size()
	var vp := get_viewport_rect().size
	_caption_box.position = Vector2((vp.x - _caption_box.size.x) / 2.0, vp.y * 0.205 - _caption_box.size.y / 2.0)
	_caption_box.scale = Vector2(0.6, 0.6)
	_caption_box.pivot_offset = _caption_box.size / 2.0
	var tw := create_tween()
	tw.tween_property(_caption_box, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_t += delta
	if _game == null or not is_instance_valid(_game) or _game.model == null:
		return
	if _game.use_3d and _game.view and _game.view.rig:
		_game.view.rig.yaw += delta * 9.0
		_game.view.rig._apply()
	_next_place -= delta
	if _next_place <= 0.0:
		_next_place = 0.32
		_place_one()

## Selects an empty cell and places its correct digit, like a player would.
func _place_one() -> void:
	var m = _game.model
	var empty := []
	for i in m.cells:
		if m.grid[i] == 0:
			empty.append(i)
	if empty.size() <= 3:
		return
	var idx: int = empty[(int(_t * 7919.0)) % empty.size()]
	_game._on_cell_tapped(idx)
	_game._on_digit(m.solution[idx])

func _end_card() -> void:
	if _game:
		_game.queue_free()
		_game = null
	_caption_box.visible = false
	var bg := ColorRect.new()
	bg.color = BUTTER
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 40)
	add_child(v)
	# rounded app icon with the Butter Pop ink outline and hard shadow
	var holder := CenterContainer.new()
	v.add_child(holder)
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(420, 420)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color.WHITE
	fsb.set_corner_radius_all(96)
	fsb.shadow_color = INK
	fsb.shadow_size = 1
	fsb.shadow_offset = Vector2(16, 16)
	frame.add_theme_stylebox_override("panel", fsb)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	holder.add_child(frame)
	var icon := TextureRect.new()
	icon.texture = load("res://store/icon_512.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.size = Vector2(420, 420)
	frame.add_child(icon)
	var ring := Panel.new()
	ring.size = Vector2(420, 420)
	var rsb := StyleBoxFlat.new()
	rsb.draw_center = false
	rsb.set_corner_radius_all(96)
	rsb.set_border_width_all(10)
	rsb.border_color = INK
	ring.add_theme_stylebox_override("panel", rsb)
	frame.add_child(ring)
	for t in [["SUDOKU 3D", 150, INK], ["Classic · Cube · Killer · Daily", 46, INK], ["Free · Offline · No ads", 46, Color("C23A17")]]:
		var l := Label.new()
		l.text = t[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", ThemeManager.font_head)
		l.add_theme_font_size_override("font_size", t[1])
		l.add_theme_color_override("font_color", t[2])
		v.add_child(l)
