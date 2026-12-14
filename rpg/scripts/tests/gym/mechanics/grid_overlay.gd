extends GymMechanic
## A grid overlay, turned on and off in the cheat menu (View → Grid
## overlay): cell lines and the player's current cell, for checking spawning,
## pathfinding and AoE positions.
##
## Lines are drawn on the floor, under every wall. The player's cell is an
## outline at the height of its ground, drawn over everything so it never
## hides behind a wall, and thin enough not to hide the player.

## Placeholder overlay colours.
const COLOR_LINE := Color(0.0, 0.0, 0.0, 0.15)
const COLOR_PLAYER_CELL := Color(1.0, 1.0, 1.0, 0.6)
## Between the floor (GymMap.FLOOR_Z_INDEX) and the walls (0).
const LINES_Z_INDEX: int = GymMap.FLOOR_Z_INDEX + 1
## Over everything in the map.
const PLAYER_CELL_Z_INDEX: int = 10

## The cheat menu section and button (localization keys).
const SECTION_KEY: StringName = &"gym.cheat.section.view"
const CHEAT_KEY: StringName = &"gym.cheat.grid_overlay"

@export var is_shown_at_start: bool = true

# A Node can't draw, so the overlay draws on two Node2D children: one for the
# floor lines, one for the player's cell.
var _lines: Node2D
var _player_cell: Node2D


func setup(new_context: GymContext) -> void:
	super(new_context)
	_lines = _make_canvas("Lines")
	_lines.z_index = LINES_Z_INDEX
	_lines.draw.connect(_on_lines_draw)
	_player_cell = _make_canvas("PlayerCell")
	_player_cell.z_index = PLAYER_CELL_Z_INDEX
	_player_cell.draw.connect(_on_player_cell_draw)
	context.player.cell_changed.connect(_on_player_cell_changed)
	_lines.queue_redraw()
	_on_player_cell_changed(context.player.cell, context.player.cell)


func add_cheats(menu: CheatMenu) -> void:
	menu.add_toggle(SECTION_KEY, CHEAT_KEY, _lines.visible, _set_shown)


func _set_shown(is_shown: bool) -> void:
	_lines.visible = is_shown
	_player_cell.visible = is_shown


func _make_canvas(canvas_name: String) -> Node2D:
	var canvas := Node2D.new()
	canvas.name = canvas_name
	canvas.visible = is_shown_at_start
	add_child(canvas)
	return canvas


func _on_lines_draw() -> void:
	var tile := GymMap.TILE
	var map_size := context.map.size
	var pixel_size := Vector2(map_size * tile)
	# One draw call for every line instead of one per line.
	var points := PackedVector2Array()
	for x: int in map_size.x + 1:
		points.append_array([Vector2(x * tile, 0.0), Vector2(x * tile, pixel_size.y)])
	for y: int in map_size.y + 1:
		points.append_array([Vector2(0.0, y * tile), Vector2(pixel_size.x, y * tile)])
	_lines.draw_multiline(points, COLOR_LINE)


func _on_player_cell_draw() -> void:
	var cell := context.player.cell
	var lift := Vector2(0.0, context.map.get_height(cell) * context.map.level_height)
	var area := Rect2(Vector2(cell * GymMap.TILE) - lift, Vector2.ONE * GymMap.TILE)
	_player_cell.draw_rect(area, COLOR_PLAYER_CELL, false, 1.0)


func _on_player_cell_changed(_old_cell: Vector2i, _new_cell: Vector2i) -> void:
	_player_cell.queue_redraw()
