extends GymMechanic
## Walking into a building hides its roof and its south wall's top (the wall
## between the player and the camera), darkens everything outside it, so the
## inside reads as lit, and zooms the camera out a little; walking out brings
## them back, lifts the dark and zooms back in.
## No key: it follows the player's cell (GymMap.building_at()).
##
## Uses GymMap.shade_outside() and the building's roof (GymMap.get_roof()).
## The zoom is relative to the camera's zoom when the Gym starts, so the
## Camera node's own zoom stays the default.

## Tint for everything outside the building while the player is inside.
@export var outside_shade: Color = Color(0.25, 0.25, 0.35)
## Camera zoom inside a building, as a share of the default zoom. Below 1
## zooms out (0.9 shows about 10% more around the player); 1 turns it off.
@export_range(0.5, 1.0, 0.01) var inside_zoom: float = 0.9
## Seconds the roof, the dark and the zoom take to change.
@export var fade_duration: float = 0.3

## The building being shown from inside (or fading back out), -1 for none.
var _building: int = -1
## 0 = outside look, 1 = fully inside look.
var _amount: float = 0.0
## The camera's zoom outside buildings, read in setup().
var _default_zoom: Vector2
var _tween: Tween


func setup(new_context: GymContext) -> void:
	super(new_context)
	_default_zoom = context.camera.zoom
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
		# The zoom carries on from where it is, so it doesn't jump.
		_show_building(_building, 0.0)
		_building = building
	elif not is_inside and _building < 0:
		return
	var target: float = 1.0 if is_inside else 0.0
	if is_equal_approx(target, _amount) and (_tween == null or not _tween.is_running()):
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var duration: float = fade_duration * absf(target - _amount)
	_tween.tween_method(_apply, _amount, target, maxf(duration, 0.001))


## Shows the current amount (0-1) of the way from outside to inside: the zoom
## and the current building's look.
func _apply(amount: float) -> void:
	_amount = amount
	context.camera.zoom = _default_zoom * lerpf(1.0, inside_zoom, amount)
	_show_building(_building, amount)


## Shows a building's roof, inner walls and the dark outside it, amount (0-1)
## of the way from outside to inside. Does nothing for -1 (no building).
func _show_building(building: int, amount: float) -> void:
	if building < 0:
		return
	var map := context.map
	map.shade_outside(building, Color.WHITE.lerp(outside_shade, amount))
	map.set_inner_walls_alpha(building, 1.0 - amount)
	var roof := map.get_roof(building)
	if roof != null:
		roof.self_modulate.a = 1.0 - amount
