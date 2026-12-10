extends GymMechanic
## R gives the player a random look; T resets it to the default.


func _unhandled_input(event: InputEvent) -> void:
	if context == null or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_R:
			_randomize()
		KEY_T:
			context.appearance = context.default_appearance.duplicate()
			context.rebake_player()


func get_help() -> String:
	return "R: random look   T: reset look"


func _randomize() -> void:
	var options := context.options
	var look := context.appearance
	look.hair = options.hair_styles.pick_random().id
	look.hair_color = options.hair_colors.pick_random().id
	look.eyes = options.eye_styles.pick_random().id
	look.skin = options.skin_tones.pick_random().id
	look.top = options.tops.pick_random().id
	look.top_color = options.cloth_colors.pick_random().id
	look.bottoms = options.bottoms.pick_random().id
	look.bottoms_color = options.cloth_colors.pick_random().id
	look.footwear = options.footwear.pick_random().id
	look.footwear_color = options.leather_colors.pick_random().id
	context.rebake_player()
