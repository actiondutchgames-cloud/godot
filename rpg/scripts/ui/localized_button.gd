class_name LocalizedButton
extends Button
## A button whose text (and hover tooltip) come from localization keys
## (LocalizationDB), updated when the language changes.

## The button's text key, e.g. &"ui.pause.resume".
@export var key: StringName = &"":
	set(value):
		key = value
		_update_text()
## The hover tooltip's key. Empty: no tooltip.
@export var tooltip_key: StringName = &"":
	set(value):
		tooltip_key = value
		_update_text()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_update_text()


func _update_text() -> void:
	text = LocalizationDB.localize(key)
	tooltip_text = LocalizationDB.localize(tooltip_key)
