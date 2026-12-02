extends Control
## Thin glowing progress bar. `back_frac` >= 0 draws a second fill on top
## (e.g. XP before a win, under the amber XP after it).

var frac := 0.0:
	set(v):
		frac = v
		queue_redraw()
var color := Color.WHITE
var back_frac := -1.0
var back_color := Color.WHITE

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _pill(rect: Rect2, col: Color, r: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(r))
	sb.anti_aliasing = true
	draw_style_box(sb, rect)

func _draw() -> void:
	if ThemeManager.is_pop():
		_draw_pop()
		return
	var h := size.y
	var r := h / 2.0
	_pill(Rect2(Vector2.ZERO, size), Color(ThemeManager.palette["line"], 0.16), r)
	var f := clampf(frac, 0.0, 1.0)
	if f > 0.0:
		_pill(Rect2(-3, -5, size.x * f + 6, h + 10), Color(color, 0.22), r + 5)
		_pill(Rect2(0, 0, maxf(size.x * f, h), h), color, r)
	if back_frac > 0.0:
		_pill(Rect2(0, 0, maxf(size.x * clampf(back_frac, 0.0, 1.0), h), h), back_color, r)

## Butter Pop: square-ended track with an ink outline and a flat fill.
func _draw_pop() -> void:
	var p: Dictionary = ThemeManager.palette
	var bw := clampf(size.y * 0.25, 3.0, 6.0)
	var r := minf(size.y / 2.0, 12.0)
	var track := StyleBoxFlat.new()
	track.bg_color = p["panel"]
	track.set_corner_radius_all(int(r))
	track.set_border_width_all(int(bw))
	track.border_color = p["line"]
	var inner := Rect2(Vector2(bw, bw), size - Vector2(bw, bw) * 2.0)
	draw_style_box(track, Rect2(Vector2.ZERO, size))
	var fills := [[clampf(frac, 0.0, 1.0), color]]
	if back_frac > 0.0:
		fills.append([clampf(back_frac, 0.0, 1.0), back_color])
	for f in fills:
		if f[0] > 0.0:
			var sb := StyleBoxFlat.new()
			sb.bg_color = f[1]
			sb.set_corner_radius_all(int(maxf(0.0, r - bw)))
			draw_style_box(sb, Rect2(inner.position, Vector2(inner.size.x * f[0], inner.size.y)))
