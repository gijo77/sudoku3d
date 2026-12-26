extends Node
## User settings persisted in user://settings.cfg (ConfigFile). Autoload "Settings".
## Change values with set_value() so they are saved and `changed` is emitted.

signal changed

const PATH := "user://settings.cfg"

var sound := true
var music := true
var vibration := true
var theme_name := "cosmos"         # see ThemeManager.PALETTES
var highlight_peers := true        # row / column / box
var highlight_same := true         # same digit
var quality_high := true           # shadows + anti-aliasing (turn off for slow phones)
var mistake_limit := true          # 3 lives; off = relaxed, unlimited mistakes
var large_text := false            # bigger UI text and board notes
var left_handed := false           # mirrors the HUD and action row
var tutorials_seen := []           # tutorial ids already shown ("classic", "cube", ...)
var review_state := 0              # in-app review prompt: 0 not asked, 1 later, 2 done
var language := ""                 # "" = follow the device
## Bumped when the default look changes; older saves are moved to it once.
const LOOK_VERSION := 3
var look := LOOK_VERSION

const KEYS := ["sound", "music", "vibration", "theme_name", "highlight_peers", "highlight_same", "quality_high", "look",
	"mistake_limit", "large_text", "left_handed", "tutorials_seen", "review_state", "language"]

func _ready() -> void:
	apply_language()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k in KEYS:
			set(k, cfg.get_value("settings", k, get(k)))
		look = int(cfg.get_value("settings", "look", 1))
		apply_language()
		if look < LOOK_VERSION:
			# v1.6.0: the Glaze "Cosmos" redesign becomes the look for everyone once.
			theme_name = "cosmos"
			set_value("look", LOOK_VERSION)

## Languages with in-game translations ("" follows the device).
const LANGUAGES := [["", "Device"], ["en", "English"], ["es", "Español"], ["pt", "Português"], ["de", "Deutsch"],
	["fr", "Français"], ["it", "Italiano"], ["id", "Indonesia"]]

func apply_language() -> void:
	TranslationServer.set_locale(language if language != "" else OS.get_locale_language())
	var args := OS.get_cmdline_user_args()   # screenshots: -- --lang de
	var i := args.find("--lang")
	if i >= 0 and i + 1 < args.size():
		TranslationServer.set_locale(args[i + 1])

func set_value(key: String, value) -> void:
	set(key, value)
	var cfg := ConfigFile.new()
	for k in KEYS:
		cfg.set_value("settings", k, get(k))
	cfg.save(PATH)
	changed.emit()

## Marks a one-time tutorial as shown. Returns true the first time.
func first_time(id: String) -> bool:
	if id in tutorials_seen:
		return false
	var a: Array = tutorials_seen.duplicate()
	a.append(id)
	set_value("tutorials_seen", a)
	return true
