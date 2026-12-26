extends Control
## Screen background for the Neon Lattice look: a faint square grid plus an
## optional soft radial glow (e.g. behind the logo or the XP total).

const STEP := 72.0

var glows: Array = []   # [{"pos": Vector2 (0..1 of size), "radius": float, "color": Color}]
var _tex_cache := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

## Adds a glow centred at `pos` (fractions of the screen size).
func add_glow(pos: Vector2, radius: float, color: Color) -> void:
	glows.append({"pos": pos, "radius": radius, "color": color})
	queue_redraw()

func _draw() -> void:
	var p: Dictionary = ThemeManager.palette
	draw_rect(Rect2(Vector2.ZERO, size), p["bg"])
	if ThemeManager.is_glaze():
		_draw_cosmos()
		return
	if ThemeManager.is_pop():
		return   # Butter Pop: flat ground, no grid or glows
	for g in glows:
		var r: float = g["radius"]
		var c: Vector2 = size * Vector2(g["pos"])
		draw_texture_rect(_glow_tex(g["color"]), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)
	var line := Color(p["line"], 0.06 if ThemeManager.is_light() else 0.07)
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), line, 2.0)
		x += STEP
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), line, 2.0)
		y += STEP

func _glow_tex(color: Color) -> Texture2D:
	var key := color.to_html()
	if _tex_cache.has(key):
		return _tex_cache[key]
	var grad := Gradient.new()
	grad.set_color(0, color)
	grad.set_color(1, Color(color, 0.0))
	grad.add_point(0.45, Color(color, color.a * 0.45))
	var t := GradientTexture2D.new()
	t.gradient = grad
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	_tex_cache[key] = t
	return t

## Glaze "Cosmos" ground: a violet nebula glow at the top and bottom corner and
## a fixed field of small stars (seeded, so it never flickers between frames).
func _draw_cosmos() -> void:
	var w := size.x
	var top := w * 1.1
	draw_texture_rect(_glow_tex(Color("3A1F7A", 0.95)), Rect2(Vector2(w * 0.5 - top, -top * 0.95), Vector2(top, top) * 2.0), false)
	var low := w * 0.75
	draw_texture_rect(_glow_tex(Color("A35FD8", 0.26)), Rect2(Vector2(w * 0.85 - low, size.y - low * 0.7), Vector2(low, low) * 2.0), false)
	for g in glows:
		var r: float = g["radius"]
		var c: Vector2 = size * Vector2(g["pos"])
		draw_texture_rect(_glow_tex(g["color"]), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 108
	var n := int(size.x * size.y / 26000.0)
	for i in n:
		var pos := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var tint: Color = [Color.WHITE, Color("FFECBE"), Color("D6C4FF")][rng.randi() % 3]
		var r := rng.randf_range(1.2, 3.2)
		draw_circle(pos, r, Color(tint, rng.randf_range(0.35, 0.9)))
