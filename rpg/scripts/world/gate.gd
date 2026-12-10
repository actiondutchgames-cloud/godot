class_name Gate
extends Door
## A gate: a Door in a fence. Its panel swings away from whoever opens it, on
## a hinge at one post, and closes back the same way. The panel stands on the
## line through the middle of the cell, where the fence runs, and both posts
## are solid too.

## Size of each post, in pixels (square, centred on the fence line).
const POST_SIZE: float = 3.0


## Returns both posts and the panel, in the parent's space.
func get_solids() -> Array[Rect2]:
	var closed_direction := _get_closed_direction()
	var half_length: float = area.size.dot(closed_direction.abs()) * 0.5
	var post_offset: Vector2 = closed_direction * (half_length - POST_SIZE * 0.5)
	var post_size := Vector2.ONE * POST_SIZE
	var center := area.get_center()
	var solids: Array[Rect2] = [
		Rect2(center - post_offset - post_size * 0.5, post_size),
		Rect2(center + post_offset - post_size * 0.5, post_size),
	]
	solids.append_array(super())
	return solids


## Swings away from the actor.
func _choose_swing(actor: GridCharacter) -> int:
	var open_side := _get_closed_direction().rotated(PI * 0.5)
	var side: float = (actor.get_feet_position() - area.get_center()).dot(open_side)
	return -1 if side > 0.0 else 1


## The fence line: the middle of the cell.
func _get_line_center() -> Vector2:
	return area.get_center()
