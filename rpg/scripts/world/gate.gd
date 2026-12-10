class_name Gate
extends Door
## A gate: a Door in a fence. Its panel swings away from whoever opens it, on
## a hinge at one post, and closes back the same way. The panel stands on the
## line through the middle of the cell, where the fence runs, and both posts
## are solid too.

## Size of each post, in pixels (square, centred on the fence line).
const POST_SIZE: float = 3.0


## Returns both posts, in the parent's space: always solid, even while the
## panel swings.
func _get_fixed_solids() -> Array[Rect2]:
	var post_offset: Vector2 = _get_closed_direction() * (_get_half_length() - POST_SIZE * 0.5)
	var post_size := Vector2.ONE * POST_SIZE
	var center := area.get_center()
	var solids: Array[Rect2] = [
		Rect2(center - post_offset - post_size * 0.5, post_size),
		Rect2(center + post_offset - post_size * 0.5, post_size),
	]
	return solids


## Swings away from the actor.
func _choose_swing(actor: GridCharacter) -> int:
	var side: float = (actor.get_feet_position() - area.get_center()).dot(_get_swing_normal())
	return -1 if side > 0.0 else 1


## The fence line: the middle of the cell.
func _get_line_center() -> Vector2:
	return area.get_center()
