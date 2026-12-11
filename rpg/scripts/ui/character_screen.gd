class_name CharacterScreen
extends ItemScreen
## The character window (C), laid out like a character sheet: the name, then
## the level and class line, the character with their equipment slots around
## them (armour down the left, hands and accessories down the right, weapons
## underneath), and a scrolling stats list on the right.
##
## The stats list is built once. When an attribute's substats unlock, their
## rows appear under it in the list, which scrolls: the window never resizes
## (ItemScreen).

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
## Section titles in the stats list, top to bottom.
const SECTION_GENERAL: String = "General"
const SECTION_ATTRIBUTES: String = "Attributes"
const SECTION_OFFENSE: String = "Offense"
const SECTION_DEFENSE: String = "Defense"
const SECTIONS: Array[String] = [
	SECTION_GENERAL,
	SECTION_ATTRIBUTES,
	SECTION_OFFENSE,
	SECTION_DEFENSE,
]
const ROW_HEALTH: String = "Health"
const ROW_MANA: String = "Mana"
const ROW_MOVEMENT_SPEED: String = "Movement speed"
const ROW_DAMAGE: String = "Damage"
const ROW_ARMOR: String = "Armor"
## Rows of the plain sections (everything but Attributes), by section. Their
## values come from _get_plain_value(). TODO: resistances go under Defense
## once they exist.
const PLAIN_ROWS: Dictionary[String, Array] = {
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
## Value labels, built once; a change only updates their text and colour.
var _plain_values: Dictionary[String, Label] = {}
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
		_left_slots.add_child(_make_equipment_slot(slot))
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
	_stats.changed.connect(_on_stats_changed)


func _disconnect_components() -> void:
	_equipment.changed.disconnect(_on_equipment_changed)
	_stats.changed.disconnect(_on_stats_changed)


func _refresh() -> void:
	for slot: ItemSlot in _equipment_slots.values():
		_update_slot(slot)
	_refresh_stats()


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
	for title: String in SECTIONS:
		if _stat_list.get_child_count() > 0:
			_stat_list.add_child(_make_gap(SECTION_GAP))
		_stat_list.add_child(_make_section_title(title))
		if title == SECTION_ATTRIBUTES:
			_build_attribute_rows()
			continue
		for row_name: String in PLAIN_ROWS[title]:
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
	for row_name: String in _plain_values:
		_plain_values[row_name].text = _get_plain_value(row_name)
	for stat: Stats.Stat in _stat_values:
		_show_value(_stat_values[stat], _stats.get_total(stat), _stats.get_base(stat))
		_substat_groups[stat].visible = _stats.is_unlocked(stat)
	for substat: Stats.Substat in _substat_values:
		_show_value(_substat_values[substat],
				_stats.get_total_substat(substat), _stats.get_base_substat(substat))


## Returns the text for one of PLAIN_ROWS.
func _get_plain_value(row_name: String) -> String:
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


func _make_section_title(title: String) -> Control:
	var band := PanelContainer.new()
	band.add_theme_stylebox_override(&"panel", _section_style)
	var label := UiStyle.make_label(title, COLOR_SECTION_TITLE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(label)
	return band


## Adds one stat line to parent: its name on the left (indented by indent
## pixels), its value on the right. Returns the label for the value.
func _add_stat_row(
		parent: Container,
		stat_name: String,
		name_color: Color,
		font_size: int,
		indent: float = 0.0,
) -> Label:
	var row := HBoxContainer.new()
	if indent > 0.0:
		var spacer := Control.new()
		spacer.custom_minimum_size.x = indent
		row.add_child(spacer)
	var name_label := UiStyle.make_label(stat_name, name_color, font_size)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	var value_label := UiStyle.make_label("", COLOR_STAT_VALUE, font_size)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.custom_minimum_size.x = STAT_VALUE_MIN_WIDTH
	row.add_child(name_label)
	row.add_child(value_label)
	parent.add_child(row)
	return value_label


func _on_equipment_changed(slot: EquipmentComponent.Slot) -> void:
	_update_slot(_equipment_slots[slot])
	_refresh_tooltip()


func _on_stats_changed() -> void:
	_refresh_stats()
	_refresh_tooltip()
