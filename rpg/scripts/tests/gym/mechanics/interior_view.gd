extends GymMechanic
## Walking into a building hides its roof and its south wall's top (the wall
## between the player and the camera) and darkens everything outside it, so the
## inside reads as lit; walking out brings them back and lifts the dark.
## No key: it follows the player's cell (GymMap.building_at()).
##
## Uses GymMap.shade_outside() and the building's roof (GymMap.get_roof()).

## Tint for everything outside the building while the player is inside.
@export var outside_shade: Color = Color(0.25, 0.25, 0.35)
## Seconds the roof and the dark take to fade in or out.
@export var fade_duration: float = 0.3

## The building being shown from inside (or fading back out), -1 for none.
var _building: int = -1
## 0 = outside look, 1 = fully inside look.
var _amount: float = 0.0
var _tween: Tween


func setup(new_context: GymContext) -> void:
	super(new_context)
	context.player.cell_changed.connect(_on_player_cell_changed)
	var building := context.map.building_at(context.player.cell)
	if building >= 0:
		_building = building
		_apply(1.0)


func _on_player_cell_changed(_old_cell: Vector2i, new_cell: Vector2i) -> void:
	var building := context.map.building_at(new_cell)
	var is_inside: bool = building >= 0
	if is_inside and building != _building:
		# Entering a different building: put the last one's roof back at once.
		_apply(0.0)
		_building = building
	elif not is_inside and _building < 0:
		return
	var target: float = 1.0 if is_inside else 0.0
	if is_equal_approx(target, _amount) and (_tween == null or not _tween.is_running()):
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	var duration: float = fade_duration * absf(target - _amount)
	_tween.tween_method(_apply, _amount, target, maxf(duration, 0.001))


## Shows the current building amount (0-1) of the way from outside to inside.
func _apply(amount: float) -> void:
	_amount = amount
	if _building < 0:
		return
	var map := context.map
	map.shade_outside(_building, Color.WHITE.lerp(outside_shade, amount))
	map.set_inner_walls_alpha(_building, 1.0 - amount)
	var roof := map.get_roof(_building)
	if roof != null:
		roof.self_modulate.a = 1.0 - amount
