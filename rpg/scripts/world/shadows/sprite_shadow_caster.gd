class_name SpriteShadowCaster
extends ShadowCaster
## The shadow of a standing piece of art (a tree): its silhouette laid down on
## the ground from its base, away from the light. Each row of the art is taken
## to be as high above the ground as it is above the base row, and its width
## lies across the shadow, as a round crown's would: a tree's shadow is as
## wide as its crown whichever way it falls.

## The art, and the part of it to cast (one frame of a sheet).
var texture: Texture2D
var region: Rect2
## Where the art meets the ground, in the ShadowLayer's space.
var anchor: Vector2
## Where the region's top-left corner is drawn, relative to anchor (the base
## row sits at y 0).
var art_offset: Vector2


func _init(
		new_texture: Texture2D,
		new_region: Rect2,
		new_anchor: Vector2,
		new_art_offset: Vector2,
) -> void:
	texture = new_texture
	region = new_region
	anchor = new_anchor
	art_offset = new_art_offset


func draw_shadow(canvas: CanvasItem, offset: Vector2, across: Vector2) -> void:
	if texture == null:
		return
	# Art y grows downward, so a row h pixels above the base is at y = -h and
	# its shadow lands at anchor + offset * h: the art's y axis maps to
	# -offset, and its x axis to across.
	canvas.draw_set_transform_matrix(Transform2D(across, -offset, anchor))
	canvas.draw_texture_rect_region(texture, Rect2(art_offset, region.size), region)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
