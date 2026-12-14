extends GymMechanic
## Combat: every TrainingDummy under the map is one of the player's combat
## targets. Walk up to one and the player engages (their main and off hand
## are taken out); back away and they're put away. Right-click a dummy to
## lock onto it and auto attack it (AutoAttackComponent); right-click
## anywhere else to stop. While locked the weapons stay out
## (Documentation/Combat.md). Equip a weapon first (the pickups south of the
## yard), or fight unarmed.
##
## The dummies are placed and made solid by the Gym itself (_set_up_props()),
## so they stay in the room with this mechanic switched off.

## The target whose selection ring shows.
var _selected: TargetableComponent = null


func setup(new_context: GymContext) -> void:
	super(new_context)
	if context.combat == null:
		push_warning("Gym Combat: the player has no CombatComponent, nothing to engage.")
	else:
		for child: Node in context.map.get_children():
			var dummy := child as TrainingDummy
			if dummy != null:
				context.combat.add_target(dummy)
	if context.auto_attack == null:
		push_warning("Gym Combat: the player has no AutoAttackComponent, nothing to attack.")
		return
	context.auto_attack.target_changed.connect(_on_auto_attack_target_changed)


## Right-click: lock onto the target under the mouse, or unlock off one.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if (
			context == null or context.auto_attack == null or click == null
			or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT
	):
		return
	var point := context.map.get_global_mouse_position()
	context.auto_attack.request_target(
			TargetableComponent.pick_at(get_tree(), point))
	get_viewport().set_input_as_handled()


func get_help() -> String:
	return LocalizationDB.localize(&"gym.help.combat")


## Shows the ring on the new target and keeps the weapons out while locked.
func _on_auto_attack_target_changed(target: TargetableComponent) -> void:
	if is_instance_valid(_selected):
		_selected.set_selected(false)
	_selected = target
	if target != null:
		target.set_selected(true)
	if context.combat != null:
		context.combat.hold(target != null)
