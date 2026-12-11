extends GymMechanic
## R gives the player a random look; T resets it to the default.


func _unhandled_input(event: InputEvent) -> void:
	match _get_pressed_key(event):
		KEY_R:
			context.options.randomize_appearance(context.appearance)
			context.rebake_player()
		KEY_T:
			context.appearance = context.default_appearance.duplicate()
			context.rebake_player()


func get_help() -> String:
	return LocalizationDB.localize(&"gym.help.look")

