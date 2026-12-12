class_name CharacterScreen
extends ItemScreen
## The character window (C), laid out like a character sheet: the name, then
## the level and class line, the character with their equipment slots around
## them (armour down the left, hands and accessories down the right, weapons
## underneath), and a scrolling stats list on the right.
##
## Next to the helm, torso and legs slots is a small eye (EyeToggle) that
## hides that slot's item on the character without taking it off (owner,
## 2026-12-12; EquipmentComponent.HIDEABLE_SLOTS). The other left slots get an
## empty space the same size, so the slots stay in line.
##
## While a two-handed weapon is in the main hand, the off-hand slot is greyed
## out (owner, 2026-12-12; EquipmentComponent.is_off_hand_blocked()).
##
## The stats list is built once. When an attribute's substats unlock, their
## rows appear under it in the list, which scrolls: the window never resizes
## (ItemScreen).
##
## Section titles and stat names are LocalizedLabels, so they follow the
## language by themselves. The name and level line are set from outside
## (set_character_name(), set_level_line()) in the player's language.

## Equipment slots down the left of the character, down the right, and
## underneath.
const LEFT_SLOTS: Array[EquipmentComponent.Slot] = [
	EquipmentComponent.Slot.HEAD,
	EquipmentComponent.Slot.CHEST,
	EquipmentComponent.Slot.LEGS,
	EquipmentComponent.Slot.FEET,
]
const RIGHT_SLOTS: Array[EquipmentComponent.Slot] = [
	EquipmentComponent.Slot.HANDS,
	EquipmentComponent.Slot.ACCESSORY_1,
	EquipmentComponent.Slot.ACCESSORY_2,
]
const BOTTOM_SLOTS: Array[EquipmentComponent.Slot] = [
	EquipmentComponent.Slot.MAIN_HAND,
	EquipmentComponent.Slot.OFF_HAND,
]
## The eye toggles' tooltips: what clicking does (localization keys).
const HIDE_LOOK_KEY: StringName = &"ui.character.hide_look"
const SHOW_LOOK_KEY: StringName = &"ui.character.show_look"
## Space between an eye toggle and its slot, in pixels.
const EYE_TOGGLE_GAP: int = 2
## Section titles in the stats list, top to bottom (localization keys).
const SECTION_GENERAL: StringName = &"ui.character.section.general"
const SECTION_ATTRIBUTES: StringName = &"ui.character.section.attributes"
const SECTION_OFFENSE: StringName = &"ui.character.section.offense"
const SECTION_DEFENSE: StringName = &"ui.character.section.defense"
const SECTIONS: Array[StringName] = [
	SECTION_GENERAL,
	SECTION_ATTRIBUTES,
	SECTION_OFFENSE,
	SECTION_DEFENSE,
]
## The plain rows, by the localization key of their name.
const ROW_HEALTH: StringName = &"stat.health"
const ROW_MANA: StringName = &"stat.mana"
const ROW_MOVEMENT_SPEED: StringName = &"stat.movement_speed"
const ROW_DAMAGE: StringName = &"stat.damage"
const ROW_ARMOR: StringName = &"stat.armor"
## Rows of the plain sections (everything but Attributes), by section. Their
## values come from _get_plain_value(). TODO: resistances go under Defense
## once they exist.
const PLAIN_ROWS: Dictionary[StringName, Array] = {
	SECTION_GENERAL: [ROW_HEALTH, ROW_MANA, ROW_MOVEMENT_SPEED],
	SECTION_OFFENSE: [ROW_DAMAGE],
	SECTION_DEFENSE: [ROW_ARMOR],
}
## Placeholder look. TODO: UI art is still TBD (ArtStyle.md).
const COLOR_SECTION_BACKGROUND := Color("#2b2b45")
const COLOR_SECTION_TITLE := UiStyle.COLOR_TEXT_PALE
const COLOR_STAT_NAME := UiStyle.COLOR_GOLD
const COLOR_SUBSTAT_NAME := UiStyle.COLOR_TEXT_PALE
const COLOR_STAT_VALUE := UiStyle.COLOR_TEXT
const FONT_SIZE_STATS: int = 15
const FONT_SIZE_SUBSTATS: int = 14
const SECTION_TITLE_MARGIN: float = 2.0
## Space between the substat rows under an attribute, in pixels.
const SUBSTAT_ROW_SEPARATION: int = 2
## Space above each section title after the first, in pixels.
const SECTION_GAP: float = 8.0
## Extra space above each attribute after the first, in pixels.
const ATTRIBUTE_GAP: float = 6.0
## How far substat rows are indented under their attribute, in pixels.
const SUBSTAT_INDENT: float = 14.0
## Width kept for a stat's value, so growing numbers don't widen anything.
const STAT_VALUE_MIN_WIDTH: float = 52.0

var _equipment_slots: Dictionary[EquipmentComponent.Slot, ItemSlot] = {}
var _eye_toggles: Dictionary[EquipmentComponent.Slot, EyeToggle] = {}
## Value labels, built once; a change only updates their text and colour.
var _plain_values: Dictionary[StringName, Label] = {}
var _stat_values: Dictionary[Stats.Stat, Label] = {}
var _substat_values: Dictionary[Stats.Substat, Label] = {}
## Attribute -> the rows of its substats, shown once unlocked.
var _substat_groups: Dictionary[Stats.Stat, Control] = {}
## The background of the section titles, shared by all of them.
var _section_style: StyleBoxFlat

@onready var _left_slots: VBoxContainer = %LeftSlots
@onready var _right_slots: VBoxContainer = %RightSlots
@onready var _bottom_slots: HBoxContainer = %BottomSlots
@onready var _portrait: TextureRect = %Portrait
@onready var _character_name: Label = %CharacterName
@onready var _level_line: Label = %LevelLine
@onready var _stat_list: VBoxContainer = %StatList


func _ready() -> void:
	super()
	for slot: EquipmentComponent.Slot in LEFT_SLOTS:
		_left_slots.add_child(_make_left_row(slot))
	for slot: EquipmentComponent.Slot in RIGHT_SLOTS:
		_right_slots.add_child(_make_equipment_slot(slot))
	for slot: EquipmentComponent.Slot in BOTTOM_SLOTS:
		_bottom_slots.add_child(_make_equipment_slot(slot))
	_build_stat_list()


## Sets the picture of the character between the equipment slots.
func set_portrait(texture: Texture2D) -> void:
	_portrait.texture = texture


## Sets the name at the top.
func set_character_name(character_name: String) -> void:
	_character_name.text = character_name


## Sets the line under the name, e.g. "Level 12  Swordsman".
func set_level_line(text: String) -> void:
	_level_line.text = text


func _connect_components() -> void:
	_equipment.changed.connect(_on_equipment_changed)
	_equipment.look_shown_changed.connect(_on_look_shown_changed)
	_stats.changed.connect(_on_stats_changed)


func _disconnect_components() -> void:
	_equipment.changed.disconnect(_on_equipment_changed)
	_equipment.look_shown_changed.disconnect(_on_look_shown_changed)
	_stats.changed.disconnect(_on_stats_changed)


func _refresh() -> void:
	for slot: ItemSlot in _equipment_slots.values():
		_update_slot(slot)
	_update_off_hand_block()
	for slot: EquipmentComponent.Slot in _eye_toggles:
		_eye_toggles[slot].show_state(_equipment.is_look_shown(slot))
	_refresh_stats()


## Returns one row of the left column: the eye toggle (or an empty space the
## same size, for slots that can't be hidden), then the slot.
func _make_left_row(slot: EquipmentComponent.Slot) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", EYE_TOGGLE_GAP)
	var toggle_space: Control
	if slot in EquipmentComponent.HIDEABLE_SLOTS:
		var toggle := EyeToggle.new()
		toggle.shown_tooltip_key = HIDE_LOOK_KEY
		toggle.hidden_tooltip_key = SHOW_LOOK_KEY
		toggle.toggled.connect(_on_eye_toggled.bind(slot))
		_eye_toggles[slot] = toggle
		toggle_space = toggle
	else:
		toggle_space = Control.new()
		toggle_space.custom_minimum_size = EyeToggle.BUTTON_SIZE
		toggle_space.mouse_filter = MOUSE_FILTER_IGNORE
	toggle_space.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(toggle_space)
	row.add_child(_make_equipment_slot(slot))
	return row


func _make_equipment_slot(slot: EquipmentComponent.Slot) -> ItemSlot:
	var item_slot := _make_slot(
			ItemSlot.Kind.EQUIPMENT, slot, EquipmentComponent.SLOT_NAMES[slot])
	_equipment_slots[slot] = item_slot
	return item_slot


## Builds the stats list: General, Attributes (each attribute with its
## substat rows under it, hidden until unlocked), Offense, Defense.
func _build_stat_list() -> void:
	_section_style = StyleBoxFlat.new()
	_section_style.bg_color = COLOR_SECTION_BACKGROUND
	_section_style.content_margin_top = SECTION_TITLE_MARGIN
	_section_style.content_margin_bottom = SECTION_TITLE_MARGIN
	for title: StringName in SECTIONS:
		if _stat_list.get_child_count() > 0:
			_stat_list.add_child(_make_gap(SECTION_GAP))
		_stat_list.add_child(_make_section_title(title))
		if title == SECTION_ATTRIBUTES:
			_build_attribute_rows()
			continue
		for row_name: StringName in PLAIN_ROWS[title]:
			_plain_values[row_name] = _add_stat_row(
					_stat_list, row_name, COLOR_STAT_NAME, FONT_SIZE_STATS)


func _build_attribute_rows() -> void:
	for stat: Stats.Stat in Stats.SUBSTATS:
		if not _stat_values.is_empty():
			_stat_list.add_child(_make_gap(ATTRIBUTE_GAP))
		_stat_values[stat] = _add_stat_row(
				_stat_list, Stats.NAMES[stat], COLOR_STAT_NAME, FONT_SIZE_STATS)
		var group := VBoxContainer.new()
		group.add_theme_constant_override(&"separation", SUBSTAT_ROW_SEPARATION)
		group.hide()
		_stat_list.add_child(group)
		_substat_groups[stat] = group
		for substat: Stats.Substat in Stats.SUBSTATS[stat]:
			_substat_values[substat] = _add_stat_row(
					group, Stats.SUBSTAT_NAMES[substat], COLOR_SUBSTAT_NAME,
					FONT_SIZE_SUBSTATS, SUBSTAT_INDENT)


## Shows every value. Attributes and substats are green when equipment raises
## them above base and red when it lowers them; unlocked substats show.
func _refresh_stats() -> void:
	for row_name: StringName in _plain_values:
		_plain_values[row_name].text = _get_plain_value(row_name)
	for stat: Stats.Stat in _stat_values:
		_show_value(_stat_values[stat], _stats.get_total(stat), _stats.get_base(stat))
		_substat_groups[stat].visible = _stats.is_unlocked(stat)
	for substat: Stats.Substat in _substat_values:
		_show_value(_substat_values[substat],
				_stats.get_total_substat(substat), _stats.get_base_substat(substat))


## Returns the text for one of PLAIN_ROWS.
func _get_plain_value(row_name: StringName) -> String:
	match row_name:
		ROW_HEALTH:
			return str(_stats.max_health)
		ROW_MANA:
			return str(_stats.max_mana)
		ROW_MOVEMENT_SPEED:
			return "%d%%" % _stats.movement_speed
		ROW_DAMAGE:
			return str(_stats.get_damage())
		ROW_ARMOR:
			return str(_stats.get_armor())
	return ""


## Shows a total in a value label, coloured by how far it is from base.
func _show_value(label: Label, total: int, base: int) -> void:
	label.text = str(total)
	var color := UiStyle.color_for_change(total - base, COLOR_STAT_VALUE)
	label.add_theme_color_override(&"font_color", color)


## Returns an empty control that adds height pixels of space in a list.
func _make_gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	return gap


func _make_section_title(title_key: StringName) -> Control:
	var band := PanelContainer.new()
	band.add_theme_stylebox_override(&"panel", _section_style)
	var label := UiStyle.make_localized_label(title_key, COLOR_SECTION_TITLE)
	# Long titles in some languages are cut short rather than widen the window.
	label.clip_text = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(label)
	return band


## Adds one stat line to parent: its name (a localization key) on the left,
## indented by indent pixels, and its value on the right. Returns the label
## for the value.
func _add_stat_row(
		parent: Container,
		name_key: StringName,
		name_color: Color,
		font_size: int,
		indent: float = 0.0,
) -> Label:
	var row := HBoxContainer.new()
	if indent > 0.0:
		var spacer := Control.new()
		spacer.custom_minimum_size.x = indent
		row.add_child(spacer)
	var name_label := UiStyle.make_localized_label(name_key, name_color, font_size)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	# A long name in some languages is cut short rather than widen the window.
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var value_label := UiStyle.make_label("", COLOR_STAT_VALUE, font_size)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.custom_minimum_size.x = STAT_VALUE_MIN_WIDTH
	row.add_child(name_label)
	row.add_child(value_label)
	parent.add_child(row)
	return value_label


## Greys the off-hand slot out while a two-handed weapon is worn.
func _update_off_hand_block() -> void:
	_equipment_slots[EquipmentComponent.Slot.OFF_HAND].is_blocked = _equipment.is_off_hand_blocked()


func _on_equipment_changed(slot: EquipmentComponent.Slot) -> void:
	_update_slot(_equipment_slots[slot])
	if slot == EquipmentComponent.Slot.MAIN_HAND:
		_update_off_hand_block()
	_refresh_tooltip()


func _on_look_shown_changed(slot: EquipmentComponent.Slot) -> void:
	if _eye_toggles.has(slot):
		_eye_toggles[slot].show_state(_equipment.is_look_shown(slot))


func _on_eye_toggled(is_shown: bool, slot: EquipmentComponent.Slot) -> void:
	if _equipment != null:
		_equipment.set_look_shown(slot, is_shown)


func _on_stats_changed() -> void:
	_refresh_stats()
	_refresh_tooltip()
