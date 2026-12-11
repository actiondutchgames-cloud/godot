class_name GameSettings
extends RefCounted
## Player settings that last between runs (only the language so far), saved
## in user://settings.cfg. Static only: the file is read the first time a
## setting is asked for and written whenever one changes.

const PATH: String = "user://settings.cfg"
const SECTION: String = "game"

static var _file: ConfigFile = null


## Returns a saved setting, or default if it was never saved.
static func get_value(key: String, default: Variant) -> Variant:
	return _get_file().get_value(SECTION, key, default)


## Saves a setting.
static func set_value(key: String, value: Variant) -> void:
	var file := _get_file()
	file.set_value(SECTION, key, value)
	var error := file.save(PATH)
	if error != OK:
		push_warning("GameSettings: couldn't save %s (error %d)." % [PATH, error])


static func _get_file() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		var error := _file.load(PATH)
		# A missing file (first run) just means nothing is saved yet.
		if error != OK and error != ERR_FILE_NOT_FOUND:
			push_warning("GameSettings: couldn't read %s (error %d); using defaults."
					% [PATH, error])
	return _file
