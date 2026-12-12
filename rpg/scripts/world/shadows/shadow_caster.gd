class_name ShadowCaster
extends RefCounted
## Something that casts a shadow on the ground for a moving light: a ShadowLayer
## asks each of its casters to draw its shadow whenever the light moves.
## Variants: BoxShadowCaster (blocks, buildings), SpriteShadowCaster (trees and
## other standing art). See Documentation/DayNight.md.


## Draws the shadow on canvas (inside a ShadowLayer, so only where it covers
## matters, not its colour). offset is where a shadow falls per pixel of height
## (DayNightCycle.get_shadow_offset()); across is the ground direction square
## to it (DayNightCycle.get_shadow_across()). Override it.
func draw_shadow(_canvas: CanvasItem, _offset: Vector2, _across: Vector2) -> void:
	pass
