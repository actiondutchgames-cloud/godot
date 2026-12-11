class_name LocalizedLabel
extends Label
## A label that shows a localization key's text (LocalizationDB) and updates
## itself when the language changes. Use it for fixed text such as titles and
## stat names; set key in the Inspector or from code.

## The text's key, e.g. &"ui.inventory.title".
@export var key: StringName = &"":
	set(value):
		key = value
		_update_text()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_update_text()


func _update_text() -> void:
	text = LocalizationDB.localize(key)
