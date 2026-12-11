class_name SettingsPanel
extends PanelContainer
## The settings box: for now one dropdown that picks the game's language
## (LocalizationDB). The language changes as soon as it's picked, so the
## panel and everything open behind it update right away. Used by the pause
## menu; a main menu can use the same scene later.
##
## The box has a fixed size, set in its scene: it never resizes (Items.md →
## "Windows never resize").

## Emitted when the player presses Back.
signal closed

@onready var _language: OptionButton = %Language
@onready var _back: Button = %Back


func _ready() -> void:
	for language: StringName in LocalizationDB.get_languages():
		# Each language is listed in its own name, so anyone can find theirs.
		_language.add_item(LocalizationDB.get_language_name(language))
		_language.set_item_metadata(_language.item_count - 1, language)
	_language.item_selected.connect(_on_language_item_selected)
	_back.pressed.connect(closed.emit)
	visibility_changed.connect(_select_current_language)
	_select_current_language()


## Puts keyboard focus on the dropdown, for players without a mouse.
func focus_first() -> void:
	_language.grab_focus()


## Shows the language the game is in now.
func _select_current_language() -> void:
	var current := LocalizationDB.get_language()
	for index: int in _language.item_count:
		if _language.get_item_metadata(index) == current:
			_language.select(index)
			return


func _on_language_item_selected(index: int) -> void:
	var language: StringName = _language.get_item_metadata(index)
	LocalizationDB.set_language(language)
