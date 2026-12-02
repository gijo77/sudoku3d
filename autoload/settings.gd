extends Node
## User settings persisted in user://settings.cfg (ConfigFile). Autoload "Settings".
## Change values with set_value() so they are saved and `changed` is emitted.

signal changed

const PATH := "user://settings.cfg"

var sound := true
var music := true
var vibration := true
var theme_name := "pop"            # see ThemeManager.PALETTES
var highlight_peers := true        # row / column / box
var highlight_same := true         # same digit
var quality_high := true           # shadows + anti-aliasing (turn off for slow phones)
## Bumped when the default look changes; older saves are moved to it once.
const LOOK_VERSION := 2
var look := LOOK_VERSION

const KEYS := ["sound", "music", "vibration", "theme_name", "highlight_peers", "highlight_same", "quality_high", "look"]

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k in KEYS:
			set(k, cfg.get_value("settings", k, get(k)))
		look = int(cfg.get_value("settings", "look", 1))
		if look < LOOK_VERSION:
			# v1.4.0: the Butter Pop redesign becomes the look for everyone once.
			theme_name = "pop"
			set_value("look", LOOK_VERSION)

func set_value(key: String, value) -> void:
	set(key, value)
	var cfg := ConfigFile.new()
	for k in KEYS:
		cfg.set_value("settings", k, get(k))
	cfg.save(PATH)
	changed.emit()
