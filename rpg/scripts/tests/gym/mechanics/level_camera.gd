extends GymMechanic
## Lifts the camera with the player's height, so going up a level feels like
## the view moves up too. The player's own size change per level is set on its
## ElevationView component.

## How much of the player's rise the camera follows. 1 keeps the player centred
## on screen; 0 turns the lift off.
@export_range(0.0, 2.0, 0.05) var lift_scale: float = 1.0
## How quickly the camera catches up with a change of height. Higher is snappier.
@export var follow_speed: float = 8.0


func _process(delta: float) -> void:
	if context == null:
		return
	var lift: float = context.player.elevation * context.map.level_height * lift_scale
	var weight: float = 1.0 - exp(-follow_speed * delta)
	context.camera.offset.y = lerpf(context.camera.offset.y, -lift, weight)
