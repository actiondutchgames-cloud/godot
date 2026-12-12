extends GymMechanic
## Combat, as far as it goes so far: every TrainingDummy under the map is one
## of the player's combat targets. Walk up to one and the player engages
## (their main and off hand are taken out); back away and they're put away
## (Documentation/Combat.md). Equip a weapon or shield first to see it
## (the pickups along the top of the room).
##
## The dummies are placed and made solid by the Gym itself (_set_up_props()),
## so they stay in the room with this mechanic switched off.


func setup(new_context: GymContext) -> void:
	super(new_context)
	if context.combat == null:
		push_warning("Gym Combat: the player has no CombatComponent, nothing to engage.")
		return
	for child: Node in context.map.get_children():
		var dummy := child as TrainingDummy
		if dummy != null:
			context.combat.add_target(dummy)


func get_help() -> String:
	return LocalizationDB.localize(&"gym.help.combat")
