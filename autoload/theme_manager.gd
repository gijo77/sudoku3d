extends Node
## Colour palettes, fonts and the shared UI Theme. Autoload "ThemeManager".
## Applies the palette named in Settings.theme_name to the whole UI.
##
## Looks: "Butter Pop" (style "pop", the default: flat colour, thick ink outlines,
## hard offset shadows) and "Neon Lattice" - a deep ground, glass panels with a thin hairline and
## glow that carries meaning: accent = focus / action, accent2 = related / notes,
## reward = XP and medals, wrong = errors.

signal theme_changed

## Each palette: UI colours (bg, panel, line, text, dim, accent, ink, accent2,
## reward) + 3D board colours (tile, peer, same, sel, plate, given, player,
## wrong, note). `ink` is the text colour on an accent fill.
const PALETTES := {
	# Glaze "Cosmos" (default since 1.6.0): moonstone tiles in a night sky, gold
	# for focus and action, chakra colours for meaning. Soft rim, deep drop edge.
	"cosmos": {"label": "Cosmos", "style": "pop", "glaze": true, "bg": Color("160F3D"), "panel": Color("2A1E68"), "line": Color(1, 1, 1, 0.13), "text": Color("F5F1FF"), "dim": Color("C6BBF2"),
		"accent": Color("FFC145"), "ink": Color("1A1240"), "accent2": Color("8FD0FF"), "reward": Color("FF9A4D"),
		"action": Color("FFC145"), "action_ink": Color("1A1240"), "shadow": Color("07051A"),
		"tile": Color("FBF9FF"), "peer": Color("E4DCFF"), "same": Color("FFE3A0"), "sel": Color("FFC145"), "plate": Color("0A0720"),
		"given": Color("1A1240"), "player": Color("5B4FD6"), "wrong": Color("E0393E"), "note": Color("6E6496"),
		"swatch": Color("1E1452"), "swatch_ink": Color("FFC145")},
	"pop": {"label": "Butter", "style": "pop", "bg": Color("FFF1CC"), "panel": Color("FFFFFF"), "line": Color("111111"), "text": Color("111111"), "dim": Color("4A4636"),
		"accent": Color("111111"), "ink": Color("C6F36B"), "accent2": Color("2B4BFF"), "reward": Color("C23A17"),
		"action": Color("C6F36B"), "action_ink": Color("111111"), "shadow": Color("111111"),
		"tile": Color("FFFDF5"), "peer": Color("FFE58A"), "same": Color("8FD3FF"), "sel": Color("111111"), "plate": Color("111111"),
		"given": Color("111111"), "player": Color("2B4BFF"), "wrong": Color("C8301A"), "note": Color("6B6553"),
		"swatch": Color("FFF1CC"), "swatch_ink": Color("111111")},
	"pop_dark": {"label": "Midnight", "style": "pop", "bg": Color("121212"), "panel": Color("1E1E1E"), "line": Color("F5EEDC"), "text": Color("F5EEDC"), "dim": Color("CFC8B6"),
		"accent": Color("C6F36B"), "ink": Color("121212"), "accent2": Color("7CC8FF"), "reward": Color("FF8A3D"),
		"action": Color("C6F36B"), "action_ink": Color("121212"), "shadow": Color("C6F36B"),
		"tile": Color("1E1E1E"), "peer": Color("2E2B26"), "same": Color("26405A"), "sel": Color("C6F36B"), "plate": Color("F5EEDC"),
		"given": Color("F5EEDC"), "player": Color("7CC8FF"), "wrong": Color("FF7AC6"), "note": Color("CFC8B6"),
		"swatch": Color("121212"), "swatch_ink": Color("C6F36B")},
	# Colour-blind safe (Okabe-Ito hues): blue player digits vs vermilion mistakes,
	# yellow / pale-blue highlights that stay apart for red-green colour blindness.
	"pop_cb": {"label": "Clear", "style": "pop", "bg": Color("F7F7F2"), "panel": Color("FFFFFF"), "line": Color("000000"), "text": Color("000000"), "dim": Color("3A3A3A"),
		"accent": Color("000000"), "ink": Color("F0E442"), "accent2": Color("0072B2"), "reward": Color("D55E00"),
		"action": Color("F0E442"), "action_ink": Color("000000"), "shadow": Color("000000"),
		"tile": Color("FFFFFF"), "peer": Color("FFF3B0"), "same": Color("BFE3F7"), "sel": Color("000000"), "plate": Color("000000"),
		"given": Color("000000"), "player": Color("0072B2"), "wrong": Color("D55E00"), "note": Color("4A4A4A"),
		"swatch": Color("F0E442"), "swatch_ink": Color("000000")},
	"light": {"label": "Light", "swatch": Color("E9EEFA"), "swatch_ink": Color("2457D6"), "bg": Color("EEF2FB"), "panel": Color("FFFFFF"), "line": Color("2457D6"), "text": Color("101631"), "dim": Color("56607F"),
		"accent": Color("2457D6"), "ink": Color("FFFFFF"), "accent2": Color("7A5CFF"), "reward": Color("B86E00"),
		"tile": Color("FFFFFF"), "peer": Color("DCE6FB"), "same": Color("CFC4FF"), "sel": Color("2457D6"), "plate": Color("C9D3EC"),
		"given": Color("101631"), "player": Color("2457D6"), "wrong": Color("D61F45"), "note": Color("56607F")},
	"dark": {"label": "Dark", "swatch": Color("3EE6FF"), "swatch_ink": Color("04121A"), "bg": Color("060A17"), "panel": Color("111A38"), "line": Color("82A5FF"), "text": Color("E8EEFF"), "dim": Color("8C9BC7"),
		"accent": Color("3EE6FF"), "ink": Color("04121A"), "accent2": Color("9B8CFF"), "reward": Color("FFB547"),
		"tile": Color("15224A"), "peer": Color("1A3A63"), "same": Color("3B3478"), "sel": Color("3EE6FF"), "plate": Color("0B1330"),
		"given": Color("E8EEFF"), "player": Color("3EE6FF"), "wrong": Color("FF5C7A"), "note": Color("8C9BC7")},
	"ocean": {"label": "Ocean", "swatch": Color("21C7D9"), "swatch_ink": Color("03252B"), "bg": Color("04161F"), "panel": Color("0B2A36"), "line": Color("6FD6E6"), "text": Color("E4F8FB"), "dim": Color("86AEB8"),
		"accent": Color("21C7D9"), "ink": Color("03252B"), "accent2": Color("5BA8FF"), "reward": Color("FFC15E"),
		"tile": Color("0F3442"), "peer": Color("15485A"), "same": Color("1F3F78"), "sel": Color("21C7D9"), "plate": Color("06202B"),
		"given": Color("E4F8FB"), "player": Color("21C7D9"), "wrong": Color("FF6B7F"), "note": Color("86AEB8")},
	"forest": {"label": "Forest", "swatch": Color("4BE3A0"), "swatch_ink": Color("06281A"), "bg": Color("04140E"), "panel": Color("0C2B1F"), "line": Color("7FE3B5"), "text": Color("E6FBEF"), "dim": Color("8DB5A0"),
		"accent": Color("4BE3A0"), "ink": Color("06281A"), "accent2": Color("C6F25A"), "reward": Color("FFC15E"),
		"tile": Color("10362A"), "peer": Color("164A39"), "same": Color("3C4F1C"), "sel": Color("4BE3A0"), "plate": Color("07211A"),
		"given": Color("E6FBEF"), "player": Color("4BE3A0"), "wrong": Color("FF6B7F"), "note": Color("8DB5A0")},
	"sunset": {"label": "Sunset", "swatch": Color("FF8A4C"), "swatch_ink": Color("2E1206"), "bg": Color("180A10"), "panel": Color("33141F"), "line": Color("FFA27A"), "text": Color("FFEDE6"), "dim": Color("C39A90"),
		"accent": Color("FF8A4C"), "ink": Color("2E1206"), "accent2": Color("FF5C9A"), "reward": Color("FFC15E"),
		"tile": Color("3A1822"), "peer": Color("4E2027"), "same": Color("5A1F3E"), "sel": Color("FF8A4C"), "plate": Color("220C14"),
		"given": Color("FFEDE6"), "player": Color("FF8A4C"), "wrong": Color("FF5C7A"), "note": Color("C39A90")},
}

## Optional bundled fonts (SIL OFL). When a file is missing the engine font is
## used, embolded / spaced to approximate the design.
const FONT_FILES := {
	"head": "res://assets/fonts/BricolageGrotesque.ttf",
	"body": "res://assets/fonts/Figtree.ttf",
	"mono": "res://assets/fonts/BricolageGrotesque.ttf",
}
## Glaze look: Bricolage Grotesque for display, digits and HUD; Figtree for text.
const GLAZE_HEAD := "res://assets/fonts/BricolageGrotesque.ttf"
const GLAZE_BODY := "res://assets/fonts/Figtree.ttf"

## The seven chakra colours, root to crown (decor, mode tiles, level pips).
const CHAKRA := [Color("E0393E"), Color("F2853A"), Color("F7C948"), Color("3FB57A"), Color("39A8E8"), Color("6A5CF0"), Color("B26BE8")]

var palette: Dictionary = PALETTES["cosmos"]
var theme := Theme.new()
var font_head: FontVariation
var font_body: FontVariation
var font_mono: FontVariation

func _ready() -> void:
	_load_fonts()
	Settings.changed.connect(apply)
	apply()

func apply() -> void:
	palette = PALETTES.get(Settings.theme_name, PALETTES["cosmos"])
	_apply_fonts()
	_build_theme()
	get_tree().root.theme = theme
	RenderingServer.set_default_clear_color(palette["bg"])
	theme_changed.emit()

## Colour of the glass "bay" the 3D board sits in (panel over background).
func bay_color() -> Color:
	if is_pop():
		return palette["panel"]
	return palette["bg"].lerp(palette["panel"], 0.6)

## "Butter Pop" look: flat fills, thick ink borders and hard offset shadows.
func is_pop() -> bool:
	return palette.get("style", "") == "pop"

## Glaze look (Cosmos): the pop layout with a soft rim instead of an ink
## outline and a deep downward drop edge instead of a diagonal hard shadow.
func is_glaze() -> bool:
	return palette.get("glaze", false)

## Pop border width and shadow offset (viewport units, about 3 pt and 4 pt).
const POP_BORDER := 8
const POP_SHADOW := 11

## Primary call-to-action colour and the text on it.
func action_color() -> Color:
	return palette.get("action", palette["accent"])

func action_ink() -> Color:
	return palette.get("action_ink", palette["ink"])

## A light tint of `c` for a panel fill. Neon: translucent. Pop: opaque, so the
## hard shadow never shows through (ink-coloured tints turn lime).
func tint(c: Color, alpha: float) -> Color:
	if not is_pop():
		return Color(c, alpha)
	if c.is_equal_approx(palette["accent"]):
		c = action_color()
	return palette["panel"].lerp(Color(c, 1.0), clampf(alpha * 3.0, 0.15, 0.9))

func _pop(b: StyleBoxFlat, shadow: bool = true) -> void:
	if is_glaze():
		b.set_border_width_all(3)
		b.border_color = palette["line"]
		b.shadow_size = 0
		b.shadow_offset = Vector2.ZERO
		if shadow:
			b.shadow_color = palette["shadow"]
			b.shadow_size = 1
			b.shadow_offset = Vector2(0, 12)
		return
	b.set_border_width_all(POP_BORDER)
	b.border_color = palette["line"]
	b.shadow_size = 0
	b.shadow_offset = Vector2.ZERO
	if shadow:
		b.shadow_color = palette.get("shadow", palette["line"])
		b.shadow_size = 1
		b.shadow_offset = Vector2(POP_SHADOW, POP_SHADOW)

func is_light() -> bool:
	return palette["bg"].get_luminance() > 0.5

func _load_fonts() -> void:
	font_head = _variant("head", 650, 0.55, 0)
	font_body = _variant("body", 400, 0.0, 0)
	font_mono = _variant("mono", 600, 0.35, 2)

## Every look uses the two Glaze fonts (1.6.0); only weights and spacing differ.
func _apply_fonts() -> void:
	var ts := TextServerManager.get_primary_interface()
	var pop := is_pop()
	var glaze := is_glaze() and ResourceLoader.exists(GLAZE_HEAD) and ResourceLoader.exists(GLAZE_BODY)
	var head_path: String = GLAZE_HEAD if glaze else FONT_FILES["head"]
	var body_path: String = GLAZE_BODY if glaze else FONT_FILES["body"]
	if ResourceLoader.exists(head_path):
		font_head.base_font = load(head_path)
	if ResourceLoader.exists(body_path):
		font_body.base_font = load(body_path)
		font_body.variation_opentype = {ts.name_to_tag("wght"): 480 if glaze else 400}
	if glaze:
		font_head.variation_opentype = {ts.name_to_tag("wght"): 760, ts.name_to_tag("opsz"): 48}
		font_head.spacing_glyph = 0
		font_mono.base_font = load(GLAZE_HEAD)
		font_mono.variation_opentype = {ts.name_to_tag("wght"): 700, ts.name_to_tag("opsz"): 14}
		font_mono.spacing_glyph = 2
		return
	font_head.spacing_glyph = 0
	if ResourceLoader.exists(FONT_FILES["head"]):
		font_head.variation_opentype = {ts.name_to_tag("wght"): 720 if pop else 650}
	var mono_path: String = FONT_FILES["head"] if pop else FONT_FILES["mono"]
	if ResourceLoader.exists(mono_path):
		font_mono.base_font = load(mono_path)
		font_mono.variation_opentype = {ts.name_to_tag("wght"): 700 if pop else 600}
		font_mono.spacing_glyph = 1 if pop else 2

func _variant(kind: String, weight: int, fallback_bold: float, spacing: int) -> FontVariation:
	var v := FontVariation.new()
	var path: String = FONT_FILES[kind]
	if ResourceLoader.exists(path):
		v.base_font = load(path)
		var ts := TextServerManager.get_primary_interface()
		v.variation_opentype = {ts.name_to_tag("wght"): weight}
	else:
		v.base_font = ThemeDB.fallback_font
		v.variation_embolden = fallback_bold
	v.spacing_glyph = spacing
	return v

# --- Style boxes -------------------------------------------------------------

## Glass panel: translucent panel colour, 2 px hairline border, optional glow.
func glass(radius: int = 52, margin: int = 40, border: Color = Color(0, 0, 0, 0), glow: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	var p: Color = palette["panel"]
	b.bg_color = Color(p, 0.94 if is_light() else 0.80)
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(margin)
	b.set_border_width_all(2)
	b.border_color = border if border.a > 0.0 else Color(palette["line"], 0.22)
	b.anti_aliasing = true
	if is_pop():
		b.bg_color = palette["panel"]
		if border.a >= 0.6:
			var tint := Color(border, 1.0)
			if tint.is_equal_approx(palette["accent"]):
				tint = action_color()   # "focused" = lime, not grey
				b.bg_color = palette["panel"].lerp(tint, 0.85)
			else:
				b.bg_color = palette["panel"].lerp(tint, 0.3)
		_pop(b)
		return b
	if glow.a > 0.0:
		b.shadow_color = glow
		b.shadow_size = 22
	elif is_light():
		b.shadow_color = Color(0.1, 0.15, 0.35, 0.10)
		b.shadow_size = 14
		b.shadow_offset = Vector2(0, 6)
	return b

## Solid fill (primary buttons, selected states). `glow` adds a soft halo in the same colour.
func fill(color: Color, radius: int = 44, margin: int = 24, glow: bool = true) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(margin)
	b.anti_aliasing = true
	if is_pop():
		_pop(b, glow)
		return b
	if glow:
		b.shadow_color = Color(color, 0.42)
		b.shadow_size = 24
	return b

## Kept for older call sites: a filled box (raised = glow).
func make_box(color: Color, radius: int = 28, margin: int = 16, raised: bool = true) -> StyleBoxFlat:
	return fill(color, radius, margin, raised)

## Applies the primary (accent fill) look to a button.
func style_primary(b: Button) -> void:
	var a: Color = action_color()
	b.add_theme_stylebox_override("normal", fill(a, 44))
	b.add_theme_stylebox_override("hover", fill(a.lightened(0.1), 44))
	b.add_theme_stylebox_override("pressed", fill(a.darkened(0.15), 44, 24, false))
	b.add_theme_stylebox_override("hover_pressed", fill(a.darkened(0.15), 44, 24, false))
	b.add_theme_stylebox_override("disabled", fill(Color(a, 0.35), 44, 24, false))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(c, action_ink())
	b.add_theme_font_override("font", font_head)

func _build_theme() -> void:
	var t := Theme.new()
	var text: Color = palette["text"]
	t.default_font = font_body
	t.set_color("font_color", "Label", text)
	t.set_font_size("font_size", "Label", 38)
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, glass(44, 24))
		t.set_stylebox("hover", type, glass(44, 24, Color(palette["accent"], 0.45)))
		var pr := glass(44, 24, Color(palette["accent"], 0.8))
		if is_pop():
			pr.bg_color = palette["panel"].lerp(action_color(), 0.5)
			_pop(pr, false)
		t.set_stylebox("pressed", type, pr)
		t.set_stylebox("hover_pressed", type, pr)
		var dis := glass(44, 24)
		dis.bg_color = Color(dis.bg_color, 0.4)
		if is_pop():
			# opaque so the hard shadow can't show through; flat = not pressable
			dis.bg_color = palette["bg"].lerp(palette["panel"], 0.5)
			_pop(dis, false)
			dis.border_color = Color(palette["line"], 0.35)
		t.set_stylebox("disabled", type, dis)
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			t.set_color(c, type, text)
		t.set_color("font_disabled_color", type, Color(text, 0.35))
		t.set_font("font", type, font_head)
		t.set_font_size("font_size", type, 42)
	t.set_stylebox("panel", "PanelContainer", glass())
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	theme = t
