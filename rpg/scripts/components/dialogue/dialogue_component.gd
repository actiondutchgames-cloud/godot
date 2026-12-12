class_name DialogueComponent
extends Node
## Component: steps through a conversation one line (page) at a time.
##
## start() opens a conversation on its first page; advance() moves to the next
## page, or ends it after the last one (finished). A conversation can end in
## a choice instead (start()'s choices, such as Accept / Deny): after the last
## page choices_offered is emitted, advance() does nothing, and choose()
## answers (chosen). What a choice leads to is up to the entity, which
## usually start()s the answer's lines, or stop()s.
##
## It only keeps track of where the conversation is: showing the pages and
## choices is up to whatever listens, such as a SpeechBubbleComponent. Lines
## and choices are localization keys.

## Emitted when a conversation starts, before its first page_shown.
signal started
## Emitted for every page, the first one included. has_more is false on the
## last page.
signal page_shown(line_key: StringName, has_more: bool)
## Emitted after the last page when the conversation ends in a choice.
signal choices_offered(choice_keys: Array[StringName])
## Emitted when a choice is picked: its index in the choices.
signal chosen(index: int)
## Emitted when the conversation ends: after its last page, or by stop().
## Not emitted when start() replaces it.
signal finished

## The lines of the conversation going on, or empty when there is none.
var lines: Array[StringName] = []
## Index in lines of the page shown, or -1 when there is no conversation.
var page: int = -1
## The choices the conversation ends in, or empty for none.
var choices: Array[StringName] = []


## Starts a conversation with these lines (localization keys) on its first
## page, replacing any conversation going on. With new_choices it ends in a
## choice between them (localization keys of their labels) instead of ending
## after the last page. Does nothing for no lines.
func start(new_lines: Array[StringName], new_choices: Array[StringName] = []) -> void:
	if new_lines.is_empty():
		return
	lines = new_lines.duplicate()
	choices = new_choices.duplicate()
	page = 0
	started.emit()
	_show_page()


## Moves to the next page, or ends the conversation if this was the last one.
## Does nothing when there is no conversation, or while a choice is waiting
## for an answer.
func advance() -> void:
	if not is_active() or is_choosing():
		return
	if not has_more():
		stop()
		return
	page += 1
	_show_page()


## Ends the conversation now. Does nothing when there is none.
func stop() -> void:
	if not is_active():
		return
	lines = []
	choices = []
	page = -1
	finished.emit()


## Answers the choice waiting: index into choices. Emits chosen; the
## conversation stays open for whoever listens to start() or stop().
func choose(index: int) -> void:
	if not is_choosing() or index < 0 or index >= choices.size():
		return
	choices = []
	chosen.emit(index)


## Returns true while a conversation is going on.
func is_active() -> bool:
	return page >= 0


## Returns true if there is a page after the one shown.
func has_more() -> bool:
	return is_active() and page < lines.size() - 1


## Returns true while the last page is shown and its choices wait for an
## answer.
func is_choosing() -> bool:
	return is_active() and not has_more() and not choices.is_empty()


func _show_page() -> void:
	page_shown.emit(lines[page], has_more())
	if is_choosing():
		choices_offered.emit(choices)
