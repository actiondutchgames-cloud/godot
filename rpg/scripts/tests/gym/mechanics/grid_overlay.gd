extends GymMechanic
## G toggles a grid overlay: cell lines and the player's current cell, for
## checking spawning, pathfinding and AoE positions.

## Placeholder overlay colours.
const COLOR_LINE := Color(0.0, 0.0, 0.0, 0.15)
const COLOR_PLAYER_CELL := Color(1.0, 1.0, 1.0, 0.35)

@export var is_shown_at_start: bool = true

var _canvas: Node2D


func _unhandled_input(event: InputEvent) -> void:
	if _canvas == null or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode == KEY_G:
		_canvas.visible = not _canvas.visible


func setup(new_context: GymContext) -> void:
	super(new_context)
	# A Node can't draw, so the overlay draws on its own Node2D child.
	_canvas = Node2D.new()
	_canvas.name = "Canvas"
	_canvas.visible = is_shown_at_start
	add_child(_canvas)
	_canvas.draw.connect(_on_canvas_draw)
	context.player.cell_changed.connect(_on_player_cell_changed)
	_canvas.queue_redraw()


func get_help() -> String:
	return "G: grid overlay"


func _on_canvas_draw() -> void:
	var tile := GymMap.TILE
	var map_size := context.map.size
	var pixel_size := Vector2(map_size * tile)
	for x: int in map_size.x + 1:
		_canvas.draw_line(Vector2(x * tile, 0.0), Vector2(x * tile, pixel_size.y), COLOR_LINE)
	for y: int in map_size.y + 1:
		_canvas.draw_line(Vector2(0.0, y * tile), Vector2(pixel_size.x, y * tile), COLOR_LINE)
	var cell := context.player.cell
	_canvas.draw_rect(Rect2(Vector2(cell * tile), Vector2.ONE * tile), COLOR_PLAYER_CELL)


func _on_player_cell_changed(_old_cell: Vector2i, _new_cell: Vector2i) -> void:
	_canvas.queue_redraw()
