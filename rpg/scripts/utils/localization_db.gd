class_name LocalizationDB
extends RefCounted
## The localization database: turns a text key into the player's language.
## Every piece of player-facing text goes through localize(), so data and
## scripts hold keys (&"item.iron_sword.name"), never the words themselves.
##
## The text lives in CSV tables in data/localization/ (one row per key, one
## column per language). Godot imports each table into one .translation file
## per language; this class loads them into Godot's TranslationServer on first
## use and picks the saved language, English by default. Changing the
## language (set_language()) sends every node NOTIFICATION_TRANSLATION_CHANGED,
## which is how open UI redraws its text. Documentation/Localization.md.
##
## Static only, no autoload: it loads itself the first time it's asked.

## The language the game starts in, and the one a missing translation falls
## back to (Godot's internationalization/locale/fallback, "en" by default).
const DEFAULT_LANGUAGE: StringName = &"en"
## Every language the game ships, by locale code, in the order the settings
## list them. Adding one: a column in every table, then a code here.
const LANGUAGES: Array[StringName] = [&"en", &"fr"]
## The tables in data/localization/, by file name without ".csv".
const TABLES: Array[String] = ["ui", "items", "skills", "gym"]
## Where Godot's importer puts a table's translation for one language.
const TRANSLATION_PATH: String = "res://data/localization/%s.%s.translation"
## Each language's own name for itself ("Français"), shown in the settings.
const LANGUAGE_NAME_KEY: StringName = &"language.name"
## GameSettings key the chosen language is saved under.
const SETTING_LANGUAGE: String = "language"

static var _is_loaded: bool = false
static var _language: StringName = DEFAULT_LANGUAGE
## Language -> its loaded tables. Only languages with at least one table.
static var _translations: Dictionary[StringName, Array] = {}
## Keys already reported missing, so each is reported once.
static var _missing_keys: Dictionary[StringName, bool] = {}


## Returns the text for key in the current language (English if the current
## language doesn't have it). An unknown key comes back as itself, with a
## warning, so it shows up on screen. An empty key gives "".
static func localize(key: StringName) -> String:
	if key.is_empty():
		return ""
	_ensure_loaded()
	var text: String = TranslationServer.translate(key)
	if text == String(key):
		_report_missing(key)
	return text


## Returns the text for key with its {name} placeholders filled from values,
## e.g. localize_format(&"ui.character.level_line", {"level": 3}) ->
## "Level 3". Placeholders keep word order up to each language.
static func localize_format(key: StringName, values: Dictionary) -> String:
	return localize(key).format(values)


## Returns the language the game is shown in, e.g. &"fr".
static func get_language() -> StringName:
	_ensure_loaded()
	return _language


## Returns the languages the player can pick, in LANGUAGES order.
static func get_languages() -> Array[StringName]:
	_ensure_loaded()
	var languages: Array[StringName] = []
	for language: StringName in LANGUAGES:
		if _translations.has(language):
			languages.append(language)
	return languages


## Returns a language's name in that language ("English", "Français"), or its
## code if the tables don't name it.
static func get_language_name(language: StringName) -> String:
	_ensure_loaded()
	for translation: Translation in _translations.get(language, []):
		var language_name: String = translation.get_message(LANGUAGE_NAME_KEY)
		if not language_name.is_empty():
			return language_name
	return String(language)


## Shows the game in another language and remembers the choice. Every node
## gets NOTIFICATION_TRANSLATION_CHANGED and updates its text. Does nothing
## if it's the language already shown.
static func set_language(language: StringName) -> void:
	_ensure_loaded()
	if language == _language:
		return
	if not _translations.has(language):
		push_warning("LocalizationDB: no tables for language '%s'." % language)
		return
	GameSettings.set_value(SETTING_LANGUAGE, String(language))
	_apply_language(language)


## Loads every table once, then starts in the saved language (or English).
static func _ensure_loaded() -> void:
	if _is_loaded:
		return
	# Set first: switching the locale below makes UI call localize() again.
	_is_loaded = true
	for language: StringName in LANGUAGES:
		for table: String in TABLES:
			_load_table(table, language)
	# str(): a hand-edited settings file could hold anything.
	var saved := StringName(str(GameSettings.get_value(SETTING_LANGUAGE, DEFAULT_LANGUAGE)))
	_apply_language(saved if _translations.has(saved) else DEFAULT_LANGUAGE)


static func _load_table(table: String, language: StringName) -> void:
	var path := TRANSLATION_PATH % [table, language]
	if not ResourceLoader.exists(path):
		push_error((
				"LocalizationDB: %s is missing. Open the project in the Godot editor"
				+ " so it imports data/localization/%s.csv.") % [path, table])
		return
	var translation := load(path) as Translation
	if translation == null:
		push_error("LocalizationDB: %s isn't a Translation." % path)
		return
	TranslationServer.add_translation(translation)
	if not _translations.has(language):
		_translations[language] = []
	_translations[language].append(translation)


static func _apply_language(language: StringName) -> void:
	_language = language
	TranslationServer.set_locale(String(language))


static func _report_missing(key: StringName) -> void:
	if _missing_keys.has(key):
		return
	_missing_keys[key] = true
	push_warning("LocalizationDB: no text for key '%s'." % key)
