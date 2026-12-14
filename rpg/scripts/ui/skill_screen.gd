class_name SkillScreen
extends GameWindow
## The skill book (K): every skill the character has learned, as icon, name
## and where it came from, two columns to a page with page arrows, like a
## spellbook. Drag a skill's icon onto the hotbar to use it from there.
## Hovering a skill shows its tooltip.
##
## A page holds a fixed number of spots (ENTRIES_PER_PAGE), built once; more
## skills add pages, so the window never resizes (GameWindow). TODO: tabs per
## skill school or class, once skills have them.

## Spots on one page: the scene's %Grid has 2 columns, so 6 rows.
const ENTRIES_PER_PAGE: int = 12
## Localization keys: the page line ({page}, {pages}) and the tooltip hint.
const PAGE_KEY: StringName = &"ui.skills.page"
const DRAG_HINT_KEY: StringName = &"ui.skills.drag_hint"
## Sound of turning a page (Sounds id).
const PAGE_SOUND: StringName = &"ui_page_turn"

var _skills: SkillsComponent = null
## The page shown, from 0.
var _page: int = 0
var _entries: Array[SkillEntry] = []
var _tooltip: SkillTooltip
var _hovered_slot: SkillSlot = null

@onready var _grid: GridContainer = %Grid
@onready var _previous: Button = %Previous
@onready var _next: Button = %Next
@onready var _page_label: Label = %PageLabel
@onready var _tooltips: Control = %Tooltips


func _ready() -> void:
	for index: int in ENTRIES_PER_PAGE:
		var entry := SkillEntry.new()
		entry.slot.index = index
		entry.slot.hover_started.connect(_show_tooltip)
		entry.slot.hover_ended.connect(_on_slot_hover_ended)
		_grid.add_child(entry)
		_entries.append(entry)
	_tooltip = SkillTooltip.new()
	_tooltip.hide()
	_tooltips.add_child(_tooltip)
	visibility_changed.connect(_hide_tooltip)
	_previous.pressed.connect(_turn_page.bind(-1))
	_next.pressed.connect(_turn_page.bind(1))
	super()


## Shows the book for a character's learned skills.
func show_for(skills: SkillsComponent) -> void:
	if skills != _skills:
		if _skills != null:
			_skills.learned.disconnect(_on_skills_learned)
		_skills = skills
		_skills.learned.connect(_on_skills_learned)
		_page = 0
	_refresh()
	show()


## Returns how many pages the book has: at least 1.
func get_page_count() -> int:
	if _skills == null:
		return 1
	return maxi(1, ceili(float(_skills.get_count()) / ENTRIES_PER_PAGE))


func _update_text() -> void:
	_refresh()


## Fills the page's spots and the page line.
func _refresh() -> void:
	if _skills == null:
		return
	_page = clampi(_page, 0, get_page_count() - 1)
	for index: int in _entries.size():
		var skill := _skills.get_skill(_page * ENTRIES_PER_PAGE + index)
		_entries[index].show_skill(skill, _get_source_text(skill))
	_page_label.text = LocalizationDB.localize_format(
			PAGE_KEY, {"page": _page + 1, "pages": get_page_count()})
	_previous.disabled = _page == 0
	_next.disabled = _page >= get_page_count() - 1
	if _hovered_slot != null and visible:
		_show_tooltip(_hovered_slot)


func _turn_page(step: int) -> void:
	_page += step
	Sounds.play_ui(PAGE_SOUND)
	_refresh()


## Returns where a skill came from in the player's language, or "" for null.
func _get_source_text(skill: SkillData) -> String:
	if skill == null:
		return ""
	return LocalizationDB.localize(_skills.get_source_key(skill))


func _show_tooltip(slot: SkillSlot) -> void:
	_hovered_slot = slot
	if slot.skill == null:
		_tooltip.hide()
		return
	_tooltip.show_skill(
			slot.skill, _get_source_text(slot.skill), LocalizationDB.localize(DRAG_HINT_KEY))
	# Beside the window, level with the skill, so it never covers the page.
	var window_rect := _window.get_global_rect()
	var row := Rect2(window_rect.position.x, slot.global_position.y, window_rect.size.x,
			slot.size.y)
	_tooltip.place_beside(row, _tooltips.get_global_rect())


func _hide_tooltip() -> void:
	_hovered_slot = null
	if _tooltip != null:
		_tooltip.hide()


func _on_slot_hover_ended(slot: SkillSlot) -> void:
	if slot == _hovered_slot:
		_hide_tooltip()


func _on_skills_learned(_skill: SkillData) -> void:
	_refresh()
