extends Node
signal changed
const PATH := "user://horde_settings.cfg"
var path := PATH
var language := "en"
var master := 0.8
var sfx := 0.8
var bgm := 0.7
var shake := true
var hitstop := true
var intensity := 1
var quality := 1
func _ready() -> void:
	language = "ja" if OS.get_locale().begins_with("ja") else "en"
	load_settings()
	apply()
func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	var saved_language: String = config.get_value("settings", "language", language)
	language = saved_language if saved_language in ["en", "ja"] else language
	master = clampf(float(config.get_value("settings", "master", master)), 0.0, 1.0)
	sfx = clampf(float(config.get_value("settings", "sfx", sfx)), 0.0, 1.0)
	bgm = clampf(float(config.get_value("settings", "bgm", bgm)), 0.0, 1.0)
	shake = bool(config.get_value("settings", "shake", shake))
	hitstop = bool(config.get_value("settings", "hitstop", hitstop))
	intensity = clampi(int(config.get_value("settings", "intensity", intensity)), 0, 2)
	quality = clampi(int(config.get_value("settings", "quality", quality)), 0, 2)
func apply() -> void:
	TranslationServer.set_locale(language)
	AudioServer.set_bus_volume_linear(0, master)
	var index := AudioServer.get_bus_index("SFX")
	if index >= 0:
		AudioServer.set_bus_volume_linear(index, sfx)
	index = AudioServer.get_bus_index("BGM")
	if index >= 0:
		AudioServer.set_bus_volume_linear(index, bgm)
	changed.emit()
func save_settings() -> void:
	var config := ConfigFile.new()
	for key in ["language", "master", "sfx", "bgm", "shake", "quality", "hitstop", "intensity"]:
		config.set_value("settings", key, get(key))
	var error := config.save(path)
	if error != OK:
		push_warning("Settings could not be saved: %s" % error_string(error))
