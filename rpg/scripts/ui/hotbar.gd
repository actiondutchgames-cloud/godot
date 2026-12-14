class_name Hotbar
extends Control
## The hotbar (action bar) along the bottom of the screen, World of Warcraft
## style: a row of slots showing a HotbarComponent's skills.
##
## - Drag a skill from the skill book (SkillScreen) onto a slot to put it
##   there; drag between slots to swap them; drag one off the bar to clear it.
## - Click a slot, or press its key, to use its skill (HotbarComponent.use());
##   it flashes. The keys are read by whoever owns the bar (the Gym's Hud
##   mechanic), which names them with set_key_labels().
## - Hover a slot for the skill's tooltip, above it.
##
## Works while the game is paused behind a window (the Gym pauses while the
## skill book is open), so the node and its slots process always.
##
## The scene is full-screen (for tooltips) with the bar itself in %Bar.

## Sound of a skill put on a slot (Sounds id). Using a skill plays the
## skill's own SkillData.use_sound, where the character is (not here).
const PLACE_SOUND: StringName = &"ui_skill_place"
## Localization key of the tooltip hint.
const HINT_KEY: StringName = &"ui.hotbar.hint"

var _hotbar: HotbarComponent = null
var _slots: Array[SkillSlot] = []
var _tooltip: SkillTooltip
var _hovered_slot: SkillSlot = null

@onready var _row: HBoxContainer = %Row
@onready var _tooltips: Control = %Tooltips


func _ready() -> void:
	_tooltip = SkillTooltip.new()
	_tooltip.hide()
	_tooltips.add_child(_tooltip)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_tooltip()


## Shows a character's hotbar: one slot per HotbarComponent slot, built here
## once.
func show_for(hotbar: HotbarComponent) -> void:
	if _hotbar != null:
		_hotbar.changed.disconnect(_on_hotbar_changed)
		_hotbar.used.disconnect(_on_hotbar_used)
	_hotbar = hotbar
	_hotbar.changed.connect(_on_hotbar_changed)
	_hotbar.used.connect(_on_hotbar_used)
	_build_slots(_hotbar.slot_count)
	for slot: SkillSlot in _slots:
		slot.skill = _hotbar.get_slot(slot.index)
	show()


## Shows each slot's key in its corner: labels[i] on slot i ("1", "-").
func set_key_labels(labels: Array[String]) -> void:
	for slot: SkillSlot in _slots:
		slot.key_text = labels[slot.index] if slot.index < labels.size() else ""


## Makes count slots, reusing the ones already built.
func _build_slots(count: int) -> void:
	while _slots.size() > count:
		var extra: SkillSlot = _slots.pop_back()
		extra.queue_free()
	while _slots.size() < count:
		var slot := SkillSlot.new()
		slot.kind = SkillSlot.Kind.HOTBAR
		slot.index = _slots.size()
		slot.can_accept = _can_accept
		slot.skill_dropped.connect(_on_slot_skill_dropped)
		slot.clicked.connect(_on_slot_clicked)
		slot.dragged_off.connect(_on_slot_dragged_off)
		slot.hover_started.connect(_show_tooltip)
		slot.hover_ended.connect(_on_slot_hover_ended)
		_row.add_child(slot)
		_slots.append(slot)


## Returns true if source's skill may go in target.
func _can_accept(source: SkillSlot, _target: SkillSlot) -> bool:
	return _hotbar != null and _hotbar.can_hold(source.skill)


func _show_tooltip(slot: SkillSlot) -> void:
	_hovered_slot = slot
	if slot.skill == null:
		_tooltip.hide()
		return
	_tooltip.show_skill(slot.skill, "", LocalizationDB.localize(HINT_KEY))
	var rect := slot.get_global_rect()
	_tooltip.place_above(Vector2(rect.get_center().x, rect.position.y),
			_tooltips.get_global_rect())


func _refresh_tooltip() -> void:
	if _hovered_slot != null:
		_show_tooltip(_hovered_slot)


func _hide_tooltip() -> void:
	_hovered_slot = null
	_tooltip.hide()


## A skill dropped on a slot: from another hotbar slot they swap; from the
## skill book it's put there.
func _on_slot_skill_dropped(source: SkillSlot, target: SkillSlot) -> void:
	if source.kind == SkillSlot.Kind.HOTBAR:
		_hotbar.swap(source.index, target.index)
	else:
		_hotbar.set_slot(target.index, source.skill)
	Sounds.play_ui(PLACE_SOUND)
	_refresh_tooltip()


func _on_slot_clicked(slot: SkillSlot) -> void:
	_hotbar.use(slot.index)


func _on_slot_dragged_off(slot: SkillSlot) -> void:
	_hotbar.set_slot(slot.index, null)


func _on_slot_hover_ended(slot: SkillSlot) -> void:
	if slot == _hovered_slot:
		_hide_tooltip()


func _on_hotbar_changed(index: int) -> void:
	if index >= 0 and index < _slots.size():
		_slots[index].skill = _hotbar.get_slot(index)


## Flashes every slot holding the used skill.
func _on_hotbar_used(skill: SkillData) -> void:
	for slot: SkillSlot in _slots:
		if slot.skill == skill:
			slot.flash()
